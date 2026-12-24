class_name MaterialComposition
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const MaterialDefinition = preload("res://src/domain/content/material_definition.gd")
const MaterialAdjustment = preload("res://src/domain/content/material_adjustment.gd")
const EntityDefinition = preload("res://src/domain/content/entity_definition.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")

## Resolves one object's authored semantics against its single material (#152).
## Runs once at content load, so the result is an ordinary EntityDefinition and no runtime
## read path changes. Object values compose with the material's:
##   tags:       add to inherited tags, remove inherited tags, or replace the whole set;
##   numbers:    replaced outright, or added to / subtracted from the inherited value
##               (clamped to the property bounds);
##   booleans/symbols: only replaced.
## Contradictory declarations and references to absent inherited values are rejected.


static func compose(entity_id: DomainId, material: MaterialDefinition, adjustment: MaterialAdjustment, registry) -> MutationResult:
	var categories = _compose_set(material.categories(), adjustment.categories, adjustment.remove_categories, adjustment.replace_categories, "category")
	if not categories.ok:
		return categories
	var capabilities = _compose_set(material.capabilities(), adjustment.capabilities, adjustment.remove_capabilities, adjustment.replace_capabilities, "capability")
	if not capabilities.ok:
		return capabilities
	var perceivable = _compose_set(material.perceivable_tags(), adjustment.perceivable, adjustment.remove_perceivable, adjustment.replace_perceivable, "perceivable tag")
	if not perceivable.ok:
		return perceivable
	var properties = _compose_properties(material, adjustment, registry)
	if not properties.ok:
		return properties
	return MutationResult.success(&"material_composed", EntityDefinition.new(
		entity_id, categories.value, properties.value, capabilities.value, perceivable.value, material.id
	))


static func _compose_set(inherited: Array, added: Array, removed: Array, replace: bool, label: String) -> MutationResult:
	if replace:
		if not removed.is_empty():
			return _failure(&"conflicting_tag_composition", "A replaced %s set cannot also remove inherited %ss" % [label, label])
		return MutationResult.success(&"tags_composed", _unique(added))
	var inherited_keys := {}
	for item in inherited:
		inherited_keys[item.sort_key()] = true
	var added_keys := {}
	for item in added:
		added_keys[item.sort_key()] = true
	var removed_keys := {}
	for item in removed:
		var key: String = item.sort_key()
		if not inherited_keys.has(key):
			return _failure(&"unknown_inherited_tag", "Cannot remove %s %s: the material does not hold it" % [label, key])
		if added_keys.has(key):
			return _failure(&"conflicting_tag_composition", "Cannot both add and remove %s %s" % [label, key])
		removed_keys[key] = true
	var result: Array = []
	for item in inherited:
		if not removed_keys.has(item.sort_key()):
			result.append(item)
	for item in _unique(added):
		if not inherited_keys.has(item.sort_key()):
			result.append(item)
	return MutationResult.success(&"tags_composed", result)


static func _compose_properties(material: MaterialDefinition, adjustment: MaterialAdjustment, registry) -> MutationResult:
	var result: Dictionary = material.base_properties()
	for name in adjustment.base_properties.keys():
		result[DomainId.property(StringName(name)).key()] = adjustment.base_properties[name]
	for name in adjustment.add_properties.keys():
		if adjustment.subtract_properties.has(name) or adjustment.base_properties.has(name):
			return _failure(&"conflicting_property_composition", "Property %s is adjusted and set by the same object" % String(name))
		var step = _apply_delta(result, material, name, adjustment.add_properties[name], 1.0, registry)
		if not step.ok:
			return step
	for name in adjustment.subtract_properties.keys():
		if adjustment.base_properties.has(name):
			return _failure(&"conflicting_property_composition", "Property %s is adjusted and set by the same object" % String(name))
		var step = _apply_delta(result, material, name, adjustment.subtract_properties[name], -1.0, registry)
		if not step.ok:
			return step
	return MutationResult.success(&"properties_composed", result)


static func _apply_delta(result: Dictionary, material: MaterialDefinition, name, amount, direction: float, registry) -> MutationResult:
	var property_id = DomainId.property(StringName(name))
	if not (amount is int or amount is float) or not is_finite(float(amount)) or float(amount) < 0.0:
		return _failure(&"invalid_property_adjustment", "Adjustment of %s must be a finite non-negative number" % String(name))
	var definition = registry.get_property_definition(property_id)
	if definition == null:
		return _failure(&"unknown_property_adjustment", "Adjusted property %s is not defined" % String(name))
	if definition.value_family != PropertyDefinition.ValueFamily.NUMBER:
		return _failure(&"non_numeric_property_adjustment", "Only numeric properties can be added to or subtracted from: %s" % String(name))
	if not material.has_base_property(property_id) or not (material.get_base_property(property_id) is int or material.get_base_property(property_id) is float):
		return _failure(&"missing_inherited_property", "The material gives no numeric value for %s to adjust" % String(name))
	var value := float(material.get_base_property(property_id)) + direction * float(amount)
	if definition.min_value != null:
		value = maxf(value, float(definition.min_value))
	if definition.max_value != null:
		value = minf(value, float(definition.max_value))
	result[property_id.key()] = value
	return MutationResult.success(&"property_adjusted")


static func _unique(items: Array) -> Array:
	var seen := {}
	var result: Array = []
	for item in items:
		var key: String = item.sort_key()
		if not seen.has(key):
			seen[key] = true
			result.append(item)
	return result


static func _failure(code: StringName, message: String) -> MutationResult:
	return MutationResult.failure(code, [message])
