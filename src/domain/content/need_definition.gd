class_name NeedDefinition
extends "res://src/domain/content/content_definition.gd"

## One authored need. Its kind decides which worth term it feeds: a bodily need
## occupies focus, boredom only makes the mind restless (DOMAIN_OPERATIONS.md §13).

const KIND_BODILY: StringName = &"bodily"
const KIND_BOREDOM: StringName = &"boredom"
const KINDS: Array[StringName] = [KIND_BODILY, KIND_BOREDOM]

## The curve of urgency to pressure: above 1 he feels it later, at 1 as it comes.
const DEFAULT_EXPONENT := 1.5
const MIN_EXPONENT := 0.5
const MAX_EXPONENT := 4.0
## 1 body, 2 safety, 3 emotions and others, 4 the rest.
const LEVELS := 4

var id: StringName
var kind: StringName
var rate_per_second: float
var pressure_exponent: float
var level: int


func _init(p_id: StringName, p_kind: StringName, p_rate_per_second: float, p_pressure_exponent: float = DEFAULT_EXPONENT, p_level: int = 0) -> void:
	assert(p_id != &"", "NeedDefinition requires id")
	assert(KINDS.has(p_kind), "NeedDefinition requires a known kind")
	assert(is_finite(p_rate_per_second), "Need rate must be finite")
	id = p_id
	kind = p_kind
	rate_per_second = p_rate_per_second
	assert(valid_exponent(p_pressure_exponent), "Need pressure exponent out of range")
	pressure_exponent = p_pressure_exponent
	# Undeclared: a bodily need is of the body, boredom of the rest.
	level = p_level if p_level != 0 else (1 if p_kind == KIND_BODILY else LEVELS)
	assert(level >= 1 and level <= LEVELS, "Need level out of range")


static func valid_exponent(value) -> bool:
	return (value is int or value is float) and is_finite(float(value)) \
			and float(value) >= MIN_EXPONENT and float(value) <= MAX_EXPONENT


## Null when the record is not a valid need declaration.
static func from_record(record: Variant):
	if not (record is Dictionary) or not (record.get("id") is String) or String(record["id"]).is_empty():
		return null
	if not (record.get("kind") is String) or not KINDS.has(StringName(record["kind"])):
		return null
	var rate = record.get("rate_per_second")
	if not (rate is int or rate is float) or not is_finite(float(rate)):
		return null
	var exponent = record.get("pressure_exponent", DEFAULT_EXPONENT)
	var p_level = record.get("level", 0)
	if not valid_exponent(exponent) or not (p_level is int or p_level is float) or int(p_level) != p_level \
			or int(p_level) < 0 or int(p_level) > LEVELS:
		return null
	return new(StringName(record["id"]), StringName(record["kind"]), float(rate), float(exponent), int(p_level))


func stable_key() -> String:
	return String(id)
