class_name InteractionRuleDefinition
extends "res://src/domain/content/content_definition.gd"

## What a stimulus does to a receiver with these characteristics (DOMAIN_CATALOGS.md
## §18). It names no object. Every rule that fits applies, except that of those with
## one `group` only the most specific does. `effects` is what comes of the receiver and
## `wilson` what whoever did the act feels; a rule has either or both.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const TraitCondition = preload("res://src/domain/composition/trait_condition.gd")
const RareChance = preload("res://src/domain/composition/rare_chance.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")

const KEYS: Array[String] = ["id", "stimulus", "receiver", "compare", "effects", "group", "wilson", "chance", "rare"]
const STATE_SECTION := "state"
## Asked of the receiver as it is now: whether it has any of what it is counted in, as
## the water in a vessel.
const STOCK := "stock"
const RECEIVER := "receiver."

var id: StringName
var stimulus: StringName
var group: StringName
## axis id -> {band id: true}: the receiver must be in one of them now.
var state: Dictionary = {}
## Null when it does not ask; else whether the thing must have some stock or none.
var stock: Variant = null
## The material number a blow is measured against, or &"" when any blow will do.
var against: StringName
## [{effect: StringName, values: {parameter: number}, scaled_by: StringName}]
var effects: Array = []
## [{effect, amount, need}] (BodyEffect), felt by whoever did the act.
var wilson: Array = []
## Whether it happens at all, drawn once for its group.
var chance := 1.0
## Null for an ordinary rule (RareChance).
var rare: RareChance = null
var specificity: int
var _condition: TraitCondition = null


## A rule for several stimuli is one rule for each: "stimulus" may be a list.
static func expanded(record: Dictionary) -> Array:
	if not (record.get("stimulus") is Array) or record["stimulus"].is_empty() or not TraitSchema.is_name(record.get("id")):
		return [record]
	return record["stimulus"].map(func(name):
		var one: Dictionary = record.duplicate()
		one["stimulus"] = name
		one["id"] = "%s@%s" % [record["id"], name]
		return one)


## Why the record is no rule, or "".
static func problem(record: Dictionary) -> String:
	if not TraitSchema.is_name(record.get("stimulus")):
		return "stimulus is missing"
	if not (record.get("receiver") is Dictionary) or record["receiver"].is_empty():
		return "receiver needs at least one check"
	var fixed: Dictionary = record["receiver"].duplicate()
	fixed.erase(STATE_SECTION)
	if fixed.has(STOCK) and not (fixed[STOCK] is bool):
		return "receiver: stock is true or false"
	fixed.erase(STOCK)
	if not fixed.is_empty():
		var found := TraitCondition.problem(fixed)
		if found != "":
			return "receiver: %s" % found
	var states = record["receiver"].get(STATE_SECTION, {})
	if not (states is Dictionary) or not states.values().all(func(bands): return bands is Array and not bands.is_empty()):
		return "receiver: state must list bands by state"
	if record.has("compare"):
		var compare = record["compare"]
		if not (compare is Dictionary) or compare.size() != 2 or compare.get("strength") != "stimulus.strength" or _number_of(compare.get("against")) == &"":
			return "compare measures stimulus.strength against a number of the receiver's material"
	if record.has("group") and not TraitSchema.is_name(record["group"]):
		return "group must be a name"
	if record.has("wilson"):
		var felt := BodyEffect.problem(record["wilson"])
		if felt != "":
			return felt
	if record.has("chance") and (not TraitSchema.is_number(record["chance"]) or float(record["chance"]) <= 0.0 or float(record["chance"]) > 1.0):
		return "chance must be above 0 and up to 1"
	if record.has("rare"):
		var unlikely := RareChance.problem(record["rare"])
		if unlikely != "" or record.has("chance"):
			return unlikely if unlikely != "" else "a rule has a chance or is rare, not both"
	if not (record.get("effects", []) is Array) or (record.get("effects", []).is_empty() and not record.has("wilson")):
		return "effects is missing"
	for use in record.get("effects", []):
		if not (use is Dictionary) or not TraitSchema.is_name(use.get("effect")):
			return "an effect needs its name"
		if use.has("scaled_by") and _number_of(use["scaled_by"]) == &"":
			return "scaled_by must be a number of the receiver's material, not %s" % use["scaled_by"]
	return ""


## The material number in "receiver.<trait>", or &"".
static func _number_of(path: Variant) -> StringName:
	if not (path is String) or not path.begins_with(RECEIVER):
		return &""
	var name := StringName(path.trim_prefix(RECEIVER))
	return name if TraitSchema.MATERIAL.get(name) is String else &""


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	stimulus = StringName(record["stimulus"])
	group = StringName(record.get("group", ""))
	var fixed: Dictionary = record["receiver"].duplicate()
	for axis_id in fixed.get(STATE_SECTION, {}):
		var bands := {}
		for band in fixed[STATE_SECTION][axis_id]:
			bands[StringName(band)] = true
		state[StringName(axis_id)] = bands
	fixed.erase(STATE_SECTION)
	stock = fixed.get(STOCK)
	fixed.erase(STOCK)
	if not fixed.is_empty():
		_condition = TraitCondition.new(fixed)
	specificity = state.size() + (0 if stock == null else 1) + (0 if _condition == null else _condition.check_count())
	if record.has("compare"):
		against = _number_of(record["compare"]["against"])
	wilson = BodyEffect.parsed(record.get("wilson", []))
	chance = float(record.get("chance", 1.0))
	if record.has("rare"):
		rare = RareChance.new(record["rare"])
	for use in record.get("effects", []):
		var values := {}
		for name in use:
			if not ["effect", "scaled_by"].has(String(name)):
				values[StringName(name)] = use[name]
		effects.append({"effect": StringName(use["effect"]), "values": values, "scaled_by": _number_of(use.get("scaled_by", ""))})


## Whether what never changes about a part fits; its state is asked when it happens.
func fits(facts: Dictionary) -> bool:
	return _condition == null or _condition.holds(facts)


## The checks that never change, or null when it asks only for a state.
func condition():
	return _condition


## Whether both could apply to one thing at one time, going by their states and stock.
func may_meet(other) -> bool:
	for axis_id in state:
		if other.state.has(axis_id) and not state[axis_id].keys().any(func(band): return other.state[axis_id].has(band)):
			return false
	return stock == null or other.stock == null or stock == other.stock


## What its draw is told apart by: rules of one group share theirs.
func draw_key() -> StringName:
	return id if group == &"" else group


func stable_key() -> String:
	return String(id)
