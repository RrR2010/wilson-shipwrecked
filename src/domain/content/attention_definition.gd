class_name AttentionDefinition
extends "res://src/domain/content/content_definition.gd"

## How Wilson paces himself in this content (GUARDS_AND_CALIBRATION.md §11.19). Content
## without it has him go from one thing straight to the next, each choice for itself.

## name -> [least, most]
const NUMBERS := {
	&"look_seconds": [0.0, 4.0], &"reaction_seconds": [0.0, 6.0], &"arrival_seconds": [0.0, 6.0],
	&"line_of_thought": [0.0, 0.35], &"nearby_metres": [1.0, 100.0],
	&"leisure_worth": [0.0, 0.35], &"leisure_seconds": [1.0, 3600.0],
}

## What he gives a finished thing that did not move him, and the most a feeling adds.
var look_seconds: float
var reaction_seconds: float
var arrival_seconds: float
## The most that going on with the same subject is worth.
var line_of_thought: float
## The distance that halves what mere interest in a thing is worth.
var nearby_metres: float
## The most that just looking at the world is worth, and how long until it is again.
var leisure_worth: float
var leisure_seconds: float


static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.size() != NUMBERS.size():
		return "attention requires exactly: %s" % ", ".join(NUMBERS.keys())
	for name in NUMBERS:
		var value = record.get(String(name))
		if not (value is int or value is float) or float(value) < NUMBERS[name][0] or float(value) > NUMBERS[name][1]:
			return "attention %s must be within %s" % [name, NUMBERS[name]]
	return ""


func _init(record: Dictionary) -> void:
	for name in NUMBERS:
		set(name, float(record[String(name)]))


func stable_key() -> String:
	return "attention"
