class_name ActionOutcomeSelector
extends RefCounted

const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

## Chooses an action's outcome at its commit point from World truth. The first
## outcome whose condition holds and whose keyed draw falls inside its odds wins.
## Draws are keyed by run seed, execution id and position, so they replay after a
## restore and no other draw changes them. Read-only: it mutates nothing.

var _predicate_evaluator
var _property_values
var _run_random


func _init(predicate_evaluator, property_values, run_random) -> void:
	assert(predicate_evaluator != null, "ActionOutcomeSelector requires predicate evaluator")
	assert(property_values != null, "ActionOutcomeSelector requires property values")
	assert(run_random != null, "ActionOutcomeSelector requires RunRandomState")
	_predicate_evaluator = predicate_evaluator
	_property_values = property_values
	_run_random = run_random


func select(outcomes: Array, bindings, execution_id: StringName):
	for index in range(outcomes.size()):
		var outcome = outcomes[index]
		if outcome.condition != null and not _predicate_evaluator.evaluate(outcome.condition, bindings).passed:
			continue
		if outcome.odds != null:
			# Decision number 0 precedes the first decision, so these keys are the run's own.
			var draw := RunRandomState.keyed_unit(_run_random.run_seed, 0, "outcome|%s|%d" % [String(execution_id), index])
			if draw >= outcome.odds.chance(bindings, _property_values):
				continue
		return outcome
	assert(false, "Outcome list must end with a fallback")
	return null
