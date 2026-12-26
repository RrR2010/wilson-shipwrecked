class_name EntityDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")
const PerceivableTag = preload("res://src/domain/content/perceivable_tag.gd")

## Immutable-after-construction authored semantics for an entity family.
## Runtime mutable state belongs to EntityInstance/World, never here.

var id: DomainId
## The one material this definition inherits from, or null for a standalone object (#152).
var material_id: DomainId = null
## Big enough to be seen from a neighbouring region.
var landmark := false
## What anything made of just these parts is called, when it comes of something else.
var canonical := false
## Made at load for what something turns into, and written by nobody.
var generated := false
## What follows from its parts, or null for content written without them (ObjectComposition).
var composition = null
var _categories: Dictionary = {}
var _base_properties: Dictionary = {}
var _capabilities: Dictionary = {}
var _perceivable_tags: Array = []


func _init(
	p_id: DomainId,
	p_categories: Array = [],
	p_base_properties: Dictionary = {},
	p_capabilities: Array = [],
	p_perceivable_tags: Array = [],
	p_material_id: DomainId = null
) -> void:
	assert(p_id != null, "EntityDefinition requires EntityTypeId")
	p_id.assert_kind(DomainId.Kind.ENTITY_TYPE)
	id = p_id
	if p_material_id != null:
		p_material_id.assert_kind(DomainId.Kind.MATERIAL)
	material_id = p_material_id

	for category_id in p_categories:
		assert(category_id is DomainId, "categories must contain DomainId")
		category_id.assert_kind(DomainId.Kind.CATEGORY)
		_categories[category_id.key()] = true

	for property_key in p_base_properties.keys():
		_base_properties[property_key] = p_base_properties[property_key]

	for capability_id in p_capabilities:
		assert(capability_id is DomainId, "capabilities must contain DomainId")
		capability_id.assert_kind(DomainId.Kind.CAPABILITY)
		_capabilities[capability_id.key()] = true

	for tag in p_perceivable_tags:
		assert(tag is PerceivableTag, "perceivable tags must contain PerceivableTag")
		_perceivable_tags.append(tag)
	_perceivable_tags.sort_custom(func(a, b): return a.sort_key() < b.sort_key())


func has_category(category_id: DomainId) -> bool:
	category_id.assert_kind(DomainId.Kind.CATEGORY)
	return _categories.has(category_id.key())


func has_capability(capability_id: DomainId) -> bool:
	capability_id.assert_kind(DomainId.Kind.CAPABILITY)
	return _capabilities.has(capability_id.key())


func get_base_property(property_id: DomainId) -> Variant:
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	return _base_properties.get(property_id.key())


func has_base_property(property_id: DomainId) -> bool:
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	return _base_properties.has(property_id.key())


func perceivable_tags() -> Array:
	return _perceivable_tags.duplicate()


func base_property_keys() -> Array:
	var result: Array = _base_properties.keys()
	result.sort_custom(func(a, b): return String(a) < String(b))
	return result


func describe() -> Dictionary:
	var result := {
		"id": id.sort_key(),
		"categories": _sorted_string_keys(_categories),
		"properties": _sorted_string_keys(_base_properties),
		"capabilities": _sorted_string_keys(_capabilities),
		"perceivable": _perceivable_descriptions(),
	}
	if material_id != null:
		result["material"] = material_id.sort_key()
	return result


func _perceivable_descriptions() -> Array[String]:
	var result: Array[String] = []
	for tag in _perceivable_tags:
		result.append(tag.sort_key())
	return result


func _sorted_string_keys(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for key in source.keys():
		result.append(String(key))
	result.sort()
	return result


func stable_key() -> String:
	return id.sort_key()
