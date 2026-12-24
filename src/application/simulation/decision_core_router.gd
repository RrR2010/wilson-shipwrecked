class_name DecisionCoreRouter
extends RefCounted

## Lets the orchestrator ask the decision core: "what now?" when Wilson is free,
## "is this worth stopping for?" when he is busy. The mind is derived from his own
## needs, curiosity and ledger at each decision.

const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const AgendaChange = preload("res://src/domain/cognition/agenda_change.gd")
const AgendaPolicy = preload("res://src/domain/cognition/agenda_policy.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")

var _core = Core.new()
var _drives
var _ledger
var _random
var _action_execution
var _curiosity: float
var _need_set
## CurrentIntentionStore, read only; null runs without wants.
var _agenda
## Trace of the last decision.
var last_record = null


func _init(drives, ledger, run_random, action_execution, curiosity: float, need_set, agenda = null) -> void:
	assert(drives != null and ledger != null and run_random != null, "DecisionCoreRouter requires drives, ledger and run random")
	assert(action_execution != null and need_set != null, "DecisionCoreRouter requires action execution and needs")
	_drives = drives
	_ledger = ledger
	_random = run_random
	_action_execution = action_execution
	_curiosity = curiosity
	_need_set = need_set
	_agenda = agenda


func resolve(candidates: Array, current = null) -> DecisionSelectionResult:
	var mind = _mind()
	var change = AgendaChange.new()
	var wants: Array = [] if _agenda == null else _agenda.wants()
	var overwhelming := AgendaPolicy.overwhelming_needs(mind.inputs["need_urgencies"], _need_set.boredom_ids())
	var kept: Array = []
	for want in wants:
		if AgendaPolicy.serves(AgendaPolicy.offers_of(candidates, want.key()), overwhelming):
			kept.append(want)
		else:
			change.drops.append([want.key(), &"overwhelming_need"])
	for candidate in candidates:
		if not AgendaPolicy.serves(AgendaPolicy.offers_of(candidates, candidate.stable_key()), overwhelming):
			change.refused[candidate.stable_key()] = true
	var offers: Array = candidates + AgendaPolicy.reminders(kept, candidates)
	var left_recently := AgendaPolicy.just_left(kept, candidates)

	if current == null:
		last_record = _core.what_now(offers, mind, _random, &"", 0, left_recently)
		if _agenda != null:
			change.runners_up = AgendaPolicy.runners_up(last_record, offers)
		if last_record.winner == null or last_record.winner.is_idle():
			return _result(null, &"idle", change)
		return _result(last_record.winner, &"what_now", change)

	var key := "%s|%s" % [current.intention_id.sort_key(), current.bindings.stable_key()]
	var running = null
	for candidate in candidates:
		if candidate.stable_key() == key:
			running = candidate
			break
	# The running activity cannot be valued when no source offers it: keep it.
	if running == null:
		return _result(null, &"keep", change)
	var progress := 0.0
	var can_stop := true
	for state in _action_execution.active_states():
		progress = state.elapsed / state.resolution_definition.duration
		can_stop = _action_execution.can_interrupt(state.execution_id)
	last_record = _core.worth_stopping(offers, running, progress, mind, can_stop, left_recently)
	if last_record.verdict != Core.VERDICT_SWITCH:
		return _result(null, &"keep", change)
	if _agenda != null:
		change.left = AgendaPolicy.want_for(
			running, AgendaWant.JUMPED_FROM, last_record.current_worth, AgendaPolicy.offers_of(candidates, key)
		)
	return _result(last_record.winner, &"switch", change)


func _result(winner, regime: StringName, change) -> DecisionSelectionResult:
	var result := DecisionSelectionResult.new(winner, regime)
	result.agenda = change
	return result


func _mind():
	var urgencies := {}
	var unsolved: Array = []
	for need_id in _drives.need_ids():
		urgencies[need_id] = _drives.urgency(need_id)
		if urgencies[need_id] > 0.0 and not _ledger.entries().any(func(entry): return entry.relief.has(need_id)):
			unsolved.append(need_id)
	return DecisionMind.derive(urgencies, _curiosity, _ledger.monotony(), unsolved, 0.0, _need_set.boredom_ids())
