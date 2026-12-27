class_name DayDefinition
extends "res://src/domain/content/content_definition.gd"

## The day of this content: how long it is, its phases in order, and how fast a body
## tires of it. Content without it has no clock: its daylight stays as it began.

const KEYS: Array[String] = ["seconds", "body_rate", "phases"]
const PHASE_KEYS: Array[String] = ["id", "from", "dark"]

var seconds: float:
	get: return float(_record["seconds"])
## Every bodily need rises this many times as fast as its own rate.
var body_rate: float:
	get: return float(_record["body_rate"])
## The record of the content itself, so that a value tuned in the running game counts.
var _record: Dictionary


static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.size() != KEYS.size() or not record.has_all(KEYS):
		return "day requires seconds, body_rate and phases"
	if not _within(record["seconds"], 1.0, 86400.0) or not _within(record["body_rate"], 0.1, 10.0):
		return "day seconds must be within [1,86400] and body_rate within [0.1,10]"
	if not (record["phases"] is Array) or record["phases"].is_empty():
		return "day requires at least one phase"
	var last := -1.0
	for phase in record["phases"]:
		if not (phase is Dictionary) or phase.size() != PHASE_KEYS.size() or not phase.has_all(PHASE_KEYS) \
				or not (phase["id"] is String) or phase["id"] == "" \
				or not _within(phase["from"], 0.0, 0.9999) or not _within(phase["dark"], 0.0, 1.0):
			return "a day phase requires id, from (share of the day, below 1) and dark (0 to 1)"
		if (last < 0.0 and float(phase["from"]) != 0.0) or float(phase["from"]) <= last:
			return "day phases start at 0 and follow each other"
		last = float(phase["from"])
	return ""


static func _within(value: Variant, least: float, most: float) -> bool:
	return (value is int or value is float) and float(value) >= least and float(value) <= most


func _init(record: Dictionary) -> void:
	_record = record


func stable_key() -> String:
	return "day"


## 0 at the start of a day, just below 1 at its end.
func share_at(elapsed: float) -> float:
	return fposmod(elapsed, seconds) / seconds


## 1 on the first day.
func number_at(elapsed: float) -> int:
	return int(floorf(elapsed / seconds)) + 1


func phase_at(elapsed: float) -> StringName:
	var share := share_at(elapsed)
	var result: StringName = &""
	for phase in _record["phases"]:
		if share >= float(phase["from"]):
			result = StringName(phase["id"])
	return result


func has_phase(id: StringName) -> bool:
	return _record["phases"].any(func(phase): return phase["id"] == String(id))


## 0 in full light, 1 in the dark; a phase the day does not name is light.
func darkness(id: StringName) -> float:
	for phase in _record["phases"]:
		if phase["id"] == String(id):
			return float(phase["dark"])
	return 0.0
