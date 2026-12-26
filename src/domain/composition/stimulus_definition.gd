class_name StimulusDefinition
extends "res://src/domain/content/content_definition.gd"

## What one thing, or the weather, does to another without knowing what it is
## (DOMAIN_CATALOGS.md §18): the receiver's rules say what comes of it.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const RenewalCondition = preload("res://src/domain/world/renewal_condition.gd")

const KEYS: Array[String] = ["id", "channel", "unit", "conditions", "protection", "into_closed", "reach"]
## Between things that touch; to whoever is in reach; to all that lies open.
const CONTACT: StringName = &"contact"
const AREA: StringName = &"area"
const EXPOSURE: StringName = &"exposure"
const CHANNELS: Array[StringName] = [CONTACT, AREA, EXPOSURE]
## A blow, or something that lasts and is added up over time.
const ONCE: StringName = &"once"
const PER_SECOND: StringName = &"per_second"
const UNITS: Array[StringName] = [ONCE, PER_SECOND]

var id: StringName
var channel: StringName
var unit: StringName
## Of an exposure: how strong the weather makes it. All multiply; none is full strength.
var conditions: Array = []
## Of an exposure: the kind of protection that keeps it off (DOMAIN_ENVIRONMENTAL_PROTECTION.md).
var protection: StringName
## Of an exposure: the share of it, 0 to 1, that reaches what is in a closed thing. Of
## an area: the share that gets out of one.
var into_closed := 0.0
## Of an area: the metres at which nothing is left of it.
var reach := 0.0


## Why the record is no stimulus, or "".
static func problem(record: Dictionary) -> String:
	if not (record.get("channel") is String) or not CHANNELS.has(StringName(record["channel"])):
		return "channel must be one of %s, not %s" % [CHANNELS, record.get("channel")]
	if not (record.get("unit") is String) or not UNITS.has(StringName(record["unit"])):
		return "unit must be one of %s, not %s" % [UNITS, record.get("unit")]
	var exposure: bool = StringName(record["channel"]) == EXPOSURE
	if exposure != record.has("conditions") or (record.has("protection") and not exposure):
		return "an exposure, and only one, has conditions and may have protection"
	var area: bool = StringName(record["channel"]) == AREA
	if area != record.has("reach") or (area and (not TraitSchema.is_number(record["reach"]) or float(record["reach"]) <= 0.0)):
		return "an area, and only one, has a reach above 0"
	if (exposure or area) != record.has("into_closed"):
		return "into_closed is missing" if exposure or area else "into_closed is only for an exposure or an area"
	if record.has("into_closed") and (not TraitSchema.is_number(record["into_closed"]) or float(record["into_closed"]) < 0.0 or float(record["into_closed"]) > 1.0):
		return "into_closed must be a number from 0 to 1"
	if area and StringName(record["unit"]) != PER_SECOND:
		return "an area is %s" % PER_SECOND
	if exposure and StringName(record["unit"]) != PER_SECOND:
		return "an exposure is %s" % PER_SECOND
	if record.has("protection") and not TraitSchema.is_name(record["protection"]):
		return "protection must be a name"
	if exposure:
		if not (record["conditions"] is Array):
			return "conditions must be a list"
		for condition in record["conditions"]:
			if not (condition is Dictionary) or condition.size() != 3 or not condition.has_all(["condition", "without", "with"]) \
					or not TraitSchema.is_name(condition["condition"]) \
					or not [condition["without"], condition["with"]].all(func(factor): return TraitSchema.is_number(factor) and float(factor) >= 0.0):
				return "a condition has condition, without and with"
	return ""


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	channel = StringName(record["channel"])
	unit = StringName(record["unit"])
	protection = StringName(record.get("protection", ""))
	reach = float(record.get("reach", 0.0))
	into_closed = float(record.get("into_closed", 0.0))
	for condition in record.get("conditions", []):
		conditions.append(RenewalCondition.new(StringName(condition["condition"]), float(condition["without"]), float(condition["with"])))


## `weather` is condition id -> magnitude; one it does not name is absent.
func strength_in(weather: Dictionary) -> float:
	var strength := 1.0
	for condition in conditions:
		strength *= condition.factor(float(weather.get(condition.condition_id, weather.get(String(condition.condition_id), 0.0))))
	return strength


func stable_key() -> String:
	return String(id)
