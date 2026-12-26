class_name PropertyDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

enum ValueFamily {
	NUMBER,
	BOOLEAN,
	SYMBOL,
}

var id
var value_family: int
var min_value: Variant = null
var max_value: Variant = null
## The bands a visible gradual number is perceived in, lowest first, each
## {"id": StringName, "from": float}. Empty when he sees the number itself.
var bands: Array = []


func _init(p_id, p_value_family: int, p_min_value: Variant = null, p_max_value: Variant = null, p_bands: Array = []) -> void:
	assert(p_id != null, "PropertyDefinition requires PropertyId")
	p_id.assert_kind(DomainId.Kind.PROPERTY)
	assert(p_value_family >= 0 and p_value_family < ValueFamily.size(), "Invalid PropertyDefinition value family")
	id = p_id
	value_family = p_value_family
	min_value = p_min_value
	max_value = p_max_value
	if value_family == ValueFamily.NUMBER:
		if min_value != null:
			assert(min_value is int or min_value is float, "numeric property min must be numeric")
			assert(is_finite(float(min_value)), "numeric property min must be finite")
		if max_value != null:
			assert(max_value is int or max_value is float, "numeric property max must be numeric")
			assert(is_finite(float(max_value)), "numeric property max must be finite")
		if min_value != null and max_value != null:
			assert(float(min_value) <= float(max_value), "numeric property bounds are reversed")
	else:
		assert(min_value == null and max_value == null, "only numeric properties support bounds")
	assert(band_problem(p_value_family, p_min_value, p_max_value, p_bands).is_empty(), "invalid property bands")
	bands = p_bands.duplicate(true)


## Why these bands cannot describe the property, or "".
static func band_problem(family: int, lowest: Variant, highest: Variant, records: Array) -> String:
	if records.is_empty():
		return ""
	if family != ValueFamily.NUMBER or lowest == null or highest == null:
		return "bands need a number with a min and a max"
	var ids := {}
	var previous := -INF
	for band in records:
		if not (band is Dictionary) or band.size() != 2 or not band.has_all(["id", "from"]) \
				or not (band["from"] is int or band["from"] is float) or String(band["id"]) == "" or ids.has(String(band["id"])):
			return "a band needs its own id and a from"
		var from := float(band["from"])
		if (ids.is_empty() and from != float(lowest)) or from <= previous or from >= float(highest):
			return "bands start at the min and rise below the max"
		ids[String(band["id"])] = true
		previous = from
	return ""


## The index of the band a number falls in.
func _band_index(value: float) -> int:
	var found := 0
	for index in range(bands.size()):
		if value >= float(bands[index]["from"]):
			found = index
	return found


## The id of the band a number falls in; bands must be declared.
func band_of(value: float) -> StringName:
	return StringName(bands[_band_index(value)]["id"])


## What a number looks like: the middle of its band, or itself without bands. It
## stays a number, so that what he sees compares as the World's value does.
func seen_value(value: Variant) -> Variant:
	if bands.is_empty() or not (value is int or value is float):
		return value
	var index := _band_index(float(value))
	var upper: float = float(max_value) if index + 1 == bands.size() else float(bands[index + 1]["from"])
	return (float(bands[index]["from"]) + upper) * 0.5


func validate_value(value: Variant) -> bool:
	match value_family:
		ValueFamily.NUMBER:
			if not (value is int or value is float):
				return false
			var numeric = float(value)
			if not is_finite(numeric):
				return false
			if min_value != null and numeric < float(min_value):
				return false
			if max_value != null and numeric > float(max_value):
				return false
			return true
		ValueFamily.BOOLEAN:
			return value is bool
		ValueFamily.SYMBOL:
			return value is StringName or value is String
	return false


func supports_ordering() -> bool:
	return value_family == ValueFamily.NUMBER


func stable_key() -> String:
	return id.sort_key()
