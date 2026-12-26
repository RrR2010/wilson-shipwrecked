class_name FormDefinition
extends "res://src/domain/content/content_definition.gd"

## How a part is shaped (DOMAIN_CATALOGS.md §18). It says nothing of what the shape
## is good for: that is derived.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const TraitCondition = preload("res://src/domain/composition/trait_condition.gd")

const KEYS: Array[String] = ["id", "family", "traits", "requires_material"]
## A shape hollower than this has a mouth, and only such a shape has one.
const HOLLOW := 0.0

var id: StringName
var family: StringName
var traits: Dictionary
## Any one of these conditions on the material will do; none asks for nothing.
var requires_material: Array = []


## Why the record is no form, or "".
static func problem(record: Dictionary) -> String:
	if not TraitSchema.is_name(record.get("family")):
		return "family is missing"
	var found := TraitSchema.problem(record.get("traits"), TraitSchema.FORM)
	if found != "":
		return found
	if (float(record["traits"]["cavity"]) > HOLLOW) == (record["traits"]["mouth"] == "none"):
		return "trait mouth must be none for a solid form, and only for one"
	for need in _needs(record):
		found = TraitCondition.problem({"material": need})
		if found != "":
			return "requires_material: %s" % found
	return ""


static func _needs(record: Dictionary) -> Array:
	var needs = record.get("requires_material", [])
	return needs if needs is Array else [needs]


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	family = StringName(record["family"])
	traits = TraitSchema.normalised(record["traits"])
	for need in _needs(record):
		requires_material.append(TraitCondition.new({"material": need}))


func admits(material_facts: Dictionary) -> bool:
	return requires_material.is_empty() or requires_material.any(func(need): return need.holds({&"material": material_facts}))


func is_hollow() -> bool:
	return traits[&"cavity"] > HOLLOW


func stable_key() -> String:
	return String(id)
