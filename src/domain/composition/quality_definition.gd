class_name QualityDefinition
extends "res://src/domain/content/content_definition.gd"

## What a lasting stimulus is like to whoever takes it in, by one sense
## (DOMAIN_CATALOGS.md §18). Animals and Wilson react to a quality and never to the
## object it comes from.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")

const KEYS: Array[String] = ["id", "sense"]

var id: StringName
var sense: StringName
## What Wilson believes of a thing that has it: true or false.
var property_id
var definition


static func problem(record: Dictionary) -> String:
	if not TraitSchema.is_name(record.get("sense")) or not EffectDefinition.SENSES.has(StringName(record["sense"])):
		return "sense must be one of %s, not %s" % [EffectDefinition.SENSES, record.get("sense")]
	return ""


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	sense = StringName(record["sense"])
	property_id = DomainId.property(StringName("%s_%s" % [sense, id]))
	definition = PropertyDefinition.new(property_id, PropertyDefinition.ValueFamily.BOOLEAN)


func stable_key() -> String:
	return String(id)
