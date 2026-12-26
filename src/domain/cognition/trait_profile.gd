class_name TraitProfile
extends RefCounted

const NeedDefinition = preload("res://src/domain/content/need_definition.gd")

## Wilson's stable dispositions, set once at run creation. They never drift, so
## the values themselves are persisted, not only the profile that produced them.

var profile_id: StringName
var curiosity: float:
	get:
		return _curiosity
var risk_tolerance: float:
	get:
		return _risk_tolerance
var independence: float:
	get:
		return _independence

## Fervour: the starting presence belief, and the rate it then moves at.
var presence_belief: float:
	get:
		return _presence_belief
var presence_growth: float:
	get:
		return _presence_growth

## need id -> pressure exponent, for the needs he feels unlike most: resistant above
## the need's own, sensitive below.
var need_curves: Dictionary:
	get:
		return _need_curves.duplicate()

## How firmly he holds to one line of thought, how readily he drifts into just looking
## at the world, and how much of what he feels shows. All start in the middle.
const PACE: Array[StringName] = [&"steadiness", &"dreaminess", &"expressiveness"]
const MIDDLE := 0.5
var steadiness: float:
	get:
		return _pace.get(&"steadiness", MIDDLE)
var dreaminess: float:
	get:
		return _pace.get(&"dreaminess", MIDDLE)
var expressiveness: float:
	get:
		return _pace.get(&"expressiveness", MIDDLE)

var _pace: Dictionary = {}
var _need_curves: Dictionary = {}
var _presence_belief: float
var _presence_growth: float
var _curiosity: float
var _risk_tolerance: float
var _independence: float


func _init(p_profile_id: StringName, p_curiosity: float, p_risk_tolerance: float, p_independence: float, p_presence_belief: float = 0.0, p_presence_growth: float = 1.0, p_need_curves: Dictionary = {}, p_pace: Dictionary = {}) -> void:
	assert(p_profile_id != &"", "TraitProfile requires profile id")
	for value in [p_curiosity, p_risk_tolerance, p_independence]:
		assert(is_finite(value) and value >= 0.0 and value <= 1.0, "Trait values must be within [0,1]")
	assert(is_finite(p_presence_belief) and p_presence_belief >= 0.0 and p_presence_belief <= 1.0, "Presence belief must be within [0,1]")
	assert(is_finite(p_presence_growth) and p_presence_growth >= 0.0 and p_presence_growth <= 2.0, "Presence growth must be within [0,2]")
	_presence_belief = p_presence_belief
	_presence_growth = p_presence_growth
	profile_id = p_profile_id
	_curiosity = p_curiosity
	_risk_tolerance = p_risk_tolerance
	_independence = p_independence
	for need_id in p_need_curves:
		assert(NeedDefinition.valid_exponent(p_need_curves[need_id]), "Need curve out of range")
		_need_curves[StringName(need_id)] = float(p_need_curves[need_id])
	for name in p_pace:
		assert(PACE.has(StringName(name)) and float(p_pace[name]) >= 0.0 and float(p_pace[name]) <= 1.0, "Pace must be known and within [0,1]")
		_pace[StringName(name)] = float(p_pace[name])


func to_record() -> Dictionary:
	var record := {
		"profile_id": String(profile_id),
		"curiosity": _curiosity,
		"risk_tolerance": _risk_tolerance,
		"independence": _independence,
		"presence_belief": _presence_belief,
		"presence_growth": _presence_growth,
	}
	if not _need_curves.is_empty():
		var ids: Array = _need_curves.keys().map(func(id): return String(id))
		ids.sort()
		record["need_curves"] = {}
		for id in ids:
			record["need_curves"][id] = _need_curves[StringName(id)]
	for name in PACE:
		if _pace.has(name):
			record.get_or_add("pace", {})[String(name)] = _pace[name]
	return record


static func from_record(record: Dictionary):
	return new(
		StringName(record["profile_id"]), float(record["curiosity"]),
		float(record["risk_tolerance"]), float(record["independence"]),
		float(record["presence_belief"]), float(record["presence_growth"]), record.get("need_curves", {}), record.get("pace", {})
	)
