class_name OngoingActRates
extends RefCounted

## The rates his needs move at while he does what he is doing: an act that relieves a
## need as it goes on lowers it, and in one he is asleep in, his needs rise as slowly
## as content says. It wraps his other rates and mutates nothing.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")

var _action_execution
var _content
var _actor_role: StringName
var _exposure


func _init(action_execution, content, exposure = null, actor_role: StringName = &"actor") -> void:
	assert(action_execution != null and content != null, "OngoingActRates requires his acts and content")
	_action_execution = action_execution
	_content = content
	_exposure = exposure
	_actor_role = actor_role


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
		for relief in _content.need_relief_definitions():
			if relief.per_second > 0.0 and relief.action_id.equals(state.action_definition.id):
				result[relief.drive_id] = float(result.get(relief.drive_id, 0.0)) - relief.per_second
	return result
