class_name Motive
extends RefCounted

## Something he wants made true, and how hard it presses now. It never says what an
## act would give: chance, share and novelty belong to the act. Derived at each
## decision and stored by nobody.

const NEED: StringName = &"need"
const GOAL: StringName = &"goal"
const CURIOSITY: StringName = &"curiosity"
const EMOTION: StringName = &"emotion"
const SUGGESTION: StringName = &"suggestion"
const SOURCES: Array[StringName] = [NEED, GOAL, CURIOSITY, EMOTION, SUGGESTION]

const RELIEVED := "relieved"
const CONFRONTED := "confronted"
## "filled:<work>/<slot>": a part stands in that slot.
const FILLED := "filled"

var condition: StringName
var pressure: float
var band: int
## Hope about what he does not know; only an adopted goal has any.
var insistence: float
var source: StringName
## The emotion it comes from, or empty.
var emotion: StringName = &""


func _init(p_condition: StringName, p_pressure: float, p_band: int, p_source: StringName, p_insistence: float = 0.0) -> void:
	assert(String(p_condition).contains(":"), "Motive requires a condition of the form what:whom")
	assert(is_finite(p_pressure) and p_pressure >= 0.0 and p_pressure <= 1.0, "Motive pressure out of range")
	assert(p_band >= 1 and p_band <= 4, "Motive band out of range")
	assert(is_finite(p_insistence) and p_insistence >= 0.0 and p_insistence <= 1.0, "Motive insistence out of range")
	assert(SOURCES.has(p_source), "Motive requires a known source")
	condition = p_condition
	pressure = p_pressure
	band = p_band
	source = p_source
	insistence = p_insistence


static func condition_of(what: String, whom: String) -> StringName:
	return StringName("%s:%s" % [what, whom])


func to_dictionary() -> Dictionary:
	return {
		"condition": String(condition), "pressure": pressure, "band": band,
		"insistence": insistence, "source": String(source),
	}


## The stronger first, then a stable order.
static func before(a, b) -> bool:
	if a.pressure != b.pressure:
		return a.pressure > b.pressure
	if a.condition != b.condition:
		return String(a.condition) < String(b.condition)
	return SOURCES.find(a.source) < SOURCES.find(b.source)
