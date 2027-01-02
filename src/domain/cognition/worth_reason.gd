class_name WorthReason
extends RefCounted

## One bounded reason for an act: a named worth term and its source record.
## `key` names the fact behind the value (the need relieved, the habit, the
## suggester). When duplicate candidates merge, reasons with the same term and key
## are the same fact and count once; different keys add up inside the term's range.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")

var term: int
var value: float
var source: StringName
var key: StringName
var detail: Dictionary
## The band it speaks from; 0 takes that of its need or its term.
var band := 0
## What it would bring about (Motive.condition). Across terms one condition counts
## once, the strongest. Empty: the fact is its term and key.
var condition: StringName = &""


func _init(p_term: int, p_value: float, p_source: StringName, p_key: StringName = &"", p_detail: Dictionary = {}, p_condition: StringName = &"") -> void:
	assert(p_term >= 0 and p_term < Rules.Term.size(), "Unknown worth term")
	assert(is_finite(p_value), "Worth values must be finite")
	assert(
		p_value >= Rules.TERM_MIN[p_term] and p_value <= Rules.TERM_MAX[p_term],
		"Worth value outside the range of %s" % Rules.TERM_NAMES[p_term]
	)
	assert(p_source != &"", "WorthReason requires a source")
	term = p_term
	value = p_value
	source = p_source
	key = p_key
	detail = p_detail.duplicate(true)
	condition = p_condition


## The same reason, weighed anew.
func with_value(p_value: float, p_detail: Dictionary):
	var result = new(term, p_value, source, key, p_detail, condition)
	result.band = band
	return result


func to_dictionary() -> Dictionary:
	var result := {
		"term": Rules.TERM_NAMES[term],
		"value": value,
		"source": String(source),
		"key": String(key),
		"detail": detail.duplicate(true),
	}
	if condition != &"":
		result["condition"] = String(condition)
	return result


## Stable order independent of the order sources were asked.
static func less(a, b) -> bool:
	if a.term != b.term:
		return a.term < b.term
	if a.key != b.key:
		return String(a.key) < String(b.key)
	if a.source != b.source:
		return String(a.source) < String(b.source)
	if a.value != b.value:
		return a.value < b.value
	if a.condition != b.condition:
		return String(a.condition) < String(b.condition)
	return str(a.detail) < str(b.detail)
