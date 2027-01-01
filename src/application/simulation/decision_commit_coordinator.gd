class_name DecisionCommitCoordinator
extends RefCounted

const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Application-layer bridge from pure DecisionSelectionResult to Wilson's
## authoritative CurrentIntentionStore.
## Immediate-threat commitments may temporarily suspend the prior autonomous
## intention instead of discarding it.

var _intention_store
var _run_random


## `run_random` is required to commit activities: their execution ids come from
## the persisted decision counter.
func _init(intention_store, run_random = null) -> void:
	assert(intention_store != null, "DecisionCommitCoordinator requires CurrentIntentionStore")
	_intention_store = intention_store
	_run_random = run_random


func apply(decision_result, step_id: StringName):
	assert(decision_result != null, "apply requires DecisionSelectionResult")
	if not decision_result.has_selection():
		apply_agenda(decision_result)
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
		apply_agenda(decision_result)
		return MutationResult.success(&"current_intention_continued", current)
	var commitment_id: StringName = step_id
	if not selected.steps.is_empty():
		# Host step counters restart after a load; the decision counter is persisted.
		assert(_run_random != null, "Committing an activity requires RunRandomState")
		commitment_id = StringName("commitment_%d" % _run_random.advance_decision())
	# What an overwhelming need clears is gone before the winner is taken up.
	_apply_drops(decision_result.agenda)
	# A jump leaves the old activity before the new one takes its place.
	if decision_result.regime == &"switch" and current != null:
		_intention_store.clear(&"jumped")
	var result = _intention_store.select(selected.intention_id, selected.bindings, commitment_id, selected.steps)
	if result.ok:
		# Winning is the only way a want returns, and it is then no longer one.
		_intention_store.drop_want("%s|%s" % [selected.intention_id.sort_key(), selected.bindings.stable_key()], &"chosen")
		_apply_additions(decision_result.agenda, true)
	return result


## Applies what a decision asks of the wants, with or without a selection.
func apply_agenda(decision_result) -> void:
	_apply_drops(decision_result.agenda)
	_apply_additions(decision_result.agenda, decision_result.has_selection())


func _apply_drops(change) -> void:
	if change == null:
		return
	for drop in change.drops:
		_intention_store.drop_want(drop[0], drop[1])


func _apply_additions(change, chosen: bool) -> void:
	if change == null:
		return
	if change.wanted != null:
		_intention_store.review_pursuit(change.wanted)
		if chosen:
			_intention_store.pursue(change.pursued)
	var taken: Array = [] if change.left == null else [change.left]
	for want in taken + change.runners_up:
		if not change.refused.has(want.key()):
			_intention_store.add_want(want.intention_id, want.bindings, want.reason, want.strength, want.facts)


## Wants fade whether or not a decision is due.
func advance_agenda(elapsed: float) -> void:
	_intention_store.advance_wants(elapsed)
	_intention_store.advance_pursuit(elapsed)


## What his tries of this step (ExperienceRecorder entries) mean for what he is after.
func note_tries(recorded: Array) -> void:
	for entry in recorded:
		var held = _intention_store.pursuit()
		if held != null and entry["lesson"].tried and held.in_vain(entry["action"], entry["lesson"].effects):
			_intention_store.pursuit_failed()


func take_let_go() -> bool:
	return _intention_store.take_let_go()


## Named owner-local cancellation for an observed invalid intention. Selection
## still belongs to cognition; the application coordinator does not read World.
func clear_current(reason: StringName):
	return _intention_store.clear(reason)
