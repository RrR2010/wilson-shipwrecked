class_name TraitProfile
extends RefCounted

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

var _curiosity: float
var _risk_tolerance: float
var _independence: float


func _init(p_profile_id: StringName, p_curiosity: float, p_risk_tolerance: float, p_independence: float) -> void:
	assert(p_profile_id != &"", "TraitProfile requires profile id")
	for value in [p_curiosity, p_risk_tolerance, p_independence]:
		assert(is_finite(value) and value >= 0.0 and value <= 1.0, "Trait values must be within [0,1]")
	profile_id = p_profile_id
	_curiosity = p_curiosity
	_risk_tolerance = p_risk_tolerance
	_independence = p_independence


func to_record() -> Dictionary:
	return {
		"profile_id": String(profile_id),
		"curiosity": _curiosity,
		"risk_tolerance": _risk_tolerance,
		"independence": _independence,
	}


static func from_record(record: Dictionary):
	return new(
		StringName(record["profile_id"]), float(record["curiosity"]),
		float(record["risk_tolerance"]), float(record["independence"])
	)
