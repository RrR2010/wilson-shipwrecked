class_name RareChance
extends RefCounted

## A rare result: a small base chance, and a cause to be seen in the situation that
## raises it (DOMAIN_OPERATIONS.md §15). The causes are a closed list, or a state the
## thing is in. RareLuck reads them and keeps the limits.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

const KEYS: Array[String] = ["base", "raised", "when", "costs"]
const STATE := "state"
## The tool is heavy and hard beyond what the thing bears.
const HEAVY_BLOW: StringName = &"heavy_blow"
## The tool gives before the thing does.
const WEAKER_TOOL: StringName = &"weaker_tool"
## A good many things hang from it.
const LADEN: StringName = &"laden"
## Something that does not budge stands behind it.
const SOMETHING_BEHIND: StringName = &"something_behind"
const CAUSES: Array[StringName] = [HEAVY_BLOW, WEAKER_TOOL, LADEN, SOMETHING_BEHIND]
## Never so often that it is no longer rare (GUARDS_AND_CALIBRATION.md §11.20).
const MOST := 0.25

var base: float
var raised: float
## One of CAUSES, or &"" for a state.
var cause: StringName
## axis id -> [band ids]
var state: Dictionary = {}
## Food, drink, a tool or a part is lost by it.
var costs: bool


## Why the record is no rare chance, or "".
static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.keys().any(func(key): return not KEYS.has(String(key))):
		return "rare takes %s" % [KEYS]
	for key in ["base", "raised"]:
		if not TraitSchema.is_number(record.get(key)) or float(record[key]) <= 0.0 or float(record[key]) > MOST:
			return "rare: %s must be above 0 and up to %s" % [key, MOST]
	if float(record["raised"]) < float(record["base"]):
		return "rare: its cause raises the chance"
	if not (record.get("costs", false) is bool):
		return "rare: costs is true or false"
	var when = record.get("when")
	if when is String:
		return "" if CAUSES.has(StringName(when)) else "rare: when must be one of %s or a state" % [CAUSES]
	if not (when is Dictionary) or when.size() != 1 or not (when.get(STATE) is Dictionary) or when[STATE].is_empty() \
			or not when[STATE].values().all(func(bands): return bands is Array and not bands.is_empty()):
		return "rare: when must be one of %s or a state" % [CAUSES]
	return ""


func _init(record: Dictionary) -> void:
	base = float(record["base"])
	raised = float(record["raised"])
	costs = record.get("costs", false)
	if record["when"] is String:
		cause = StringName(record["when"])
		return
	for axis_id in record["when"][STATE]:
		state[StringName(axis_id)] = record["when"][STATE][axis_id].map(func(band): return StringName(band))
