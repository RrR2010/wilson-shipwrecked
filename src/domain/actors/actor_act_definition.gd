class_name ActorActDefinition
extends "res://src/domain/content/content_definition.gd"

## Something another actor does of its own accord: an authored resolution run on
## any thing whose capabilities cover `wants`. It names no thing and no actor.

var id: StringName
var resolution_id: StringName
var wants: Array[StringName]
## Seconds between attempts; it lingers this long with what it just took.
var every: float
## Place the actor takes what it holds to; empty keeps it where it is.
var carry_to: StringName
## Whether it also takes parts installed at a site, loose things first.
var takes_attached: bool


func _init(p_id: StringName, p_resolution_id: StringName, p_wants: Array[StringName], p_every: float, p_carry_to: StringName = &"", p_takes_attached: bool = false) -> void:
	assert(p_id != &"" and p_resolution_id != &"", "ActorActDefinition requires id and resolution")
	assert(not p_wants.is_empty(), "ActorActDefinition requires wanted capabilities")
	assert(is_finite(p_every) and p_every > 0.0, "Actor act interval must be finite and positive")
	id = p_id
	resolution_id = p_resolution_id
	wants = p_wants.duplicate()
	every = p_every
	carry_to = p_carry_to
	takes_attached = p_takes_attached


func stable_key() -> String:
	return String(id)
