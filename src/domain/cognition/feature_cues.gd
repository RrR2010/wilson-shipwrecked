class_name FeatureCues
extends RefCounted

## What a try is seen as made of (DOMAIN_MODEL.md §15): the act, and each feature
## Wilson perceives of each participant, tied to its role. A capability the act
## already requires of that role is always there and explains nothing. Reads his
## beliefs and authored definitions only.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const MAX_ACTIVE := 12
const BANDS: Array[String] = ["low", "mid", "high"]


## Sorted, the base included. Past the cap the roles take turns, in name order.
## A null `action` is something that happened to him: no feature is required of it.
static func derive(action, bindings, believed, content, actor_role: StringName = &"actor") -> Array:
	var required := {} if action == null else required_labels(action.requirements)
	var roles: Array = bindings.role_names().filter(func(role): return role != actor_role)
	roles.sort_custom(func(a, b): return String(a) < String(b))
	var per_role: Array = []
	for role in roles:
		var features: Dictionary = believed.features_of(bindings.get_subject(role))
		var names: Array = features.keys()
		names.sort_custom(func(a, b): return String(a) < String(b))
		var cues: Array = []
		for name in names:
			var cue := _cue(role, name, features[name], content)
			if not cue.is_empty() and not required.has(cue):
				cues.append(cue)
		per_role.append(cues)
	var result: Array = [HunchTable.BASE]
	var index := 0
	while result.size() < MAX_ACTIVE and per_role.any(func(cues): return index < cues.size()):
		for cues in per_role:
			if index < cues.size() and result.size() < MAX_ACTIVE:
				result.append(cues[index])
		index += 1
	result.sort()
	return result


## The cue of each feature of one participant, sorted.
static func labels(role: StringName, features: Dictionary, content) -> Array:
	var result: Array = []
	for name in features:
		var cue := _cue(role, name, features[name], content)
		if not cue.is_empty():
			result.append(cue)
	result.sort()
	return result


static func label(role: StringName, name: StringName) -> String:
	return "%s.%s" % [role, name]


## "role.capability" for each capability the act cannot do without.
static func required_labels(predicate) -> Dictionary:
	var result := {}
	if predicate.kind == RequirementPredicate.Kind.HAS_CAPABILITY:
		result[label(predicate.role_name, predicate.semantic_id.value)] = true
	elif predicate.kind == RequirementPredicate.Kind.ALL_OF:
		for child in predicate.children:
			result.merge(required_labels(child))
	return result


## A yes/no feature is its label; a number is its declared band, or else one of
## three bands of its declared range; a symbol is itself. What is false or has no range says nothing.
static func _cue(role: StringName, name: StringName, value: Variant, content) -> String:
	if value is bool:
		return label(role, name) if value else ""
	if value is int or value is float:
		var definition = content.get_property_definition(DomainId.property(name))
		if definition == null or definition.min_value == null or definition.max_value == null \
				or float(definition.max_value) <= float(definition.min_value):
			return ""
		if not definition.bands.is_empty():
			return "%s=%s" % [label(role, name), definition.band_of(float(value))]
		var share := (float(value) - float(definition.min_value)) / (float(definition.max_value) - float(definition.min_value))
		return "%s=%s" % [label(role, name), BANDS[clampi(int(share * BANDS.size()), 0, BANDS.size() - 1)]]
	return "%s=%s" % [label(role, name), value]
