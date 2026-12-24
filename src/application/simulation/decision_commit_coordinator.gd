class_name DecisionCommitCoordinator
extends RefCounted

const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Application-layer bridge from pure DecisionSelectionResult to Wilson's
## authoritative CurrentIntentionStore.
## Immediate-threat commitments may temporarily suspend the prior autonomous
## intention instead of discarding it.

var _intention_store


func _init(intention_store) -> void:
	assert(intention_store != null, "DecisionCommitCoordinator requires CurrentIntentionStore")
	_intention_store = intention_store


func apply(decision_result, step_id: StringName):
	assert(decision_result != null, "apply requires DecisionSelectionResult")
	if not decision_result.has_selection():
		return null
	var selected = decision_result.selected_candidate
	if selected.scope == DecisionCandidate.Scope.IMMEDIATE_THREAT and _intention_store.has_current() and not _intention_store.has_suspended():
		var suspend_result = _intention_store.suspend_current()
		if not suspend_result.ok:
			return suspend_result
	# Choosing the running activity again continues it instead of restarting its steps.
	var current = _intention_store.current()
	if current != null and not current.steps.is_empty() and not selected.steps.is_empty() \
			and current.intention_id.equals(selected.intention_id) and current.bindings.stable_key() == selected.bindings.stable_key():
		return MutationResult.success(&"current_intention_continued", current)
	return _intention_store.select(selected.intention_id, selected.bindings, step_id, selected.steps)


## Named owner-local cancellation for an observed invalid intention. Selection
## still belongs to cognition; the application coordinator does not read World.
func clear_current():
	return _intention_store.clear()
