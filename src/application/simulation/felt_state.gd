class_name FeltState
extends RefCounted

## His state of the moment as the felt equation takes it (GUARDS_AND_CALIBRATION.md
## §11.20): each from 0 to 1, but his mood and how hot it is from -1 to 1. It reads his
## own needs, emotions, likings and beliefs, and the weather and light he stands in.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const FeltEquation = preload("res://src/domain/cognition/felt_equation.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")

## Someone he likes this near keeps him company.
const COMPANY_METRES := 6.0
const LIKED_FROM := 0.05
const ANIMAL: StringName = &"animal"

var _content
var _drives
var _emotions
var _associations
var _beliefs
var _environment
var _self_state


## `environment` and `self_state` (point()) may be null: then neither dark, heat nor
## company says anything.
func _init(content, drives, emotions, associations, beliefs, environment = null, self_state = null) -> void:
	_content = content
	_drives = drives
	_emotions = emotions
	_associations = associations
	_beliefs = beliefs
	_environment = environment
	_self_state = self_state


func read() -> Dictionary:
	var boredom: Array = _content.need_set().boredom_ids()
	var needs: Array = _drives.need_ids().filter(func(id): return not boredom.has(id)).map(func(id): return _drives.value(id))
	var good := 0.0
	var bad := 0.0
	var fear := 0.0
	for state in _emotions.active():
		if _content.feelings.pleasant.has(state.emotion):
			good = maxf(good, state.intensity())
		else:
			bad = maxf(bad, state.intensity())
		if state.harm > 0.0:
			fear = maxf(fear, state.intensity())
	var result := {
		&"distress": FeltEquation.distress(_content.feelings, needs), &"mood": good - bad, &"fear": fear, &"company": _company(),
		&"fatigue": _drives.value(DriveState.ENERGY) if _drives.has_need(DriveState.ENERGY) else 0.0, &"dark": 0.0, &"hot": 0.0,
	}
	if _environment != null:
		if _content.day != null:
			result[&"dark"] = _content.day.darkness(_environment.daylight_phase)
		var weather = _content.get_weather_definition(_environment.weather)
		if weather != null:
			for condition in _content.feelings.heat:
				result[&"hot"] += _content.feelings.heat[condition] * float(weather.conditions.get(condition, 0.0))
			result[&"hot"] = clampf(result[&"hot"], -1.0, 1.0)
	return result


func _company() -> float:
	var from = null if _self_state == null else _self_state.point()
	if from == null:
		return 0.0
	var believed = BelievedWorld.of(_beliefs)
	for held in _associations.entries():
		if held["valence"] < LIKED_FROM or held["subject"].kind != RuntimeWorldRef.Kind.ENTITY:
			continue
		var kind: StringName = believed.kind_of(held["subject"])
		var definition = null if kind == &"" else _content.get_entity_definition(DomainId.entity_type(kind))
		if definition == null or not definition.has_category(DomainId.category(ANIMAL)):
			continue
		var seen = _beliefs.location_entry(held["subject"])
		if seen != null and not seen.missing and seen.point != null and from.distance_to(seen.point) <= COMPANY_METRES:
			return 1.0
	return 0.0
