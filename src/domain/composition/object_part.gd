class_name ObjectPart
extends RefCounted

## One part of an authored object: a form, a material and a size, in a role. Parts are
## embedded: a thing is one entity until something takes it apart.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

const KEYS: Array[String] = ["role", "form", "material", "size", "joined_to", "joins", "within", "function", "closed"]
## What a part may be for beyond its shape. Kept, and read by nothing yet.
const FUNCTIONS: Array[StringName] = [&"inscription", &"mechanism"]

var role: StringName
var form
var material
var size: StringName
var joined_to: StringName
## The roles it holds together. What it could tie or hold otherwise is in use.
var joins: Array[StringName] = []
## The role it is enclosed by, out of reach of anything outside.
var within: StringName
var function: StringName
## Its mouth is shut: nothing falls in and nothing can be poured in or out. Fixed by
## the object until closing is a state.
var closed := false


func _init(record: Dictionary, p_form, p_material) -> void:
	role = StringName(record["role"])
	form = p_form
	material = p_material
	size = StringName(record["size"])
	joined_to = StringName(record.get("joined_to", ""))
	for name in record.get("joins", []):
		joins.append(StringName(name))
	within = StringName(record.get("within", ""))
	function = StringName(record.get("function", ""))
	closed = record.get("closed", false)


## The part written out again. `alone`: as it is once nothing joins or encloses it.
func record(alone := false) -> Dictionary:
	var result := {"role": String(role), "form": String(form.id), "material": String(material.id.value), "size": String(size)}
	if closed:
		result["closed"] = true
	if function != &"":
		result["function"] = String(function)
	if alone:
		result["role"] = "body"
		return result
	if joined_to != &"":
		result["joined_to"] = String(joined_to)
	if within != &"":
		result["within"] = String(within)
	if not joins.is_empty():
		result["joins"] = joins.map(func(name): return String(name))
	return result


func is_exposed() -> bool:
	return within == &""


func is_free() -> bool:
	return is_exposed() and joins.is_empty()


func volume() -> float:
	return TraitSchema.VOLUMES[size]
