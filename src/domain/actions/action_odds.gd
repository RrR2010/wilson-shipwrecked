class_name ActionOdds
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Chance of one outcome, derived from properties of the participants:
## clamp(bias + sum(weight * property of role), 0, 1).
## At least one term is required, so odds are never a constant. A participant that
## lacks a named property gives no chance at all.

class Term:
	extends RefCounted
	var role_name: StringName
	var property_id
	var weight: float

	func _init(p_role_name: StringName, p_property_id, p_weight: float) -> void:
		assert(p_role_name != &"", "Odds term requires a role")
		assert(p_property_id != null, "Odds term requires a property")
		p_property_id.assert_kind(DomainId.Kind.PROPERTY)
		assert(is_finite(p_weight), "Odds weight must be finite")
		role_name = p_role_name
		property_id = p_property_id
		weight = p_weight


var bias: float
var terms: Array = []


func _init(p_bias: float, p_terms: Array) -> void:
	assert(is_finite(p_bias), "Odds bias must be finite")
	assert(not p_terms.is_empty(), "Odds require at least one property term")
	bias = p_bias
	terms = p_terms.duplicate()


func chance(bindings, property_values) -> float:
	var total := bias
	for term in terms:
		if not bindings.has(term.role_name):
			return 0.0
		var value = property_values.get_value(bindings.get_subject(term.role_name), term.property_id)
		if not (value is int or value is float) or not is_finite(float(value)):
			return 0.0
		total += term.weight * float(value)
	return clampf(total, 0.0, 1.0)
