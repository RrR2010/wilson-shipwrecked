class_name BoredomDefinition
extends "res://src/domain/content/content_definition.gd"

## How boredom behaves in this content (GUARDS_AND_CALIBRATION.md §11.21): what raises
## it, what it changes in his choices and what discovering relieves. Content without it
## keeps boredom as a plain need that only acts relieve.

## name -> [least, most]
const NUMBERS := {
	&"stay_metres": [1.0, 100.0], &"stay_seconds": [1.0, 3600.0], &"stay_gain": [0.0, 4.0],
	&"continuity_loss": [0.0, 1.0], &"far_discount": [0.0, 1.0], &"untried": [0.0, 1.0],
	&"unvisited": [0.0, 1.0], &"new_place": [0.0, 1.0], &"new_thing": [0.0, 1.0], &"new_result": [0.0, 1.0], &"first_try": [0.0, 1.0],
}

## Within this distance of one spot he is staying; after this long there, boredom
## rises (1 + stay_gain) times as fast.
var stay_metres: float:
	get: return float(_record["stay_metres"])
var stay_seconds: float:
	get: return float(_record["stay_seconds"])
var stay_gain: float:
	get: return float(_record["stay_gain"])
## At full boredom: the share of the line of thought and of the walking effort lost.
var continuity_loss: float:
	get: return float(_record["continuity_loss"])
var far_discount: float:
	get: return float(_record["far_discount"])
## The relief, at full boredom, he hopes from an act he never tried.
var untried: float:
	get: return float(_record["untried"])
## What a place never looked at is worth to a fully bored mind.
var unvisited: float:
	get: return float(_record["unvisited"])
## Relief of a place or a kind of thing met for the first time (a place again after
## being elsewhere gives less each time), of a new result and of a first try.
var new_place: float:
	get: return float(_record["new_place"])
var new_thing: float:
	get: return float(_record["new_thing"])
var new_result: float:
	get: return float(_record["new_result"])
var first_try: float:
	get: return float(_record["first_try"])

## The record of the content itself, so that a value tuned in the running game counts.
var _record: Dictionary


static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.size() != NUMBERS.size():
		return "boredom requires exactly: %s" % ", ".join(NUMBERS.keys())
	for name in NUMBERS:
		var value = record.get(String(name))
		if not (value is int or value is float) or float(value) < NUMBERS[name][0] or float(value) > NUMBERS[name][1]:
			return "boredom %s must be within %s" % [name, NUMBERS[name]]
	return ""


func _init(record: Dictionary) -> void:
	_record = record


func stable_key() -> String:
	return "boredom"
