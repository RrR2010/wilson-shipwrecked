class_name ThingLikeness
extends RefCounted

## What a thing is like to Wilson, as a few named characteristics, and how much two
## things have in common. It reads his beliefs and what is authored of the kind he
## takes the thing for, never the World.
##
## A characteristic is "individual", "kind", "form", "form_family", "material",
## "material_family", "size", "category", or one of a family of many: "look:x",
## "quality:x", "feature:x" (a symbol such as a colour) and "band:x" (its state).

const DomainId = preload("res://src/domain/core/domain_id.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const CoreMind = preload("res://src/domain/content/core_mind.gd")

const INDIVIDUAL: StringName = &"individual"
const KIND: StringName = &"kind"
const CATEGORY: StringName = &"category"
const LOOK := "look:"
const QUALITY := "quality:"
const FEATURE := "feature:"
const BAND := "band:"
const PRESENT := "yes"

## GUARDS_AND_CALIBRATION.md §11.18; calibration starts.
const WEIGHTS := {
	"individual": 4.0, "kind": 3.0, "form": 2.0, "material": 2.0, "feature": 1.5, "look": 1.5, "quality": 1.5,
	"size": 1.0, "form_family": 1.0, "material_family": 1.0, "band": 0.5, "category": 0.5,
}
## A family says less than what belongs to it, and counts only when that differs.
const FAMILIES := {&"form": &"form_family", &"material": &"material_family"}

var _content
## kind -> its authored part of the signature. Derived from sealed content.
var _by_kind: Dictionary = {}


func _init(content) -> void:
	assert(content != null, "ThingLikeness requires ContentRegistry")
	_content = content


## characteristic -> value; empty for a thing of which he knows no kind.
func signature(subject, believed) -> Dictionary:
	var kind: StringName = believed.kind_of(subject)
	if kind == &"":
		return {}
	var result: Dictionary = _authored(kind).duplicate()
	result[INDIVIDUAL] = String(subject.key())
	var can := {}
	var features: Dictionary = believed.features_of(subject)
	for name in features:
		var value = features[name]
		if value is bool:
			if value:
				can[name] = true
				if _is_quality(name):
					result[StringName(QUALITY + String(name))] = PRESENT
			continue
		var property_id = DomainId.property(name)
		var axis = null if _content.composition == null else _content.composition.axis_of_property(property_id)
		if axis != null:
			result[StringName(BAND + String(axis.id))] = String(axis.number_definition.band_of(float(value)))
			continue
		var definition = _content.get_property_definition(property_id)
		if definition != null and definition.value_family == PropertyDefinition.ValueFamily.SYMBOL:
			result[StringName(FEATURE + String(name))] = String(value)
	result[CATEGORY] = String(CoreMind.category_of(_kind_definition(kind), can))
	return result


## How much of what is recalled the thing has, within [0,1].
static func likeness(recalled: Dictionary, thing: Dictionary) -> float:
	var total := 0.0
	var shared := 0.0
	for name in recalled:
		# With the thing itself in mind, its family adds nothing.
		if (name == &"form_family" and recalled.has(&"form")) or (name == &"material_family" and recalled.has(&"material")):
			continue
		var weight := weight_of(name)
		total += weight
		if thing.get(name) == recalled[name]:
			shared += weight
		elif FAMILIES.has(name) and recalled.has(FAMILIES[name]) and recalled[FAMILIES[name]] == thing.get(FAMILIES[name]):
			shared += weight * 0.5
	return 0.0 if total <= 0.0 else shared / total


static func weight_of(name: StringName) -> float:
	return WEIGHTS[String(name).get_slice(":", 0)]


## The category of a kind he recalls, going by the kind alone; of nothing he knows, any thing.
func category_of_kind(kind: StringName) -> StringName:
	return CoreMind.category_of(null if kind == &"" else _kind_definition(kind), {})


func _authored(kind: StringName) -> Dictionary:
	if not _by_kind.has(kind):
		var result := {KIND: String(kind)}
		var definition = _kind_definition(kind)
		if definition != null and definition.composition != null:
			var part = definition.composition.main_part()
			result[&"form"] = String(part.form.id)
			result[&"form_family"] = String(part.form.family)
			result[&"material"] = String(part.material.id.value)
			result[&"material_family"] = String(part.material.family)
			result[&"size"] = String(part.size)
			for look in definition.composition.looks:
				result[StringName(LOOK + String(look))] = PRESENT
		_by_kind[kind] = result
	return _by_kind[kind]


func _kind_definition(kind: StringName):
	return _content.get_entity_definition(DomainId.entity_type(kind))


func _is_quality(name: StringName) -> bool:
	return _content.composition != null and _content.composition.qualities().any(func(quality): return quality.property_id.value == name)
