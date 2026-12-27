class_name OngoingActRates
extends RefCounted

## The rates his needs move at while he does what he is doing: an act that relieves a
## need as it goes on lowers it, and in one he is asleep in, his needs rise as slowly
## as content says; beside a finished site made for resting it relieves more. It wraps his other rates and mutates nothing.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const SiteFunctions = preload("res://src/domain/world/site_functions.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")

var _action_execution
var _content
var _actor_role: StringName
var _exposure
## WorldQuery and EntityStore; null where nothing is built to rest at.
var _world
var _entities


func _init(action_execution, content, exposure = null, actor_role: StringName = &"actor", world = null, entities = null) -> void:
	assert(action_execution != null and content != null, "OngoingActRates requires his acts and content")
	_action_execution = action_execution
	_content = content
	_exposure = exposure
	_actor_role = actor_role
	if world != null and entities != null and SiteFunctions.offered(content, SiteFunctions.RESTS):
		_world = world
		_entities = entities


func rates(base: Dictionary) -> Dictionary:
	var result := base.duplicate()
	var needs: Array = _content.need_set().definitions()
	if _content.day != null:
		for need in needs:
			if need.kind == NeedDefinition.KIND_BODILY:
				result[need.id] = float(result.get(need.id, 0.0)) * _content.day.body_rate
	if _exposure != null:
		result = _exposure.rates(result)
	for state in _action_execution.active_states():
		if not state.bindings.has(_actor_role) or not state.bindings.get_subject(_actor_role).equals(RuntimeWorldRef.wilson()):
			continue
		if state.action_definition.asleep:
			for need in needs:
				if float(result.get(need.id, 0.0)) > 0.0:
					result[need.id] = float(result[need.id]) * need.asleep_share
		var rested: float = _rested_by() if state.action_definition.asleep else 1.0
		for relief in _content.need_relief_definitions():
			if relief.per_second > 0.0 and relief.action_id.equals(state.action_definition.id):
				result[relief.drive_id] = float(result.get(relief.drive_id, 0.0)) - relief.per_second * rested
	return result


## How much more sleep gives him where he is.
func _rested_by() -> float:
	if _world == null:
		return 1.0
	var wilson = RuntimeWorldRef.wilson()
	var from = _world.get_runtime_point(wilson)
	var result := 1.0
	for entity in _entities.entities():
		if _content.hosted_assembly(entity.type_id) == null:
			continue
		var site = RuntimeWorldRef.entity(entity.id)
		var numbers: Dictionary = SiteFunctions.at(_world, _content, _entities, site, SiteFunctions.RESTS)
		if numbers.is_empty():
			continue
		var at = _world.get_runtime_point(site)
		var near: bool = _world.are_co_located(wilson, site) if from == null or at == null else from.distance_to(at) <= numbers[&"metres"]
		if near:
			result = maxf(result, numbers[&"factor"])
	return result
