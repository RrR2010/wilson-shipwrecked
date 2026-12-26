class_name KnockDefinition
extends "res://src/domain/content/content_definition.gd"

## What it is to be hit by a thing in this content: who is under something that comes
## down is hit by this chance, and the harm follows the thing's weight and hardness.
## Content without it has nothing that comes down hit anybody.

## name -> [least, most]
const NUMBERS := {
	&"chance": [0.0, 1.0], &"harm": [0.0, 1.0], &"most": [0.0, 0.5], &"light": [0.0, 1.0],
}

## The event it leaves, with the one hit as target and the thing as source.
var event: StringName
var chance: float
## Vitality lost per unit of force, and the most one blow takes.
var harm: float
var most: float
## A blow softer than this is not felt.
var light: float


static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.size() != NUMBERS.size() + 1 or not (record.get("event") is String) or record["event"] == "":
		return "knocks requires exactly: event, %s" % ", ".join(NUMBERS.keys())
	for name in NUMBERS:
		var value = record.get(String(name))
		if not (value is int or value is float) or float(value) < NUMBERS[name][0] or float(value) > NUMBERS[name][1]:
			return "knocks %s must be within %s" % [name, NUMBERS[name]]
	return ""


func _init(record: Dictionary) -> void:
	event = StringName(record["event"])
	for name in NUMBERS:
		set(name, float(record[String(name)]))


func stable_key() -> String:
	return "knocks"
