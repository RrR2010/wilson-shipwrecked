class_name DecisionCoreRouter
extends RefCounted

## Lets the orchestrator ask the decision core: "what now?" when Wilson is free,
## "is this worth stopping for?" when he is busy. The mind is derived from his own
## needs, curiosity and ledger at each decision.

const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")

var _core = Core.new()
var _drives
var _ledger
var _random
var _action_execution
var _curiosity: float
var _need_set
## Trace of the last decision.
var last_record = null


func _init(drives, ledger, run_random, action_execution, curiosity: float, need_set) -> void:
	assert(drives != null and ledger != null and run_random != null, "DecisionCoreRouter requires drives, ledger and run random")
	assert(action_execution != null and need_set != null, "DecisionCoreRouter requires action execution and needs")
	_drives = drives
	_ledger = ledger
	_random = run_random
	_action_execution = action_execution
	_curiosity = curiosity
	_need_set = need_set


func resolve(candidates: Array, current = null) -> DecisionSelectionResult:
	var mind = _mind()
	if current == null:
		last_record = _core.what_now(candidates, mind, _random)
		if last_record.winner == null or last_record.winner.is_idle():
			return DecisionSelectionResult.new(null, &"idle")
		return DecisionSelectionResult.new(last_record.winner, &"what_now")

	var key := "%s|%s" % [current.intention_id.sort_key(), current.bindings.stable_key()]
	var running = null
	for candidate in candidates:
		if candidate.stable_key() == key:
			running = candidate
			break
	# The running activity cannot be valued when no source offers it: keep it.
	if running == null:
		return DecisionSelectionResult.new(null, &"keep")
	var progress := 0.0
	var can_stop := true
	for state in _action_execution.active_states():
		progress = state.elapsed / state.resolution_definition.duration
		can_stop = _action_execution.can_interrupt(state.execution_id)
	last_record = _core.worth_stopping(candidates, running, progress, mind, can_stop)
	if last_record.verdict == Core.VERDICT_SWITCH:
		return DecisionSelectionResult.new(last_record.winner, &"switch")
	return DecisionSelectionResult.new(null, &"keep")


func _mind():
	var urgencies := {}
	var unsolved: Array = []
	for need_id in _drives.need_ids():
		urgencies[need_id] = _drives.urgency(need_id)
		if urgencies[need_id] > 0.0 and not _ledger.entries().any(func(entry): return entry.relief.has(need_id)):
			unsolved.append(need_id)
	return DecisionMind.derive(urgencies, _curiosity, _ledger.monotony(), unsolved, 0.0, _need_set.boredom_ids())
