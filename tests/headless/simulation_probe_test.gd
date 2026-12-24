extends SceneTree

## Verifies the read-only living-simulation probe (Issue #121):
## - option parsing and bounded stdout formatting;
## - event recording from step traces: changes only, categories, windows, anomalies;
## - full-step capture: transitions inside one rendered frame are recorded;
## - determinism: the same run gives the same events;
## - non-interference: the observer hook does not change authoritative outcomes.

const SCENE_PATH := "res://tools/living_simulation/living_simulation.tscn"
const Options = preload("res://tools/living_simulation/simulation_probe_options.gd")
const Recorder = preload("res://tools/living_simulation/simulation_probe_recorder.gd")
const Report = preload("res://tools/living_simulation/simulation_probe_report.gd")
const SimulationStepTrace = preload("res://src/infrastructure/diagnostics/simulation_step_trace.gd")

const MAX_BOOT_FRAMES := 180
const MAX_RUN_FRAMES := 5000
const COMPARE_STEPS := 600
const SPEED := 16.0

var _failures: Array[String] = []


## Minimal duck-typed stand-ins for domain objects. The recorder only reads fields.
class StubKey:
	extends RefCounted
	var value: String
	func _init(p_value: String) -> void:
		value = p_value
	func sort_key() -> String:
		return value
	func stable_key() -> String:
		return value


class StubCandidate:
	extends RefCounted
	var intention_id: StubKey
	var bindings: StubKey
	var provenance: Dictionary
	var base_score := 0.5
	var salience_score := 0.0
	var belief_score := 0.0
	var urgency_score := 0.0
	var external_bias := 0.0
	func _init(p_intention: String) -> void:
		intention_id = StubKey.new(p_intention)
		bindings = StubKey.new("")
		provenance = {"source": "test", "drive_id": "hunger"}
	func total_score() -> float:
		return base_score


class StubDecision:
	extends RefCounted
	var selected_candidate
	var regime := &"intentional"
	var candidates: Array = []
	func has_selection() -> bool:
		return selected_candidate != null


class StubCommit:
	extends RefCounted
	var ok := true


class StubOutcome:
	extends RefCounted
	var action_id: StubKey
	func _init(p_action: String) -> void:
		action_id = StubKey.new(p_action)


class StubActionProgress:
	extends RefCounted
	var execution_id := &"exec_1"
	var interrupted := false
	var completed := false
	var new_outcome


class StubDriveProgress:
	extends RefCounted
	var current_values: Dictionary = {}
	var upward_band_crossings: Array[StringName] = []


class StubWorldEvent:
	extends RefCounted
	var event_type: StubKey
	var action_id = null
	func _init(p_type: String) -> void:
		event_type = StubKey.new(p_type)


## Builds a trace with the stage names the orchestrator records.
func _trace(index: int, intention: String = "", hunger: float = 0.4) -> SimulationStepTrace:
	var trace := SimulationStepTrace.new(StringName("semantic_step_%d" % index))
	trace.record_input(&"elapsed", 0.1)
	trace.record_input(&"simulation_time", snappedf(0.1 * index, 0.0001))
	if intention != "":
		var candidate := StubCandidate.new(intention)
		var decision := StubDecision.new()
		decision.selected_candidate = candidate
		decision.candidates = [candidate]
		trace.record_result(&"decision", decision)
		trace.record_result(&"intention_commit", StubCommit.new())
	var drive := StubDriveProgress.new()
	drive.current_values = {&"hunger": hunger}
	trace.record_result(&"drive_progression", drive)
	return trace


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_options()
	_test_recorder_changes_only()
	_test_recorder_actions_and_world_events()
	_test_recorder_bursts_and_hunger()
	_test_filters_and_report_bounds()
	await _test_scene_probe_is_deterministic_and_non_interfering()
	_finish()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)


func _test_options() -> void:
	var defaults: Dictionary = Options.parse(PackedStringArray())
	_expect(defaults.ok, "Default probe options must parse")
	_expect(is_equal_approx(defaults.seconds, 600.0), "Default duration must be 600 simulated seconds")
	_expect(defaults.categories.is_empty(), "Default category filter must mean all categories")
	_expect(defaults.max_lines == 12, "Default printed event lines must be 12")

	var custom: Dictionary = Options.parse(PackedStringArray([
		"--seconds=30", "--categories=food,chest", "--from=5", "--to=10",
		"--max-lines=3", "--step=semantic_step_7", "--out=user://probe.jsonl",
	]))
	_expect(custom.ok, "Explicit options must parse: %s" % str(custom.get("error", "")))
	_expect(custom.categories == [&"food", &"chest"], "Categories must parse in given order")
	_expect(is_equal_approx(custom.from, 5.0) and is_equal_approx(custom.to, 10.0), "Time window must parse")
	_expect(custom.step == "semantic_step_7", "Step detail id must parse")
	_expect(custom.out == "user://probe.jsonl", "Output path must parse")

	_expect(not Options.parse(PackedStringArray(["--categories=bogus"])).ok, "Unknown category must be rejected")
	_expect(not Options.parse(PackedStringArray(["--seconds=-1"])).ok, "Non-positive duration must be rejected")
	_expect(not Options.parse(PackedStringArray(["--max-lines=500"])).ok, "Unbounded printed lines must be rejected")
	_expect(not Options.parse(PackedStringArray(["--from=10", "--to=5"])).ok, "Empty time window must be rejected")
	_expect(not Options.parse(PackedStringArray(["--unknown=1"])).ok, "Unknown option must be rejected")
	_expect(not Options.parse(PackedStringArray(["--seconds"])).ok, "Option without value must be rejected")


func _test_recorder_changes_only() -> void:
	var recorder := Recorder.new("")
	var events: Array = []
	events.append_array(recorder.ingest(_trace(1, "A")))
	events.append_array(recorder.ingest(_trace(2, "A")))
	events.append_array(recorder.ingest(_trace(3, "B")))
	events.append_array(recorder.ingest(_trace(4)))
	var intention_events := events.filter(func(e): return e.kind == "intention_selected")
	_expect(intention_events.size() == 2, "Repeated identical intention must not emit: got %d" % intention_events.size())
	var summary: Dictionary = recorder.summary()
	_expect(summary.intention_switches == 1, "First selection is not a switch; A to B is one switch")
	_expect(summary.steps == 4, "Recorder must count every ingested step")


func _test_recorder_actions_and_world_events() -> void:
	var recorder := Recorder.new("")
	var progress := StubActionProgress.new()
	progress.interrupted = true
	var trace := _trace(1)
	trace.record_result(&"action_progress", progress)
	var interrupted_events := recorder.ingest(trace).filter(func(e): return e.kind == "interrupted")
	_expect(interrupted_events.size() == 1, "Interrupted action must emit one action event")
	_expect(recorder.summary().interrupted_actions == 1, "Interrupted actions must be counted")

	var meal := StubActionProgress.new()
	meal.new_outcome = StubOutcome.new("consume_food")
	var meal_trace := _trace(2)
	meal_trace.record_result(&"action_progress", meal)
	var meal_events := recorder.ingest(meal_trace).filter(func(e): return e.cat == "food")
	_expect(meal_events.size() == 1, "Consume outcome must be a food event")

	var chest_trace := _trace(3)
	var chest_event := StubWorldEvent.new("chest_opened")
	chest_trace.record_result(&"committed_events", [chest_event])
	var chest_events := recorder.ingest(chest_trace).filter(func(e): return e.cat == "chest")
	_expect(chest_events.size() == 1, "Chest world event must be a chest event")

	var weather_trace := _trace(4)
	weather_trace.record_result(&"committed_events", [StubWorldEvent.new("weather_worsened")])
	var weather_events := recorder.ingest(weather_trace).filter(func(e): return e.cat == "weather")
	_expect(weather_events.size() == 1, "Weather change must be a weather event")

	var band_trace := _trace(5)
	var drive: StubDriveProgress = band_trace.stage_results[&"drive_progression"]
	drive.upward_band_crossings = [&"hunger"]
	var band_events := recorder.ingest(band_trace).filter(func(e): return e.kind == "band_up")
	_expect(band_events.size() == 1, "Upward band crossing must be a drive event")


func _test_recorder_bursts_and_hunger() -> void:
	# Six alternating switches one second apart: five switches inside ten seconds.
	var burst := Recorder.new("")
	for i in range(6):
		burst.ingest(_trace(10 * (i + 1), "A" if i % 2 == 0 else "B"))
	var burst_summary: Dictionary = burst.summary()
	_expect(burst_summary.intention_switches == 5, "Alternating intentions must count five switches")
	_expect(burst_summary.intention_burst_count == 1, "Dense switching must produce one burst anomaly")

	# The same switches spread over minutes are not a burst.
	var spread := Recorder.new("")
	for i in range(6):
		spread.ingest(_trace(600 * (i + 1), "A" if i % 2 == 0 else "B"))
	_expect(spread.summary().intention_burst_count == 0, "Spread-out switching must not be a burst")

	# Twenty steps of 0.1 s at maximum hunger, then one step below it.
	var hunger := Recorder.new("")
	var hunger_events: Array = []
	for i in range(20):
		hunger_events.append_array(hunger.ingest(_trace(i + 1, "", 1.0)))
	hunger_events.append_array(hunger.ingest(_trace(21, "", 0.9)))
	var enter_count := hunger_events.filter(func(e): return e.kind == "hunger_max_enter").size()
	var exit_count := hunger_events.filter(func(e): return e.kind == "hunger_max_exit").size()
	_expect(enter_count == 1 and exit_count == 1, "Entering and leaving maximum hunger must each emit once")
	_expect(absf(hunger.summary().hunger_max_seconds - 2.0) < 1.0e-6, "Time at maximum hunger must sum elapsed seconds")


func _test_filters_and_report_bounds() -> void:
	var recorder := Recorder.new("")
	var events: Array = []
	events.append_array(recorder.ingest(_trace(1, "A")))
	events.append_array(recorder.ingest(_trace(100, "B")))
	var food_only: Array = Recorder.filter_events(events, [&"food"], 0.0, INF)
	_expect(food_only.is_empty(), "Category filter must exclude decision events")
	var window_only: Array = Recorder.filter_events(events, [], 5.0, 8.0)
	_expect(window_only.is_empty(), "Time window must exclude events outside [from, to]")
	var all_events: Array = Recorder.filter_events(events, [], 0.0, INF)
	_expect(all_events.size() == events.size(), "No filter must keep every event")

	var lines: PackedStringArray = Report.summary_lines(recorder.summary(), 600.0, events.size(), 3, "C:/logs/probe.jsonl")
	_expect(lines.size() <= 40, "Summary must stay within 40 stdout lines, got %d" % lines.size())
	var event_lines: PackedStringArray = Report.event_lines(all_events, 2)
	_expect(event_lines.size() == 2, "Printed event lines must honour --max-lines")
	var detail_recorder := Recorder.new("semantic_step_1")
	detail_recorder.ingest(_trace(1, "A"))
	var detail: PackedStringArray = detail_recorder.step_detail_lines(15)
	_expect(detail.size() >= 2 and detail.size() <= 17, "Step detail must list the header and bounded candidates, got %d" % detail.size())
	_expect(Recorder.new("semantic_step_9").step_detail_lines(15)[0].begins_with("step not found"), "Unknown step detail must say so")


## Scene-level checks. Two independent recorders see the same trace stream, so the
## reducer must give identical events. Cross-run equality of the scene itself is NOT
## asserted: the unmodified scene already diverges between runs (frame-timing
## dependent motion arrival), which is outside this probe.
func _test_scene_probe_is_deterministic_and_non_interfering() -> void:
	var run := await _run_scene()
	if not run.error.is_empty():
		_failures.append("Scene probe run failed: %s" % run.error)
		return

	_expect(run.lines_a.size() > 0, "Probe must record events from a live run")
	_expect(run.lines_a == run.lines_b, "The same trace stream must give identical probe events")
	_expect(run.snapshot_mismatches == 0, "Per-step observation reads must be idempotent (mismatches=%d)" % run.snapshot_mismatches)
	_expect(run.steps >= COMPARE_STEPS and run.steps == run.recorded_steps, "Probe must capture every semantic step (steps=%d recorded=%d)" % [run.steps, run.recorded_steps])
	_expect(run.frame_intention_changes <= run.recorder_intention_changes,
		"Probe must capture intention transitions at least as often as frame polling (frame=%d, probe=%d)" % [
			run.frame_intention_changes, run.recorder_intention_changes])


## Runs the living scene until COMPARE_STEPS semantic steps have executed, recording
## every step through two independent recorders with read-only per-step snapshots.
func _run_scene() -> Dictionary:
	var packed: PackedScene = load(SCENE_PATH)
	if packed == null:
		return {"error": "scene failed to load"}
	var scene = packed.instantiate()
	var recorder_a = Recorder.new("")
	var recorder_b = Recorder.new("")
	var state := {"steps": 0, "mismatches": 0, "lines_a": [], "lines_b": []}
	scene.set_trace_observer(func(trace):
		state.steps += 1
		var first: Dictionary = scene.observation_snapshot()
		var second: Dictionary = scene.observation_snapshot()
		if first != second:
			state.mismatches += 1
		for event in recorder_a.ingest(trace, first):
			state.lines_a.append(JSON.stringify(event))
		for event in recorder_b.ingest(trace, second):
			state.lines_b.append(JSON.stringify(event))
	)
	root.add_child(scene)

	var live := false
	for _frame in range(MAX_BOOT_FRAMES):
		if scene.boot_error() != "":
			break
		if scene.is_live():
			live = true
			break
		await physics_frame
	if not live:
		scene.queue_free()
		await process_frame
		return {"error": "scene did not boot: %s" % scene.boot_error()}

	Engine.time_scale = SPEED
	var frame_changes := 0
	var previous_key := ""
	var has_previous := false
	var frames := 0
	while state.steps < COMPARE_STEPS + 20 and frames < MAX_RUN_FRAMES:
		await physics_frame
		frames += 1
		var frame_state: Dictionary = scene.observation_snapshot()
		var key := "%s|%s" % [String(frame_state.get("intention_key", "")), String(frame_state.get("intention_target_key", ""))]
		if has_previous and key != previous_key:
			frame_changes += 1
		previous_key = key
		has_previous = true
		if scene.boot_error() != "":
			break
	Engine.time_scale = 1.0
	var result := {
		"error": scene.boot_error(),
		"lines_a": state.lines_a,
		"lines_b": state.lines_b,
		"steps": state.steps,
		"snapshot_mismatches": state.mismatches,
		"recorded_steps": recorder_a.summary().steps,
		"frame_intention_changes": frame_changes,
		"recorder_intention_changes": recorder_a.summary().intention_changes,
	}
	scene.queue_free()
	await process_frame
	return result


func _finish() -> void:
	if _failures.is_empty():
		print("PASS simulation_probe_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL simulation_probe_test: %d failure(s)" % _failures.size())
	quit(1)
