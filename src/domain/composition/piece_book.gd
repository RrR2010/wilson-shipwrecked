class_name PieceBook
extends RefCounted

## What a thing's parts turn into when it breaks, comes apart or becomes something
## else, worked out at load so that every result is ordinary sealed content. Pieces are
## a size smaller; what is of the smallest size breaks once into pieces of that size,
## and those into one heap, so that breaking ends.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")

const LOOSE: StringName = &"loose"


## The form and the material an effect gives a part: {form, material}.
static func turned(part, effect, catalogue) -> Dictionary:
	var form_name: StringName = effect.name_of(&"piece_form") if effect.operation == EffectDefinition.SPLIT else effect.name_of(&"form")
	var material_name: StringName = EffectDefinition.SAME if effect.operation == EffectDefinition.SPLIT else effect.name_of(&"material")
	return {
		"form": part.form if form_name == EffectDefinition.SAME else catalogue.form(form_name),
		"material": part.material if material_name == EffectDefinition.SAME else catalogue.material(material_name),
	}


## [{parts: records of one result, count, heap: records of the heap it joins when there
## are too many, or null}] of a use of an effect; empty when it turns into nothing else.
static func results(composition, reaction: Dictionary, use: Dictionary, catalogue) -> Array:
	match use.effect.operation:
		EffectDefinition.REMOVE:
			return _left_without(composition.parts, reaction.fits)
		EffectDefinition.UNRELATE:
			return [] if composition.parts.size() < 2 else composition.parts.map(func(part): return _whole(part))
		EffectDefinition.SPLIT:
			var broken: Array = [_fragments(reaction.weakest, use, catalogue)]
			for part in composition.parts:
				if part != reaction.weakest:
					broken.append(_whole(part))
			return broken
		EffectDefinition.BECOME:
			return [{"parts": composition.parts.map(func(part):
				var record: Dictionary = part.record()
				if reaction.fits.has(part):
					var made := turned(part, use.effect, catalogue)
					record["form"] = String(made.form.id)
					record["material"] = String(made.material.id.value)
					if not made.form.is_hollow():
						record.erase("closed")
				return record), "count": 1, "heap": null}]
	return []


## What stays when some parts go, one result for each group still joined together, one
## that can hold things first. Nothing when no part stays.
static func _left_without(parts: Array, gone: Array) -> Array:
	var left: Array = parts.filter(func(part): return not gone.has(part))
	var groups: Array = []
	for part in left:
		var group: Array = [part]
		for other_group in groups.duplicate():
			if other_group.any(func(other): return _go_together(part, other)):
				groups.erase(other_group)
				group = other_group + group
		groups.append(group)
	var results: Array = groups.map(func(group):
		return _whole(group[0]) if group.size() == 1 else {"parts": group.map(func(part): return _record_among(part, group)), "count": 1, "heap": null})
	var holds := func(group): return group.any(func(part): return part.is_exposed() and part.form.is_hollow())
	var first := 0
	for index in groups.size():
		if holds.call(groups[index]):
			first = index
			break
	return results if results.is_empty() else [results[first]] + results.slice(0, first) + results.slice(first + 1)


static func _go_together(part, other) -> bool:
	for pair in [[part, other], [other, part]]:
		if pair[0].joined_to == pair[1].role or pair[0].within == pair[1].role or pair[0].joins.has(pair[1].role):
			return true
	return false


## The part written out without its ties to parts that are gone.
static func _record_among(part, group: Array) -> Dictionary:
	var roles: Array = group.map(func(other): return other.role)
	var record: Dictionary = part.record()
	for key in ["joined_to", "within"]:
		if record.has(key) and not roles.has(StringName(record[key])):
			record.erase(key)
	if record.has("joins"):
		record["joins"] = record["joins"].filter(func(name): return roles.has(StringName(name)))
		if record["joins"].is_empty():
			record.erase("joins")
	return record


static func _whole(part) -> Dictionary:
	return {"parts": [part.record(true)], "count": 1, "heap": null}


static func _fragments(part, use: Dictionary, catalogue) -> Dictionary:
	var form = turned(part, use.effect, catalogue).form
	var smallest: bool = part.size == TraitSchema.SIZES[0]
	var size: StringName = part.size if smallest else TraitSchema.SIZES[TraitSchema.SIZES.find(part.size) - 1]
	var count := clampi(roundi(use.values[&"pieces"]), EffectDefinition.FEWEST_PIECES, EffectDefinition.MOST_PIECES)
	# What is too small to be separate things is one thing with a count.
	var heap := _alone(use.effect.name_of(&"bits_form"), part.material, TraitSchema.SIZES[0])
	if form.traits[&"axis"] == LOOSE or (smallest and form.id == part.form.id):
		return {"parts": heap, "count": count, "heap": heap}
	return {"parts": _alone(form.id, part.material, size), "count": count, "heap": heap}


static func _alone(form_name: StringName, material, size: StringName) -> Array:
	return [{"role": "body", "form": String(form_name), "material": String(material.id.value), "size": String(size)}]


## What two things made alike share, whatever their parts are called.
static func signature(records: Array) -> String:
	return " + ".join(records.map(func(record):
		return "%s/%s/%s%s%s%s" % [record["form"], record["material"], record["size"], "/closed" if record.get("closed", false) else "",
			"/within" if record.has("within") else "", "/joins" if not record.get("joins", []).is_empty() else ""]))


## The name of a result nobody wrote as an object.
static func name_of(records: Array, source_name: String) -> String:
	if records.size() > 1:
		return "%s_of_%s" % [source_name, records[0]["material"]]
	return "%s_of_%s_%s%s" % [records[0]["form"], records[0]["material"], String(records[0]["size"]).to_lower(), "_closed" if records[0].get("closed", false) else ""]
