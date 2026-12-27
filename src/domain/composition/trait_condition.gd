class_name TraitCondition
extends RefCounted

## A condition on the characteristics of one part of a thing:
## {"form": {...}, "material": {...}, "size": ..., "derived": {...}}. Every check must
## hold. A check is a value, a list of values, or {"min", "max"}. "id" and "family"
## can be asked of a form or a material too, though a trait says more.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

const SECTIONS: Array[StringName] = [&"form", &"material", &"size", &"derived"]

## [{section, name, any: Array or null, min: float, max: float}]
var _checks: Array = []


## Why the record is no condition, or "".
static func problem(record: Variant, sections: Array[StringName] = SECTIONS) -> String:
	if not (record is Dictionary) or record.is_empty():
		return "a condition needs at least one check"
	for section in record:
		if not sections.has(StringName(section)):
			return "unknown section %s" % section
		if StringName(section) == &"size":
			var found := _size_problem(record[section])
			if found != "":
				return found
			continue
		if not (record[section] is Dictionary) or record[section].is_empty():
			return "section %s needs at least one check" % section
		for name in record[section]:
			var found := _check_problem(StringName(section), StringName(name), record[section][name])
			if found != "":
				return found
	return ""


static func _size_problem(check: Variant) -> String:
	var named: Array = check.values() if check is Dictionary else (check if check is Array else [check])
	if named.is_empty() or (check is Dictionary and check.keys().any(func(key): return not ["min", "max"].has(String(key)))):
		return "size is a size, a list of sizes, or a min and a max"
	for size in named:
		if not (size is String) or not TraitSchema.SIZES.has(StringName(size)):
			return "unknown size %s" % size
	if check is Dictionary and check.has_all(["min", "max"]) and _rank(check["min"]) > _rank(check["max"]):
		return "size has its min above its max"
	return ""


static func _check_problem(section: StringName, name: StringName, check: Variant) -> String:
	var label := "%s.%s" % [section, name]
	var kind: Variant = null
	match section:
		&"form":
			kind = TraitSchema.FORM.get(name)
		&"material":
			kind = TYPE_BOOL if TraitSchema.MATERIAL_MARKS.has(name) else TraitSchema.MATERIAL.get(name)
		&"derived":
			kind = TraitSchema.DERIVED.get(name)
	if kind == null:
		if section == &"derived" or not [&"id", &"family"].has(name):
			return "unknown trait %s" % label
		kind = TYPE_STRING_NAME
	if check is Dictionary:
		if kind is Array or kind is int and kind != TYPE_FLOAT:
			return "%s is not a number to compare" % label
		if check.is_empty() or check.keys().any(func(key): return not ["min", "max"].has(String(key))) \
				or not check.values().all(func(value): return TraitSchema.is_number(value)):
			return "%s takes a min and a max" % label
		if float(check.get("min", -INF)) > float(check.get("max", INF)):
			return "%s has its min above its max" % label
		if kind is String and (float(check.get("min", 0.0)) > 1.0 or float(check.get("max", 1.0)) < 0.0):
			return "%s goes from 0 to 1" % label
		return ""
	for value in check if check is Array else [check]:
		var fits := false
		if kind is Array:
			fits = value is String and kind.has(StringName(value))
		elif kind is int and kind == TYPE_BOOL:
			fits = value is bool
		elif kind is int and kind == TYPE_STRING_NAME:
			fits = TraitSchema.is_name(value)
		else:
			fits = TraitSchema.is_number(value)
		if not fits:
			return "%s cannot be %s" % [label, value]
	return "%s takes at least one value" % label if check is Array and check.is_empty() else ""


static func _rank(size: Variant) -> int:
	return TraitSchema.SIZES.find(StringName(size))


## `record` must have no problem().
func _init(record: Dictionary) -> void:
	for section in record:
		if StringName(section) == &"size":
			_add(&"size", &"rank", _ranked(record[section]))
			continue
		for name in record[section]:
			_add(StringName(section), StringName(name), record[section][name])


func _ranked(check: Variant) -> Variant:
	if check is Dictionary:
		var result := {}
		for key in check:
			result[key] = _rank(check[key])
		return result
	return (check if check is Array else [check]).map(func(size): return float(_rank(size)))


func _add(section: StringName, name: StringName, check: Variant) -> void:
	if check is Dictionary:
		_checks.append({"section": section, "name": name, "any": null, "min": float(check.get("min", -INF)), "max": float(check.get("max", INF))})
		return
	var values: Array = (check if check is Array else [check]).map(func(value):
		return StringName(value) if value is String else (value if value is bool else float(value)))
	_checks.append({"section": section, "name": name, "any": values, "min": 0.0, "max": 0.0})


## `facts` is what ObjectComposition.facts_of() gives.
func holds(facts: Dictionary) -> bool:
	for check in _checks:
		var value = facts[check.section][check.name]
		if check.any != null:
			if not check.any.any(func(wanted): return typeof(wanted) == typeof(value) and wanted == value):
				return false
		elif value < check.min or value > check.max:
			return false
	return true


## A form or material it names that the catalogue has not, or "".
func unknown_name(catalogue) -> String:
	for check in _checks:
		if check.name != &"id" and check.name != &"family":
			continue
		var items: Array = catalogue.forms() if check.section == &"form" else catalogue.materials()
		var names: Array = items.map(func(item):
			if check.name == &"family":
				return item.family
			return item.id if check.section == &"form" else item.id.value)
		for wanted in check.any:
			if not names.has(wanted):
				return "unknown %s %s %s" % [check.section, check.name, wanted]
	return ""


## Whether a part like this could be in some object where it holds. The object may
## weigh more than the part alone, and the part may hold others together in it.
func could_hold(facts: Dictionary) -> bool:
	var heaviest: Dictionary = facts.duplicate()
	for check in _checks:
		if check.name == &"weight" and check.any == null and facts[&"derived"][&"weight"] < check.min:
			heaviest[&"derived"] = heaviest[&"derived"].merged({&"weight": check.min}, true)
		elif check.name == &"joins":
			heaviest[&"derived"] = heaviest[&"derived"].merged({&"joins": check.any[0]}, true)
	return holds(heaviest)


## What it asks about, as "section.name".
func reads() -> Array:
	return _checks.map(func(check): return "%s.%s" % [check.section, check.name])


## How many things it asks: the more, the more specific.
func check_count() -> int:
	return _checks.size()
