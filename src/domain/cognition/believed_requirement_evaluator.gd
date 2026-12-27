class_name BelievedRequirementEvaluator
extends RefCounted

## The action requirement grammar evaluated against what Wilson believes
## (DOMAIN_OPERATIONS.md §13). Three values: a requirement with no belief is
## UNKNOWN, not FALSE. What he holds is his own state, so holding relations are
## never unknown.

const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")

enum Truth { FALSE, UNKNOWN, TRUE }

var _believed
## Object with `holds(subject, relation_name) -> bool`.
var _self_state
var _actor_role: StringName
## CompositionCatalogue, or null for content without states.
var _composition


func _init(believed_world, self_state, actor_role: StringName = &"actor", composition = null) -> void:
	assert(believed_world != null and self_state != null, "BelievedRequirementEvaluator requires beliefs and self state")
	_believed = believed_world
	_self_state = self_state
	_actor_role = actor_role
	_composition = composition


## The beliefs this evaluator reads.
func believed():
	return _believed


## `assumed` holds "role|relation" keys of actor relations to treat as true.
func evaluate(predicate, bindings, assumed: Dictionary = {}) -> int:
	match predicate.kind:
		RequirementPredicate.Kind.ALL_OF:
			var all := Truth.TRUE as int
			for child in predicate.children:
				all = mini(all, evaluate(child, bindings, assumed))
			return all
		RequirementPredicate.Kind.ANY_OF:
			var any := Truth.FALSE as int
			for child in predicate.children:
				any = maxi(any, evaluate(child, bindings, assumed))
			return any
		RequirementPredicate.Kind.NOT:
			return Truth.TRUE - evaluate(predicate.children[0], bindings, assumed)
		RequirementPredicate.Kind.HELD_IF:
			# Not known to be carried, or fixed into something: nothing to take first.
			if evaluate(predicate.children[0], bindings) != Truth.TRUE or _believed.is_bound(bindings.get_subject(predicate.role_name)):
				return Truth.TRUE
			return evaluate(predicate.children[1], bindings, assumed)
		RequirementPredicate.Kind.HAS_CAPABILITY:
			return _boolean(bindings, predicate.role_name, predicate.semantic_id.value)
		RequirementPredicate.Kind.PROPERTY_COMPARE:
			return _compare(predicate, bindings)
		RequirementPredicate.Kind.HAS_RELATION:
			return _relation(predicate, bindings, assumed)
		RequirementPredicate.Kind.QUANTITY_AT_LEAST:
			if not bindings.has(predicate.role_name):
				return Truth.UNKNOWN
			var amount = _believed.quantity(bindings.get_subject(predicate.role_name))
			if amount == null:
				return Truth.UNKNOWN
			return Truth.TRUE if float(amount) >= float(predicate.expected_value) else Truth.FALSE
	# Categories are not perceivable.
	return Truth.UNKNOWN


## [role, relation] of every relation to the actor the predicate mentions.
func actor_relations(predicate, result: Array = []) -> Array:
	if predicate.kind == RequirementPredicate.Kind.HAS_RELATION and predicate.other_role_name == _actor_role:
		result.append([predicate.role_name, predicate.semantic_id.value])
	for child in predicate.children:
		actor_relations(child, result)
	return result


func _boolean(bindings, role: StringName, property_name: StringName) -> int:
	if not bindings.has(role):
		return Truth.UNKNOWN
	var subject = bindings.get_subject(role)
	var value = _believed.property_value(subject, property_name)
	if value == null:
		return Truth.UNKNOWN
	if value == true and not _believed.blocking_state(subject, property_name, _composition).is_empty():
		return Truth.FALSE
	return Truth.TRUE if value == true else Truth.FALSE


func _compare(predicate, bindings) -> int:
	if not bindings.has(predicate.role_name):
		return Truth.UNKNOWN
	var value = _believed.property_value(bindings.get_subject(predicate.role_name), predicate.semantic_id.value)
	if value == null:
		return Truth.UNKNOWN
	var expected = predicate.expected_value
	var numbers: bool = (value is int or value is float) and (expected is int or expected is float)
	var passed := false
	match predicate.compare_op:
		RequirementPredicate.CompareOp.EQ: passed = (float(value) == float(expected)) if numbers else (value == expected)
		RequirementPredicate.CompareOp.NE: passed = (float(value) != float(expected)) if numbers else (value != expected)
		RequirementPredicate.CompareOp.LT: passed = numbers and float(value) < float(expected)
		RequirementPredicate.CompareOp.LTE: passed = numbers and float(value) <= float(expected)
		RequirementPredicate.CompareOp.GT: passed = numbers and float(value) > float(expected)
		RequirementPredicate.CompareOp.GTE: passed = numbers and float(value) >= float(expected)
	return Truth.TRUE if passed else Truth.FALSE


func _relation(predicate, bindings, assumed: Dictionary) -> int:
	if not bindings.has(predicate.role_name):
		return Truth.UNKNOWN
	if predicate.other_role_name == _actor_role:
		if assumed.has("%s|%s" % [predicate.role_name, predicate.semantic_id.value]):
			return Truth.TRUE
		var held: bool = _self_state.holds(bindings.get_subject(predicate.role_name), predicate.semantic_id.value)
		return Truth.TRUE if held else Truth.FALSE
	if not bindings.has(predicate.other_role_name):
		return Truth.UNKNOWN
	var believed: bool = _believed.has_relation(
		bindings.get_subject(predicate.role_name), predicate.semantic_id.value, bindings.get_subject(predicate.other_role_name)
	)
	return Truth.TRUE if believed else Truth.UNKNOWN
