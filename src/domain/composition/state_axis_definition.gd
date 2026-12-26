class_name StateAxisDefinition
extends "res://src/domain/content/content_definition.gd"

## One way a thing can be now: a number the World keeps, and the bands others read
## (DOMAIN_CATALOGS.md §18). It exists for the things it applies to and for no other.
## Everything but the World and the effects that move the number sees the band only.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const TraitCondition = preload("res://src/domain/composition/trait_condition.gd")

const KEYS: Array[String] = ["id", "min", "max", "initial", "applies_when", "bands", "perceived_by", "on_split", "changes_over_time", "capacity"]
const OPTIONAL: Array[String] = ["capacity"]
## The routes by which a state can be perceived, the easiest first.
const ROUTES: Array[StringName] = [&"look", &"handle", &"open"]
## What becomes of the state when the thing becomes something else, or several.
const COPY: StringName = &"copy"
const RESET: StringName = &"reset"
## Pieces are as full as the whole was for what they can hold together: what one is
## too small for is lost. Only for a state with a capacity.
const SHARE: StringName = &"share"
const ON_SPLIT: Array[StringName] = [COPY, RESET, SHARE]
## A number must fall this far below a band to leave it, so that it does not flicker.
const BAND_SLACK := 0.03
## The number is kept to this step, so that a saved one reads back the same.
const NUMBER_STEP := 0.000000000001

var id: StringName
var property_id
## Which band the thing is in, kept because of BAND_SLACK.
var band_property_id
var min_value: float
var max_value: float
var initial: float
var perceived_by: Array[StringName] = []
var on_split: StringName
var changes_over_time: bool
## The material trait that says how much a thing holds, or &"" when size alone does.
var capacity_trait: StringName
var number_definition
var band_definition
var _applies_when: TraitCondition
## band id -> [{stimulus, strength}] set off in the thing itself on entering it.
var _emits: Dictionary = {}
## band id -> [{stimulus, strength, qualities}] the thing gives off while in it.
var _gives_off: Dictionary = {}
## Lowest first: [{id, from}]
var _bands: Array = []
var _band_ids: Array[StringName] = []


## Why the record is no state, or "".
static func problem(record: Dictionary) -> String:
	for key in KEYS:
		if not record.has(key) and not OPTIONAL.has(key):
			return "%s is missing" % key
	for key in ["min", "max", "initial"]:
		if not TraitSchema.is_number(record[key]):
			return "%s must be a number" % key
	if float(record["min"]) >= float(record["max"]) or float(record["initial"]) < float(record["min"]) or float(record["initial"]) > float(record["max"]):
		return "initial must be within min and max"
	var found := TraitCondition.problem(record["applies_when"])
	if found != "":
		return "applies_when: %s" % found
	if not (record["bands"] is Array) or record["bands"].is_empty() or not record["bands"].all(func(band): return band is Dictionary):
		return "bands must be a list"
	for band in record["bands"]:
		found = TraitSchema.emissions_problem(band.get("emits", []))
		if found != "":
			return "bands: %s" % found
		found = _given_problem(band.get("gives_off", []))
		if found != "":
			return "bands: %s" % found
	found = PropertyDefinition.band_problem(PropertyDefinition.ValueFamily.NUMBER, record["min"], record["max"], _plain_bands(record["bands"]))
	if found != "":
		return "bands: %s" % found
	for index in range(1, record["bands"].size()):
		if float(record["bands"][index]["from"]) - float(record["bands"][index - 1]["from"]) <= BAND_SLACK:
			return "bands must be wider than the slack of %s" % BAND_SLACK
	if not (record["perceived_by"] is Array) or record["perceived_by"].is_empty() \
			or not record["perceived_by"].all(func(route): return route is String and ROUTES.has(StringName(route))):
		return "perceived_by must name at least one of %s" % [ROUTES]
	if not (record["on_split"] is String) or not ON_SPLIT.has(StringName(record["on_split"])):
		return "on_split must be one of %s" % [ON_SPLIT]
	if StringName(record["on_split"]) == SHARE and (not record.has("capacity") or float(record["initial"]) != float(record["min"])):
		return "on_split %s needs a capacity and an initial value of min" % SHARE
	if not (record["changes_over_time"] is bool):
		return "changes_over_time must be true or false"
	if record.has("capacity") and not (record["capacity"] is String and TraitSchema.MATERIAL.get(StringName(record["capacity"])) is String):
		return "capacity must name a material number"
	return ""


static func _given_problem(records: Variant) -> String:
	if not (records is Array):
		return "gives_off must be a list"
	for record in records:
		if not (record is Dictionary) or not (record.get("qualities") is Array) or record["qualities"].is_empty() \
				or not record["qualities"].all(func(name): return TraitSchema.is_name(name)):
			return "gives_off needs a stimulus, a strength and qualities"
		var plain: Dictionary = record.duplicate()
		plain.erase("qualities")
		var found := TraitSchema.emissions_problem([plain])
		if found != "":
			return "gives_off: %s" % found
	return ""


static func _plain_bands(records: Array) -> Array:
	return records.map(func(band):
		var plain: Dictionary = band.duplicate()
		plain.erase("emits")
		plain.erase("gives_off")
		return plain)


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	property_id = DomainId.property(id)
	band_property_id = DomainId.property(StringName("%s:band" % id))
	min_value = float(record["min"])
	max_value = float(record["max"])
	initial = float(record["initial"])
	_applies_when = TraitCondition.new(record["applies_when"])
	for route in ROUTES:
		if record["perceived_by"].has(String(route)):
			perceived_by.append(route)
	on_split = StringName(record["on_split"])
	changes_over_time = record["changes_over_time"]
	capacity_trait = StringName(record.get("capacity", ""))
	for band in record["bands"]:
		_band_ids.append(StringName(band["id"]))
		_bands.append({"id": StringName(band["id"]), "from": float(band["from"])})
		_emits[StringName(band["id"])] = TraitSchema.emissions(band.get("emits", []))
		_gives_off[StringName(band["id"])] = band.get("gives_off", []).map(func(given): return {
			"stimulus": StringName(given["stimulus"]), "strength": float(given["strength"]),
			"qualities": given["qualities"].map(func(name): return StringName(name))})
	number_definition = PropertyDefinition.new(property_id, PropertyDefinition.ValueFamily.NUMBER, min_value, max_value, _plain_bands(record["bands"]))
	band_definition = PropertyDefinition.new(band_property_id, PropertyDefinition.ValueFamily.SYMBOL)


func applies_to(facts: Dictionary) -> bool:
	return _applies_when.holds(facts)


func applies_when() -> TraitCondition:
	return _applies_when


func band_ids() -> Array:
	return _band_ids


func emissions_of(band: StringName) -> Array:
	return _emits.get(band, [])


func given_off(band: StringName) -> Array:
	return _gives_off.get(band, [])


func gives_something_off() -> bool:
	return _gives_off.values().any(func(given): return not given.is_empty())


## The band of a thing nothing has happened to.
func resting_band() -> StringName:
	return number_definition.band_of(initial)


func number_in(entity) -> float:
	var held = entity.get_property_override(property_id)
	return initial if held == null else float(held)


func band_in(entity) -> StringName:
	var held = entity.get_property_override(band_property_id)
	return resting_band() if held == null else StringName(held)


## The band after the number moves, for a thing that was in `before`.
func band_after(before: StringName, value: float) -> StringName:
	var index := band_ids().find(before)
	while index > 0 and value <= float(_bands[index].from) - BAND_SLACK:
		index -= 1
	while index + 1 < _bands.size() and value >= float(_bands[index + 1].from):
		index += 1
	return _bands[index].id


func kept(value: float) -> float:
	return snappedf(clampf(value, min_value, max_value), NUMBER_STEP)


## What a thing in this band looks like: the middle of it, never the number itself.
func seen_value(band: StringName) -> float:
	var index := band_ids().find(band)
	return number_definition.seen_value(float(_bands[index].from))


func stable_key() -> String:
	return String(id)
