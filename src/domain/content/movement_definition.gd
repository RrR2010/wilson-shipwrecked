class_name MovementDefinition
extends "res://src/domain/content/content_definition.gd"

## How fast Wilson goes: at a walk, or running when something hurries him.

var walk: float:
	get: return float(_record["walk"])
var run: float:
	get: return float(_record["run"])
## The record of the content itself, so that a value tuned in the running game counts.
var _record: Dictionary


static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.size() != 6 or not record.has_all(["walk", "run", "hurried_fear", "hurried_need", "hurried_acts", "rises"]):
		return "movement requires walk, run, hurried_fear, hurried_need, hurried_acts and rises"
	for name in ["walk", "run", "hurried_fear", "hurried_need"]:
		if not (record[name] is int or record[name] is float) or float(record[name]) <= 0.0:
			return "movement %s must be a positive number" % name
	if not (record["hurried_acts"] is Array) or not record["hurried_acts"].all(func(act): return act is String):
		return "movement hurried_acts must list act names"
	if not (record["rises"] is Dictionary) or not record["rises"].values().all(func(rise):
			return rise is Dictionary and rise.size() == 2 and rise.get("moment") is String and rise.get("seconds") is float and rise["seconds"] > 0.0):
		return "movement rises maps an act to {moment, seconds}"
	return ""


func _init(record: Dictionary) -> void:
	_record = record


func stable_key() -> String:
	return "movement"


## Whether he is in a hurry: a fright, a bodily need pressing hard, or an act that is one.
## `affect` maps emotion name to intensity; `need` is the strongest bodily need.
func hurried(affect: Dictionary, need: float, act: StringName) -> bool:
	return float(affect.get("fear", 0.0)) >= float(_record["hurried_fear"]) \
			or need >= float(_record["hurried_need"]) or _record["hurried_acts"].has(String(act))


## {moment, seconds} of getting up after `act`, or empty when it leaves him standing.
func rise_after(act: StringName) -> Dictionary:
	return _record["rises"].get(String(act), {})
