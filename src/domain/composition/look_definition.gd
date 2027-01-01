class_name LookDefinition
extends "res://src/domain/content/content_definition.gd"

## Something a thing strikes the eye as, whatever it is: round, shiny
## (DOMAIN_CATALOGS.md §18). Memory compares things by it; it gives no capability.
## One with `hints` is a sign of what may be inside, which he may be wrong about: only
## what he supposes reads it, and memory does not compare by it.

const TraitCondition = preload("res://src/domain/composition/trait_condition.gd")

const KEYS: Array[String] = ["id", "when", "hints"]

var id: StringName
## Any one of these conditions gives it.
var when: Array = []
## Capabilities he would expect of what is inside.
var hints: Array[StringName] = []


## Why the record is no look, or "".
static func problem(record: Dictionary) -> String:
	var ways: Array = _ways(record)
	if ways.is_empty():
		return "when is missing"
	for way in ways:
		var found := TraitCondition.problem(way)
		if found != "":
			return "when: %s" % found
	var hinted = record.get("hints", [])
	if not hinted is Array or not hinted.all(func(name): return name is String and name != ""):
		return "hints must be a list of capabilities"
	return ""


static func _ways(record: Dictionary) -> Array:
	var ways = record.get("when")
	return [] if ways == null else (ways if ways is Array else [ways])


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	for way in _ways(record):
		when.append(TraitCondition.new(way))
	for name in record.get("hints", []):
		hints.append(StringName(name))


func shown_by(facts: Dictionary) -> bool:
	return when.any(func(way): return way.holds(facts))


func stable_key() -> String:
	return String(id)
