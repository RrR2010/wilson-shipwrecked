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
var _assemblies
## RareLuck, or null where nothing rare happens.
var luck = null


func _init(predicate_evaluator, property_values, run_random, transformations = null, assemblies = null) -> void:
	assert(predicate_evaluator != null, "ActionOutcomeSelector requires predicate evaluator")
	assert(property_values != null, "ActionOutcomeSelector requires property values")
	assert(run_random != null, "ActionOutcomeSelector requires RunRandomState")
	_predicate_evaluator = predicate_evaluator
	_property_values = property_values
	_run_random = run_random
	_transformations = transformations
	_assemblies = assemblies


## Whether assembly lets this outcome happen: parts fit, and no part is taken on its own.
func allowed_by_assembly(outcome, bindings, detached: Dictionary = {}) -> bool:
	return _assemblies == null or outcome.effects.all(func(effect): return _assemblies.refusal(effect, bindings, detached) == "")


func select(outcomes: Array, bindings, execution_id: StringName):
	for index in range(outcomes.size()):
		var outcome = outcomes[index]
		if outcome.condition != null and not _predicate_evaluator.evaluate(outcome.condition, bindings).passed:
			continue
		if not allowed_by_assembly(outcome, bindings) or not _has_forms(outcome, bindings):
			continue
		if outcome.odds != null:
			# Decision number 0 precedes the first decision, so these keys are the run's own.
			var draw := RunRandomState.keyed_unit(_run_random.run_seed, 0, "outcome|%s|%d" % [String(execution_id), index])
			if draw >= outcome.odds.chance(bindings, _property_values):
				continue
		if outcome.rare != null:
			var lost = bindings.get_subject(&"target") if bindings.has(&"target") else null
			if luck == null or RunRandomState.keyed_unit(_run_random.run_seed, 0, "rare|%s|%d" % [String(execution_id), index]) \
					>= luck.chance(outcome.id, outcome.rare, bindings, lost):
				continue
		return outcome
	assert(false, "Outcome list must end with a fallback")
	return null


func _has_forms(outcome, bindings) -> bool:
	for effect in outcome.effects:
		if effect.kind != ActionEffect.Kind.TRANSFORM:
			continue
		var subject = bindings.get_subject(effect.subject_role) if _assemblies == null else _assemblies.subject_of(effect, bindings)
		if _transformations == null or subject == null or _transformations.find(subject, effect.value) == null:
			return false
	return true
