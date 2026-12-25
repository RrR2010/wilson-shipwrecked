class_name NeedDefinition
extends "res://src/domain/content/content_definition.gd"

## One authored need. Its kind decides which worth term it feeds: a bodily need
## occupies focus, boredom only makes the mind restless (DOMAIN_OPERATIONS.md §13).

const KIND_BODILY: StringName = &"bodily"
const KIND_BOREDOM: StringName = &"boredom"
const KINDS: Array[StringName] = [KIND_BODILY, KIND_BOREDOM]

var id: StringName
var kind: StringName
var rate_per_second: float


func _init(p_id: StringName, p_kind: StringName, p_rate_per_second: float) -> void:
	assert(p_id != &"", "NeedDefinition requires id")
	assert(KINDS.has(p_kind), "NeedDefinition requires a known kind")
	assert(is_finite(p_rate_per_second), "Need rate must be finite")
	id = p_id
	kind = p_kind
	rate_per_second = p_rate_per_second


## Null when the record is not a valid need declaration.
static func from_record(record: Variant):
	if not (record is Dictionary) or not (record.get("id") is String) or String(record["id"]).is_empty():
		return null
	if not (record.get("kind") is String) or not KINDS.has(StringName(record["kind"])):
		return null
	var rate = record.get("rate_per_second")
	if not (rate is int or rate is float) or not is_finite(float(rate)):
		return null
	return new(StringName(record["id"]), StringName(record["kind"]), float(rate))


func stable_key() -> String:
	return String(id)
