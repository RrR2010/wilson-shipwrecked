class_name ActionOutcomeSelector
extends RefCounted

const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")

## Chooses an action's outcome at its commit point from World truth. The first
## outcome whose condition holds and whose keyed draw falls inside its odds wins.
## Draws are keyed by run seed, execution id and position, so they replay after a
## restore and no other draw changes them. An outcome asking for a transformation its
## subject has no form for is not possible. Read-only: it mutates nothing.

var _predicate_evaluator
var _property_values
var _run_random
var _transformations


func _init(predicate_evaluator, property_values, run_random, transformations = null) -> void:
	assert(predicate_evaluator != null, "ActionOutcomeSelector requires predicate evaluator")
	assert(property_values != null, "ActionOutcomeSelector requires property values")
	assert(run_random != null, "ActionOutcomeSelector requires RunRandomState")
	_predicate_evaluator = predicate_evaluator
	_property_values = property_values
	_run_random = run_random
	_transformations = transformations


func select(outcomes: Array, bindings, execution_id: StringName):
	for index in range(outcomes.size()):
		var outcome = outcomes[index]
		if outcome.condition != null and not _predicate_evaluator.evaluate(outcome.condition, bindings).passed:
			continue
		if not _has_forms(outcome, bindings):
			continue
		if outcome.odds != null:
			# Decision number 0 precedes the first decision, so these keys are the run's own.
			var draw := RunRandomState.keyed_unit(_run_random.run_seed, 0, "outcome|%s|%d" % [String(execution_id), index])
			if draw >= outcome.odds.chance(bindings, _property_values):
				continue
		return outcome
	assert(false, "Outcome list must end with a fallback")
	return null


func _has_forms(outcome, bindings) -> bool:
	for effect in outcome.effects:
		if effect.kind != ActionEffect.Kind.TRANSFORM:
			continue
		if _transformations == null or not bindings.has(effect.subject_role) \
				or _transformations.find(bindings.get_subject(effect.subject_role), effect.value) == null:
			return false
	return true
