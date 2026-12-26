class_name ActorProfileDefinition
extends "res://src/domain/content/content_definition.gd"

var id: StringName
var default_mode: StringName
var decision_interval: float
## ActorActDefinition, in authored order.
var acts: Array
## Metres per second it walks, where content gives points.
var walk_speed: float
## How big it is, against others (TraitSchema.SIZES).
var size: StringName = &"M"
## Metres at which it runs from a bigger being; 0 when it minds none.
var wary_within := 0.0
## The place it runs to; empty when it only gets away.
var home: StringName = &""
## Seconds it stays before it moves to another place when nothing here is worth
## taking; 0 when it stays where it is.
var roams := 0.0


func _init(p_id: StringName, p_default_mode: StringName = &"idle", p_decision_interval: float = 1.0, p_acts: Array = [], p_walk_speed: float = 3.0) -> void:
	assert(p_id != &"", "ActorProfileDefinition requires id")
	assert(p_default_mode != &"", "ActorProfileDefinition requires default mode")
	assert(is_finite(p_decision_interval) and p_decision_interval > 0.0, "Actor decision interval must be finite and positive")
	id = p_id
	default_mode = p_default_mode
	decision_interval = p_decision_interval
	acts = p_acts.duplicate()
	assert(is_finite(p_walk_speed) and p_walk_speed > 0.0, "Actor walk speed must be finite and positive")
	walk_speed = p_walk_speed


func stable_key() -> String:
	return String(id)
