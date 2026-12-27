class_name TraitSchema
extends RefCounted

## The closed list of characteristics that forms and materials have (DOMAIN_CATALOGS.md
## §18). A new characteristic is one line here and its value in every item: a missing
## one is refused, so that nothing is silently soft or light.

## A list gives the allowed names; UNIT is a number from 0 to 1.
const UNIT := "unit"
const FORM := {
	# What is standing is rooted: nothing about it can be picked up, laid or built with.
	&"axis": [&"compact", &"flat", &"long", &"loose", &"standing"],
	&"thinness": UNIT, &"flatness": UNIT, &"roll": UNIT, &"cavity": UNIT,
	&"mouth": [&"none", &"wide", &"narrow", &"both"],
	&"edge": UNIT, &"point": UNIT, &"gaps": UNIT,
}
const MATERIAL := {
	&"density": UNIT, &"hardness": UNIT, &"toughness": UNIT, &"flexibility": UNIT,
	&"absorbency": UNIT, &"watertight": UNIT,
	&"breaks": [&"cracks", &"shatters", &"tears", &"squashes", &"crumbles", &"bends", &"none"],
	&"shine": UNIT,
}
## Yes/no marks of a material; one left out is a no.
const MATERIAL_MARKS: Array[StringName] = [&"granular", &"food", &"dissolves", &"rusts", &"ripens"]
## What is worked out of an object's parts (ObjectComposition).
const DERIVED := {&"sharp": TYPE_FLOAT, &"rigid": TYPE_BOOL, &"bend": TYPE_FLOAT, &"weight": TYPE_FLOAT, &"volume": TYPE_FLOAT, &"joins": TYPE_BOOL}

const SIZES: Array[StringName] = [&"S", &"M", &"L"]
## How much room a part of each size takes, in volumes of a small one.
const VOLUMES := {&"S": 1.0, &"M": 4.0, &"L": 16.0}


## Why these traits do not describe an item, or "".
static func problem(traits: Variant, schema: Dictionary, marks: Array[StringName] = []) -> String:
	if not (traits is Dictionary):
		return "traits must be a Dictionary"
	for name in schema:
		if not traits.has(String(name)):
			return "trait %s is missing" % name
	for name in traits:
		var value = traits[name]
		if marks.has(StringName(name)):
			if not (value is bool):
				return "mark %s must be true or false" % name
		elif not schema.has(StringName(name)):
			return "unknown trait %s" % name
		elif schema[StringName(name)] is Array:
			if not (value is String) or not schema[StringName(name)].has(StringName(value)):
				return "trait %s must be one of %s, not %s" % [name, schema[StringName(name)], value]
		elif not is_number(value) or float(value) < 0.0 or float(value) > 1.0:
			return "trait %s must be a number from 0 to 1, not %s" % [name, value]
	return ""


## Names as StringName, numbers as float, marks filled in.
static func normalised(traits: Dictionary, marks: Array[StringName] = []) -> Dictionary:
	var result := {}
	for mark in marks:
		result[mark] = false
	for name in traits:
		var value = traits[name]
		result[StringName(name)] = StringName(value) if value is String else (value if value is bool else float(value))
	return result


## Why these are not stimuli a thing sends, or "". `keys` are those besides the
## stimulus and its strength.
static func emissions_problem(records: Variant, keys: Array = []) -> String:
	if not (records is Array):
		return "emits must be a list"
	for record in records:
		if not (record is Dictionary) or not record.has_all(["stimulus", "strength"] + keys) or record.size() != 2 + keys.size() \
				or not is_name(record["stimulus"]) or not keys.all(func(key): return is_name(record[key])):
			return "emits needs %s and nothing else" % ", ".join(["stimulus", "strength"] + keys)
		if not is_number(record["strength"]) or float(record["strength"]) <= 0.0 or float(record["strength"]) > 1.0:
			return "emits needs a strength above 0 and up to 1"
	return ""


static func emissions(records: Array) -> Array:
	return records.map(func(record): return {"stimulus": StringName(record["stimulus"]), "strength": float(record["strength"])})


static func is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


static func is_name(value: Variant) -> bool:
	return (value is String or value is StringName) and not String(value).is_empty()
