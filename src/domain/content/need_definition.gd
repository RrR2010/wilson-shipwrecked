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
## 1 body, 2 safety and well-being, 3 others and expression, 4 dreams.
const BANDS := 4
const DEFAULT_IN_A_ROW := 3
## `satisfied_at` of a need no sitting satisfies.
const NEVER := -1.0

var id: StringName
var kind: StringName
var rate_per_second: float
var pressure_exponent: float
var band: int
## The most this need weighs on the bands above its own.
var presses := 1.0
## Share of its rate while he sleeps.
var asleep_share := 1.0
## Having begun to relieve it, he goes on down to here, at most `in_a_row` acts long.
var satisfied_at := NEVER
var in_a_row := DEFAULT_IN_A_ROW
## Whether he runs when it presses hard.
var hurries := true
## The moment by which it shows when it begins to press, by name; empty when it does not.
var sign: StringName = &""


func _init(p_id: StringName, p_kind: StringName, p_rate_per_second: float, p_pressure_exponent: float = DEFAULT_EXPONENT, p_band: int = 0) -> void:
	assert(p_id != &"", "NeedDefinition requires id")
	assert(KINDS.has(p_kind), "NeedDefinition requires a known kind")
	assert(is_finite(p_rate_per_second), "Need rate must be finite")
	id = p_id
	kind = p_kind
	rate_per_second = p_rate_per_second
	assert(valid_exponent(p_pressure_exponent), "Need pressure exponent out of range")
	pressure_exponent = p_pressure_exponent
	# Undeclared: a bodily need is of the body, boredom of well-being.
	band = p_band if p_band != 0 else (1 if p_kind == KIND_BODILY else 2)
	assert(band >= 1 and band <= BANDS, "Need band out of range")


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
	var p_band = record.get("band", 0)
	if not valid_exponent(exponent) or not (p_band is int or p_band is float) or int(p_band) != p_band \
			or int(p_band) < 0 or int(p_band) > BANDS:
		return null
	for name in ["presses", "asleep_share", "satisfied_at"]:
		if record.has(name) and not _is_share(record[name]):
			return null
	var turns = record.get("in_a_row", DEFAULT_IN_A_ROW)
	if not (turns is int or turns is float) or int(turns) != turns or int(turns) < 1 or not (record.get("hurries", true) is bool):
		return null
	if record.has("sign") and (not (record["sign"] is String) or record["sign"].is_empty()):
		return null
	var result = new(StringName(record["id"]), StringName(record["kind"]), float(rate), float(exponent), int(p_band))
	result.presses = float(record.get("presses", 1.0))
	result.asleep_share = float(record.get("asleep_share", 1.0))
	result.satisfied_at = float(record.get("satisfied_at", NEVER))
	result.in_a_row = int(turns)
	result.hurries = record.get("hurries", true)
	result.sign = StringName(record.get("sign", ""))
	return result


static func _is_share(value) -> bool:
	return (value is int or value is float) and float(value) >= 0.0 and float(value) <= 1.0


func stable_key() -> String:
	return String(id)
