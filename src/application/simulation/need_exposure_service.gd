class_name NeedExposureService
extends RefCounted

## Application boundary turning weather and shelter, both World truth about his body,
## into the rates his needs rise at. It mutates nothing. The weather read is the
## present one, so a host advancing in long steps applies it to the whole step.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")

var _environment
var _wilson
var _world
var _entities
var _content


func _init(environment, wilson_world_state, world_query, entities, content) -> void:
	assert(environment != null and wilson_world_state != null and world_query != null and entities != null and content != null,
		"NeedExposureService requires World reads")
	_environment = environment
	_wilson = wilson_world_state
	_world = world_query
	_entities = entities
	_content = content


## `base` with what he is exposed to now added. A need nothing exposes him to falls
## at the fastest recovery its exposures declare.
func rates(base: Dictionary) -> Dictionary:
	var result := base.duplicate()
	var definitions: Array = _content.need_exposure_definitions()
	var weather = null if definitions.is_empty() else _content.get_weather_definition(_environment.weather)
	if weather == null:
		return result
	var exposed := {}
	var recovery := {}
	for definition in definitions:
		var strength := clampf(float(weather.conditions.get(definition.condition_id, 0.0)), 0.0, 1.0)
		strength *= 1.0 - _world.place_shelter(RuntimeWorldRef.wilson(), definition.condition_id)
		if strength > 0.0 and not _shielded(definition.unless_capability):
			exposed[definition.need_id] = true
			result[definition.need_id] = float(result.get(definition.need_id, 0.0)) + definition.per_second * strength
		elif definition.recover_per_second > 0.0:
			recovery[definition.need_id] = maxf(definition.recover_per_second, recovery.get(definition.need_id, 0.0))
	for need_id in recovery:
		if not exposed.has(need_id):
			result[need_id] = float(result.get(need_id, 0.0)) - recovery[need_id]
	return result


func _shielded(capability: StringName) -> bool:
	var wanted = DomainId.capability(capability)
	var graspable = DomainId.capability(&"graspable")
	return _entities.entities().any(func(entity):
		if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE or not entity.place_id.equals(_wilson.place_id):
			return false
		var subject = RuntimeWorldRef.entity(entity.id)
		return _world.has_authored_capability(subject, wanted) and not _world.has_authored_capability(subject, graspable))
