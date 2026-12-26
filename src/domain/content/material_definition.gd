class_name MaterialDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")
const PerceivableTag = preload("res://src/domain/content/perceivable_tag.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

## Immutable authored behaviour shared by every object that names this material (#152).
## A material defines tags and numeric characteristics only; it is not an object and has
## no runtime state. An object with one material inherits these values and may compose
## or replace them at content load (see MaterialComposition).

var id: DomainId
## Empty for a material no form can be made of.
var family: StringName
var traits: Dictionary = {}
var _categories: Dictionary = {}
var _base_properties: Dictionary = {}
var _capabilities: Dictionary = {}
var _perceivable_tags: Array = []


func _init(
	p_id: DomainId,
	p_categories: Array = [],
	p_base_properties: Dictionary = {},
	p_capabilities: Array = [],
	p_perceivable_tags: Array = []
) -> void:
	assert(p_id != null, "MaterialDefinition requires MaterialId")
	p_id.assert_kind(DomainId.Kind.MATERIAL)
	id = p_id

	for category_id in p_categories:
		assert(category_id is DomainId, "categories must contain DomainId")
		category_id.assert_kind(DomainId.Kind.CATEGORY)
		_categories[category_id.key()] = category_id

	for property_key in p_base_properties.keys():
		_base_properties[property_key] = p_base_properties[property_key]

	for capability_id in p_capabilities:
		assert(capability_id is DomainId, "capabilities must contain DomainId")
		capability_id.assert_kind(DomainId.Kind.CAPABILITY)
		_capabilities[capability_id.key()] = capability_id

	for tag in p_perceivable_tags:
		assert(tag is PerceivableTag, "perceivable tags must contain PerceivableTag")
		_perceivable_tags.append(tag)
	_perceivable_tags.sort_custom(func(a, b): return a.sort_key() < b.sort_key())


## `p_traits` must have no TraitSchema.problem().
func set_traits(p_family: StringName, p_traits: Dictionary) -> void:
	family = p_family
	traits = TraitSchema.normalised(p_traits, TraitSchema.MATERIAL_MARKS)


func has_category(category_id: DomainId) -> bool:
	category_id.assert_kind(DomainId.Kind.CATEGORY)
	return _categories.has(category_id.key())


func has_capability(capability_id: DomainId) -> bool:
	capability_id.assert_kind(DomainId.Kind.CAPABILITY)
	return _capabilities.has(capability_id.key())


func has_base_property(property_id: DomainId) -> bool:
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	return _base_properties.has(property_id.key())


func get_base_property(property_id: DomainId) -> Variant:
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	return _base_properties.get(property_id.key())


## Returned in sorted key order so composition is independent of insertion order.
func categories() -> Array:
	return _sorted_by_key(_categories)


func capabilities() -> Array:
	return _sorted_by_key(_capabilities)


func base_properties() -> Dictionary:
	return _base_properties.duplicate()


func base_property_keys() -> Array:
	var result: Array = _base_properties.keys()
	result.sort_custom(func(a, b): return String(a) < String(b))
	return result


func perceivable_tags() -> Array:
	return _perceivable_tags.duplicate()


func _sorted_by_key(source: Dictionary) -> Array:
	var keys: Array = source.keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	var result: Array = []
	for key in keys:
		result.append(source[key])
	return result


func stable_key() -> String:
	return id.sort_key()
