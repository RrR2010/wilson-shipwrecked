class_name BodyEffect
extends RefCounted

## What an interaction rule may do to whoever did the act: a closed list of facts of
## the body (DOMAIN_OPERATIONS.md §15). No rule names an emotion; what he makes of it is
## worked out from these (FeltEquation).

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

const HURT: StringName = &"hurt"
const SICKEN: StringName = &"sicken"
## From -1, foul, to 1, delicious.
const TASTE: StringName = &"taste"
const WET: StringName = &"wet"
const THROW_DOWN: StringName = &"throw_down"
const STARTLE: StringName = &"startle"
const SOOTHE: StringName = &"soothe"
## A bodily need goes up or down by the amount.
const NEED: StringName = &"need"
## name -> [least, most]
const BOUNDS := {
	HURT: [0.0, 0.2], SICKEN: [0.0, 1.0], TASTE: [-1.0, 1.0], WET: [0.0, 1.0],
	THROW_DOWN: [0.0, 1.0], STARTLE: [0.0, 1.0], SOOTHE: [0.0, 1.0], NEED: [-0.2, 0.2],
}
## The most health one act may take, whatever rules it meets (GUARDS_AND_CALIBRATION.md §11.20).
const MOST_HURT := 0.2
## What the worst sickness takes of his health.
const SICKNESS_HARM := 0.05


## The health one effect takes.
static func harm(one: Dictionary) -> float:
	return one.amount if one.effect == HURT else (one.amount * SICKNESS_HARM if one.effect == SICKEN else 0.0)


## Why this is no list of body effects, or "".
static func problem(records: Variant) -> String:
	if not (records is Array) or records.is_empty():
		return "wilson must list what it does to him"
	for record in records:
		if not (record is Dictionary) or not (record.get("effect") is String) or not BOUNDS.has(StringName(record["effect"])):
			return "wilson takes only the effects %s" % [BOUNDS.keys()]
		var name := StringName(record["effect"])
		if record.size() != (3 if name == NEED else 2) or (name == NEED and not TraitSchema.is_name(record.get("need"))):
			return "%s takes an amount%s" % [name, " and a need" if name == NEED else ""]
		var amount = record.get("amount")
		if not TraitSchema.is_number(amount) or float(amount) == 0.0 or float(amount) < BOUNDS[name][0] or float(amount) > BOUNDS[name][1]:
			return "%s takes an amount within %s other than 0" % [name, BOUNDS[name]]
	return ""


## [{effect, amount, need}]
static func parsed(records: Array) -> Array:
	return records.map(func(record): return {
		"effect": StringName(record["effect"]), "amount": float(record["amount"]), "need": StringName(record.get("need", "")),
	})


## What several rules did to him in one act, as one of each: hurts and the like add up
## within their bounds, and of tastes the strongest is tasted.
static func gathered(felt: Array) -> Array:
	var by_name := {}
	var order: Array = []
	for one in felt:
		var key := "%s|%s" % [one.effect, one.need]
		if not by_name.has(key):
			by_name[key] = one.duplicate()
			order.append(key)
			continue
		var held: Dictionary = by_name[key]
		if one.effect == TASTE:
			if absf(one.amount) > absf(held.amount):
				by_name[key] = one.duplicate()
		else:
			held.amount = clampf(held.amount + one.amount, BOUNDS[one.effect][0], BOUNDS[one.effect][1])
	return order.map(func(key): return by_name[key])
