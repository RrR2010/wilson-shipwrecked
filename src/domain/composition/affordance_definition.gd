class_name AffordanceDefinition
extends "res://src/domain/content/content_definition.gd"

## A capability things have by what they are like (DOMAIN_CATALOGS.md §18). `when` is
## settled once, at load; `blocked_by` names the bands in which a thing does not have
## it for now, read when asked.

const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const TraitCondition = preload("res://src/domain/composition/trait_condition.gd")

const KEYS: Array[String] = ["id", "when", "blocked_by", "quality", "perceived_by"]
const ROUTES: Array[StringName] = [&"look", &"handle", &"open"]

var id: StringName
## Any one of these conditions gives it.
var when: Array = []
## axis id -> {band id: true}
var blocked_by: Dictionary = {}
## The route that shows it, or &"" while nothing asks Wilson to know it.
var perceived_by: StringName
var _quality_by_size: Dictionary = {}


## Why the record is no affordance, or "".
static func problem(record: Dictionary) -> String:
	var ways: Array = _ways(record)
	if ways.is_empty():
		return "when is missing"
	for way in ways:
		var found := TraitCondition.problem(way)
		if found != "":
			return "when: %s" % found
	var blocks = record.get("blocked_by", {})
	if not (blocks is Dictionary) or not blocks.values().all(func(bands): return bands is Array and not bands.is_empty()):
		return "blocked_by must list bands by state"
	if record.has("perceived_by") and (not (record["perceived_by"] is String) or not ROUTES.has(StringName(record["perceived_by"]))):
		return "perceived_by must be one of %s" % [ROUTES]
	var quality = record.get("quality", {"size": {}})
	if not (quality is Dictionary) or quality.keys() != ["size"] or not (quality["size"] is Dictionary):
		return "quality takes a size"
	for size in quality["size"]:
		var note = quality["size"][size]
		if not TraitSchema.SIZES.has(StringName(size)) or not TraitSchema.is_number(note) or float(note) <= 0.0 or float(note) > 1.0:
			return "quality of size %s must be above 0 and up to 1" % size
	return ""


static func _ways(record: Dictionary) -> Array:
	var ways = record.get("when")
	return [] if ways == null else (ways if ways is Array else [ways])


func _init(record: Dictionary) -> void:
	id = StringName(record["id"])
	for way in _ways(record):
		when.append(TraitCondition.new(way))
	for axis_id in record.get("blocked_by", {}):
		var bands := {}
		for band in record["blocked_by"][axis_id]:
			bands[StringName(band)] = true
		blocked_by[StringName(axis_id)] = bands
	perceived_by = StringName(record.get("perceived_by", ""))
	for size in record.get("quality", {}).get("size", {}):
		_quality_by_size[StringName(size)] = float(record["quality"]["size"][size])


## How well a part with these facts gives it, from 0 (not at all) to 1.
func quality_for(facts: Dictionary, size: StringName) -> float:
	if not when.any(func(way): return way.holds(facts)):
		return 0.0
	return _quality_by_size.get(size, 1.0)


func stable_key() -> String:
	return String(id)
