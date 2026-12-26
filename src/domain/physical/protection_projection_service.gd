class_name ProtectionProjectionService
extends RefCounted

const ProtectionProjection = preload("res://src/domain/physical/protection_projection.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const EffectivePropertyValueResolver = preload("res://src/domain/physical/effective_property_value_resolver.gd")

## What a thing must be able to do to keep anything off what it lies over.
const KEEPS_OFF: StringName = &"keeps_off"

var _keeps_off = DomainId.capability(KEEPS_OFF)
var _world_query
var _rules: Array
var _property_values


func _init(world_query, rules: Array, property_values = null) -> void:
	assert(world_query != null, "ProtectionProjectionService requires WorldQuery")
	_world_query = world_query
	_rules = rules.duplicate()
	_property_values = property_values if property_values != null else EffectivePropertyValueResolver.new(world_query)
	assert(_property_values.has_method("get_value"), "Protection property resolver must implement get_value(subject, property_id)")


func derive_for_target(target, exposure_kind: StringName) -> Array:
	assert(target != null, "derive_for_target requires target")
	assert(exposure_kind != &"", "derive_for_target requires exposure kind")
	var result: Array = []
	for rule in _rules:
		if rule == null or rule.exposure_kind != exposure_kind:
			continue
		for relation in _world_query.find_relations(rule.relation_type, null, target):
			var coverage_value = _property_values.get_value(relation.subject, rule.coverage_property)
			var strength_value = _property_values.get_value(relation.subject, rule.strength_property)
			if not _unit_numeric(coverage_value) or not _unit_numeric(strength_value):
				continue
			result.append(ProtectionProjection.new(
				relation.subject,
				target,
				exposure_kind,
				float(coverage_value),
				float(strength_value),
				{"rule_id": rule.id, "relation_key": relation.key()}
			))
	result.append_array(_covers(target, exposure_kind))
	if result.size() > 1:
		result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result


func _unit_numeric(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0 and float(value) <= 1.0


## What lies over the thing, or over what holds it, and the place itself.
func _covers(target, exposure_kind: StringName) -> Array:
	var result: Array = []
	var under = target
	var passed := {}
	while under != null and not passed.has(under.key()):
		passed[under.key()] = true
		for type_id in RelationTypes.ids_with_trait(RelationType.SHELTERS):
			for relation in _world_query.find_relations(type_id, null, under):
				var cover = _world_query.composition_of(relation.subject)
				if cover == null or not _world_query.has_authored_capability(relation.subject, _keeps_off):
					continue
				var beneath = _world_query.composition_of(under)
				var reach: float = 1.0 if beneath == null else minf(1.0, cover.breadth() / beneath.breadth())
				result.append(ProtectionProjection.new(relation.subject, target, exposure_kind, reach, cover.tightness(), {"relation_key": relation.key()}))
		var holder = null
		for type_id in RelationTypes.ids_with_trait(RelationType.CONCEALS):
			for relation in _world_query.find_relations(type_id, under):
				holder = relation.object
		under = holder
	var sheltered: float = _world_query.roof_share(target, exposure_kind)
	if sheltered > 0.0:
		result.append(ProtectionProjection.new(
			RuntimeWorldRef.place(_world_query.get_runtime_place(target)), target, exposure_kind, 1.0, sheltered, {}))
	return result
