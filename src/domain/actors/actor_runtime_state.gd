class_name ActorRuntimeState
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

var actor
var profile_id: StringName
var mode: StringName
var decision_cooldown: float
var last_rule_id: StringName
## Seconds until its next act, and how many it has started.
var act_cooldown: float = 0.0
var act_count: int = 0
## A walk under way, where content gives points: the point it heads for (null
## when it walks nowhere), the thing it goes to take (null when it carries off what
## it holds) and the authored act it walks for.
var walk_to = null
var walk_target = null
var walk_act: StringName = &""


func stop_walking() -> void:
	walk_to = null
	walk_target = null
	walk_act = &""


func _init(
	p_actor,
	p_profile_id: StringName,
	p_mode: StringName,
	p_decision_cooldown: float = 0.0,
	p_last_rule_id: StringName = &""
) -> void:
	assert(p_actor != null and p_actor.kind == RuntimeWorldRef.Kind.ENTITY, "ActorRuntimeState requires entity actor")
	assert(p_profile_id != &"" and p_mode != &"", "ActorRuntimeState ids cannot be empty")
	assert(is_finite(p_decision_cooldown) and p_decision_cooldown >= 0.0, "Actor cooldown must be finite and non-negative")
	actor = p_actor
	profile_id = p_profile_id
	mode = p_mode
	decision_cooldown = p_decision_cooldown
	last_rule_id = p_last_rule_id
