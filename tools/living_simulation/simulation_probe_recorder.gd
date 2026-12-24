extends RefCounted

## Read-only reducer from SimulationStepTrace to change-only probe events.
## It consumes every step (no sampling) and never mutates simulation state.
## Diagnostics only: nothing here is gameplay authority.
##
## Event shape (one JSON object per line in the log):
##   {"step": "semantic_step_N", "t": <simulated seconds>, "cat": "<category>", "kind": "<kind>", ...details}

const BURST_WINDOW_SECONDS := 10.0
const BURST_SWITCH_THRESHOLD := 4
const MAX_HUNGER := 1.0
const HUNGER := &"hunger"

var _steps := 0
var _detail_step: String
var _detail_trace = null

var _last_intention_key := ""
var _intention_changes := 0
var _intention_switch_times: Array[float] = []
var _intention_switches := 0
var _in_burst := false
var _burst_count := 0
var _max_switches_in_window := 0
var _max_window_start := -1.0

var _execution_id := ""
var _interrupted_actions := 0
var _completed_actions := 0
var _committed_outcomes := 0

var _hunger_at_max := false
var _hunger_max_seconds := 0.0
var _hunger_run_seconds := 0.0
var _hunger_max_longest_seconds := 0.0

var _event_counts: Dictionary = {}


func _init(detail_step: String = "") -> void:
	_detail_step = detail_step


## Returns the events that changed in this step, in deterministic order.
## `observed` is the scene's read-only state after this step (its observation
## snapshot). When it carries `intention_key`, intention changes are compared per
## step, so transitions that happen inside one rendered frame are still captured.
func ingest(trace, observed: Dictionary = {}) -> Array:
	_steps += 1
	var step_id := String(trace.step_id)
	var t := float(trace.inputs.get(&"simulation_time", 0.0))
	var elapsed := float(trace.inputs.get(&"elapsed", 0.0))
	if _detail_step != "" and step_id == _detail_step:
		_detail_trace = trace

	var events: Array = []
	_ingest_intention(trace, step_id, t, observed, events)
	_ingest_action(trace, step_id, t, events)
	_ingest_world_events(trace, step_id, t, events)
	_ingest_drive(trace, step_id, t, elapsed, events)
	for event in events:
		var category := String(event.cat)
		_event_counts[category] = int(_event_counts.get(category, 0)) + 1
	return events


## Compares the current intention (post-step state) with the previous step.
## Without an observed state, falls back to committed decisions only.
func _ingest_intention(trace, step_id: String, t: float, observed: Dictionary, events: Array) -> void:
	var provenance := {}
	var committed = null
	var commit = trace.stage_results.get(&"intention_commit")
	if commit != null and commit.ok:
		var decision = trace.stage_results.get(&"decision")
		if decision != null and decision.has_selection():
			committed = decision.selected_candidate
			provenance = {
				"regime": _text(decision.regime),
				"source": _text(committed.provenance.get("source", "")),
				"drive": _text(committed.provenance.get("drive_id", "")),
			}
	var key := ""
	if observed.has("intention_key"):
		var intention := _text(observed.intention_key)
		if intention != "":
			key = "%s|%s" % [intention, _text(observed.get("intention_target_key", ""))]
	elif committed != null:
		key = "%s|%s" % [_text(committed.intention_id.sort_key()), _text(committed.bindings.stable_key())]
	else:
		return
	if key == _last_intention_key:
		return
	var previous := _last_intention_key
	_last_intention_key = key
	_intention_changes += 1
	if key == "":
		events.append(_event(step_id, t, "decision", "intention_cleared", {"previous": previous}))
		return
	if previous != "":
		_record_switch(t, events, step_id)
	events.append(_event(step_id, t, "decision", "intention_selected", {"intention": key}.merged(provenance)))


func _record_switch(t: float, events: Array, step_id: String) -> void:
	_intention_switches += 1
	_intention_switch_times.append(t)
	var window_count := 0
	for time in _intention_switch_times:
		if time > t - BURST_WINDOW_SECONDS:
			window_count += 1
	if window_count > _max_switches_in_window:
		_max_switches_in_window = window_count
		_max_window_start = t - BURST_WINDOW_SECONDS
	if window_count >= BURST_SWITCH_THRESHOLD:
		if not _in_burst:
			_in_burst = true
			_burst_count += 1
			events.append(_event(step_id, t, "decision", "intention_switch_burst", {"switches_in_window": window_count}))
	else:
		_in_burst = false


func _ingest_action(trace, step_id: String, t: float, events: Array) -> void:
	var progress = trace.stage_results.get(&"action_progress")
	if progress == null:
		return
	var execution_id := _text(progress.execution_id)
	if execution_id != "" and execution_id != _execution_id:
		_execution_id = execution_id
		events.append(_event(step_id, t, "action", "started", {"execution": execution_id}))
	if progress.interrupted:
		_interrupted_actions += 1
		events.append(_event(step_id, t, "action", "interrupted", {"execution": execution_id}))
	if progress.completed:
		_completed_actions += 1
		events.append(_event(step_id, t, "action", "completed", {"execution": execution_id}))
	var outcome = progress.new_outcome
	if outcome != null:
		_committed_outcomes += 1
		var action := _text(outcome.action_id)
		var category := "action"
		if action == "consume_food":
			category = "food"
		elif action.contains("chest"):
			category = "chest"
		events.append(_event(step_id, t, category, "committed", {"action": action}))


func _ingest_world_events(trace, step_id: String, t: float, events: Array) -> void:
	for world_event in trace.stage_results.get(&"committed_events", []):
		var event_type := _text(_prop(world_event, "event_type"))
		var action := _text(_prop(world_event, "action_id"))
		if event_type == "weather_worsened" or event_type == "weather_improved":
			events.append(_event(step_id, t, "weather", event_type, {}))
		elif event_type.contains("chest") or action.contains("chest"):
			events.append(_event(step_id, t, "chest", event_type, {"action": action}))


func _ingest_drive(trace, step_id: String, t: float, elapsed: float, events: Array) -> void:
	var drive = trace.stage_results.get(&"drive_progression")
	if drive == null:
		return
	for drive_id in drive.upward_band_crossings:
		events.append(_event(step_id, t, "drive", "band_up", {"drive": _text(drive_id)}))
	var hunger := float(drive.current_values.get(HUNGER, -1.0))
	var at_max := hunger >= MAX_HUNGER - 1.0e-6
	if at_max:
		_hunger_max_seconds += elapsed
		_hunger_run_seconds += elapsed
		_hunger_max_longest_seconds = maxf(_hunger_max_longest_seconds, _hunger_run_seconds)
	if at_max and not _hunger_at_max:
		_hunger_run_seconds = elapsed
		events.append(_event(step_id, t, "drive", "hunger_max_enter", {"hunger": hunger}))
	elif not at_max and _hunger_at_max:
		events.append(_event(step_id, t, "drive", "hunger_max_exit", {"hunger": hunger}))
	_hunger_at_max = at_max


## Counts over all steps, independent of any print or category filter.
func summary() -> Dictionary:
	return {
		"steps": _steps,
		"intention_changes": _intention_changes,
		"intention_switches": _intention_switches,
		"intention_burst_count": _burst_count,
		"max_switches_in_window": _max_switches_in_window,
		"max_window_start": _max_window_start,
		"hunger_max_seconds": _hunger_max_seconds,
		"hunger_max_longest_seconds": _hunger_max_longest_seconds,
		"interrupted_actions": _interrupted_actions,
		"completed_actions": _completed_actions,
		"committed_outcomes": _committed_outcomes,
		"event_counts": _event_counts.duplicate(),
	}


## Full candidate and score detail for the step requested with --step.
func step_detail_lines(max_candidates: int) -> PackedStringArray:
	var lines := PackedStringArray()
	if _detail_trace == null:
		lines.append("step not found: %s (only steps seen by this run can be inspected)" % _detail_step)
		return lines
	var trace = _detail_trace
	var t := float(trace.inputs.get(&"simulation_time", 0.0))
	var decision = trace.stage_results.get(&"decision")
	var selected = decision.selected_candidate if decision != null and decision.has_selection() else null
	var regime := "none" if decision == null else _text(decision.regime)
	lines.append("step %s t=%.2f regime=%s" % [_detail_step, t, regime])
	var candidates: Array = trace.stage_results.get(&"decision_candidates", [])
	lines.append("candidates=%d selected=%s" % [candidates.size(), "none" if selected == null else _text(selected.intention_id.sort_key())])
	var shown := 0
	for candidate in candidates:
		if shown >= max_candidates:
			lines.append("... %d more candidates not shown" % (candidates.size() - shown))
			break
		var mark := "*" if candidate == selected else " "
		lines.append("%s %s total=%.3f base=%.3f salience=%.3f belief=%.3f urgency=%.3f bias=%.3f source=%s" % [
			mark,
			_text(candidate.intention_id.sort_key()),
			candidate.total_score(),
			candidate.base_score,
			candidate.salience_score,
			candidate.belief_score,
			candidate.urgency_score,
			candidate.external_bias,
			_text(candidate.provenance.get("source", "")),
		])
		shown += 1
	return lines


## Keeps events in the requested categories (empty = all) and inside [from_t, to_t].
static func filter_events(events: Array, categories: Array, from_t: float, to_t: float) -> Array:
	var kept: Array = []
	for event in events:
		if not categories.is_empty() and not categories.has(StringName(event.cat)):
			continue
		if float(event.t) < from_t or float(event.t) > to_t:
			continue
		kept.append(event)
	return kept


static func _event(step_id: String, t: float, category: String, kind: String, details: Dictionary) -> Dictionary:
	var event := {"step": step_id, "t": snappedf(t, 0.0001), "cat": category, "kind": kind}
	for key in details.keys():
		event[key] = details[key]
	return event


static func _prop(object, property: String):
	if object == null:
		return null
	if object is Dictionary:
		return object.get(property)
	if property in object:
		return object.get(property)
	return null


## Identifiers are DomainId-like (with `value`), sort-keyed, or plain strings.
static func _text(value) -> String:
	if value == null:
		return ""
	if value is String or value is StringName:
		return String(value)
	if value is Object and "value" in value:
		return String(value.value)
	if value is Object and value.has_method("sort_key"):
		return String(value.sort_key())
	return str(value)
