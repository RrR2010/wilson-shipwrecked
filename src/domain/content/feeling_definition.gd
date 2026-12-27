class_name FeelingDefinition
extends "res://src/domain/content/content_definition.gd"

## The table that turns what his body felt into emotions, with his state of the moment
## as modifier (GUARDS_AND_CALIBRATION.md §11.20). Every emotion is one base times a
## bracket of modifiers; FeltEquation reads it and nothing else does.

const KEYS: Array[String] = ["gain", "gain_limits", "saturation", "need_curve", "distress_per_need", "size", "floor", "emotion", "agent", "pleasant", "heat"]
const ROWS: Array[String] = ["good", "bad", "surprise"]
## What a row or a bracket may name: his state, then what the body effects come to.
const STATE: Array[String] = ["mood", "company", "fatigue", "distress", "fear", "dark"]
const FACTS: Array[String] = ["pain", "disgust", "threat", "violation", "fall", "good", "bad", "soothed", "eased", "loss"]
const AGENTS: Array[String] = ["animal", "thing", "unknown", "nature", "self"]

## row -> {state name: weight}
var gain: Dictionary = {}
var gain_limits: Array = []
var saturation: float
var need_curve: float
var distress_per_need: float
## body effect -> how much of a good or a bad it is at full amount
var size: Dictionary = {}
## body effect -> the share of it left when it no longer surprises
var floor: Dictionary = {}
## emotion id -> {of, times, base, by: {name: weight}}
var emotions: Dictionary = {}
var agent: Dictionary = {}
## weather condition -> how hot (above 0) or cold (below) it makes him
var heat: Dictionary = {}
## Emotions that are good to have, by id.
var pleasant: Dictionary = {}


## Why the record is no such table, or "".
static func problem(record: Variant) -> String:
	if not (record is Dictionary) or record.size() != KEYS.size() or not record.has_all(KEYS):
		return "feelings requires exactly: %s" % ", ".join(KEYS)
	for name in ["saturation", "need_curve", "distress_per_need"]:
		if not _is_number(record[name]) or float(record[name]) <= 0.0:
			return "feelings %s must be above 0" % name
	if not (record["gain_limits"] is Array) or record["gain_limits"].size() != 2 or not record["gain_limits"].all(_is_number) \
			or float(record["gain_limits"][0]) <= 0.0 or float(record["gain_limits"][0]) > 1.0 or float(record["gain_limits"][1]) < 1.0:
		return "feelings gain_limits must be two numbers around 1"
	if not (record["pleasant"] is Array):
		return "feelings pleasant must list emotions"
	for section in ["gain", "size", "floor", "emotion", "agent", "heat"]:
		if not (record[section] is Dictionary):
			return "feelings %s must be a Dictionary" % section
	if record["gain"].size() != ROWS.size() or not record["gain"].has_all(ROWS):
		return "feelings gain requires exactly: %s" % ", ".join(ROWS)
	for row in ROWS:
		for name in record["gain"][row]:
			if not STATE.has(name) or not _is_number(record["gain"][row][name]):
				return "feelings gain %s cannot weigh %s" % [row, name]
	for section in ["size", "floor", "agent"]:
		for name in record[section]:
			if not _is_number(record[section][name]) or float(record[section][name]) < 0.0:
				return "feelings %s %s must be a number from 0" % [section, name]
	for condition in record["heat"]:
		if not _is_number(record["heat"][condition]) or absf(float(record["heat"][condition])) > 1.0:
			return "feelings heat of %s must be within -1 and 1" % condition
	if record["agent"].size() != AGENTS.size() or not record["agent"].has_all(AGENTS):
		return "feelings agent requires exactly: %s" % ", ".join(AGENTS)
	for id in record["emotion"]:
		var row = record["emotion"][id]
		if not (row is Dictionary) or not FACTS.has(row.get("of")) or not _is_number(row.get("base")) or row.get("times", "agent") != "agent":
			return "feelings emotion %s needs of and base" % id
		for name in row:
			if not ["of", "base", "times"].has(name) and (not (STATE.has(name) or FACTS.has(name)) or not _is_number(row[name])):
				return "feelings emotion %s cannot weigh %s" % [id, name]
	return ""


static func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _init(record: Dictionary) -> void:
	for name in ["saturation", "need_curve", "distress_per_need"]:
		set(name, float(record[name]))
	gain_limits = record["gain_limits"].map(func(value): return float(value))
	for row in ROWS:
		gain[StringName(row)] = _numbers(record["gain"][row])
	size = _numbers(record["size"])
	floor = _numbers(record["floor"])
	agent = _numbers(record["agent"])
	heat = _numbers(record["heat"])
	for id in record["pleasant"]:
		pleasant[StringName(id)] = true
	for id in record["emotion"]:
		var row: Dictionary = record["emotion"][id]
		var by := {}
		for name in row:
			if not ["of", "base", "times"].has(name):
				by[StringName(name)] = float(row[name])
		emotions[StringName(id)] = {"of": StringName(row["of"]), "times": StringName(row.get("times", "")), "base": float(row["base"]), "by": by}


static func _numbers(record: Dictionary) -> Dictionary:
	var result := {}
	for name in record:
		result[StringName(name)] = float(record[name])
	return result


func stable_key() -> String:
	return "feelings"
