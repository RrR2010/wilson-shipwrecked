class_name ActionExecutionService
extends RefCounted

const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const ActionDefinition = preload("res://src/domain/actions/action_definition.gd")
const ActionExecutionState = preload("res://src/domain/actions/action_execution_state.gd")
const ActionProgressResult = preload("res://src/domain/actions/action_progress_result.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")

var _attemptability
var _states: Dictionary = {}
var _outcome_selector


## `outcome_selector` is required only for resolutions with more than one outcome.
func _init(attemptability_service, outcome_selector = null) -> void:
	assert(attemptability_service != null, "ActionExecutionService requires attemptability service")
	_attemptability = attemptability_service
	_outcome_selector = outcome_selector


## `detached` holds the keys of parts the caller takes off in the same commit.
func start(execution_id: StringName, action_definition, resolution_definition, bindings, detached: Dictionary = {}):
	assert(execution_id != &"", "start requires execution id")
	if _states.has(execution_id):
		return null
	var attemptability = _attemptability.query(action_definition, bindings)
	if not attemptability.attemptable:
		return null
	if _outcome_selector != null and resolution_definition.outcomes.size() == 1 \
			and not _outcome_selector.allowed_by_assembly(resolution_definition.outcomes[0], bindings, detached):
		return null
	var state = ActionExecutionState.new(execution_id, action_definition, resolution_definition, bindings)
	_states[execution_id] = state
	return state


func restore_state(
	execution_id: StringName,
	action_definition,
	resolution_definition,
	bindings,
	elapsed: float,
	committed: bool,
	completed: bool,
	outcome_emitted: bool,
	interrupted: bool = false
) -> MutationResult:
	assert(execution_id != &"", "restore_state requires execution id")
	assert(action_definition != null, "restore_state requires ActionDefinition")
	assert(resolution_definition != null, "restore_state requires ActionResolutionDefinition")
	assert(bindings != null, "restore_state requires bindings")
	if _states.has(execution_id):
		return MutationResult.failure(&"duplicate_action_execution", ["Execution already exists: %s" % String(execution_id)])
	if elapsed < 0.0 or elapsed > resolution_definition.duration:
		return MutationResult.failure(&"invalid_action_execution_elapsed", ["Elapsed is outside resolution duration"])
	if completed and interrupted:
		return MutationResult.failure(&"invalid_action_execution_terminal_state", ["Execution cannot be completed and interrupted"])
	if outcome_emitted and not committed:
		return MutationResult.failure(&"invalid_action_execution_commit_state", ["Outcome cannot be emitted before commit"])
	if completed and not is_equal_approx(elapsed, resolution_definition.duration):
		return MutationResult.failure(&"invalid_action_execution_completion_state", ["Completed execution must be at full duration"])
	var progress: float = elapsed / resolution_definition.duration
	if committed and progress < resolution_definition.commit_fraction:
		return MutationResult.failure(&"invalid_action_execution_commit_state", ["Committed execution is before commit checkpoint"])
	if not committed and progress >= resolution_definition.commit_fraction:
		return MutationResult.failure(&"invalid_action_execution_commit_state", ["Uncommitted execution is at or beyond commit checkpoint"])

	# Reconstruction restores causal state and never reruns current attemptability.
	var state = ActionExecutionState.new(execution_id, action_definition, resolution_definition, bindings)
	state.elapsed = elapsed
	state.committed = committed
	state.completed = completed
	state.interrupted = interrupted
	state.outcome_emitted = outcome_emitted
	_states[execution_id] = state
	return MutationResult.success(&"action_execution_restored", state)


func get_state(execution_id: StringName):
	return _states.get(execution_id)


func states() -> Array:
	var result: Array = _states.values()
	result.sort_custom(func(a, b): return String(a.execution_id) < String(b.execution_id))
	return result


func active_states() -> Array:
	var result: Array = []
	for state in states():
		if state.is_active():
			result.append(state)
	return result


func advance(execution_id: StringName, elapsed: float):
	assert(elapsed >= 0.0, "advance elapsed must be >= 0")
	var state = _states.get(execution_id)
	assert(state != null, "Unknown action execution: %s" % String(execution_id))
	var current_progress: float = state.elapsed / state.resolution_definition.duration
	if state.completed or state.interrupted:
		return ActionProgressResult.new(execution_id, current_progress, state.committed, state.completed, null, state.interrupted)

	state.elapsed = min(state.elapsed + elapsed, state.resolution_definition.duration)
	var progress: float = state.elapsed / state.resolution_definition.duration
	var outcome = null
	if not state.committed and progress >= state.resolution_definition.commit_fraction:
		state.committed = true
		if not state.outcome_emitted:
			state.outcome_emitted = true
			var chosen = _choose_outcome(state)
			outcome = ActionOutcome.new(
				state.execution_id,
				state.action_definition.id,
				state.bindings,
				chosen.effects,
				chosen.event_type,
				chosen.id
			)
			outcome.rare = chosen.rare

	if state.elapsed >= state.resolution_definition.duration:
		state.completed = true

	return ActionProgressResult.new(execution_id, progress, state.committed, state.completed, outcome, false)


func _choose_outcome(state):
	var outcomes: Array = state.resolution_definition.outcomes
	if outcomes.size() == 1:
		return outcomes[0]
	assert(_outcome_selector != null, "Ordered outcomes require an outcome selector")
	return _outcome_selector.select(outcomes, state.bindings, state.execution_id)


func can_interrupt(execution_id: StringName) -> bool:
	var state = _states.get(execution_id)
	assert(state != null, "Unknown action execution")
	if state.is_terminal():
		return false
	match state.action_definition.interruption_class:
		ActionDefinition.InterruptionClass.NEVER:
			return false
		ActionDefinition.InterruptionClass.PRE_COMMIT_ONLY:
			return not state.committed
		ActionDefinition.InterruptionClass.ANYTIME:
			return true
	return false


## What the act led to put an end to it: the rest of it is not played out.
func cut_short(execution_id: StringName) -> void:
	var state = _states.get(execution_id)
	assert(state != null and state.committed, "Only an act that took effect can be cut short")
	state.elapsed = state.resolution_definition.duration
	state.completed = true


func interrupt(execution_id: StringName) -> bool:
	var state = _states.get(execution_id)
	assert(state != null, "Unknown action execution")
	if not can_interrupt(execution_id):
		return false
	# Interruption is terminal but never rewinds committed truth. For ANYTIME actions
	# an interruption after commit simply ends the remaining post-commit tail.
	state.interrupted = true
	return true


## Drops one finished execution its own driver is done with.
func forget(execution_id: StringName) -> void:
	if _states.has(execution_id) and _states[execution_id].is_terminal():
		_states.erase(execution_id)


func prune_terminal() -> MutationResult:
	var removed: Array[StringName] = []
	for state in states():
		if not state.is_terminal():
			continue
		removed.append(state.execution_id)
		_states.erase(state.execution_id)
	return MutationResult.success(&"terminal_action_executions_pruned", removed)
