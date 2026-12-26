class_name ActorActDefinition
extends "res://src/domain/content/content_definition.gd"

## Something another actor does of its own accord: an authored resolution run on
## any thing whose capabilities cover `wants` and, when it is drawn by smells, that
## smells of one of them. It names no thing and no actor.

## Kept for a walk that runs from something: no authored act may have this name.
const FLEEING: StringName = &"fleeing"

var id: StringName
var resolution_id: StringName
var wants: Array[StringName]
## Seconds between attempts; it lingers this long with what it just took.
var every: float
## Place the actor takes what it holds to; empty keeps it where it is.
var carry_to: StringName
## Whether it also takes parts installed at a site, loose things first.
var takes_attached: bool
## Qualities of smell (QualityDefinition) that draw it, the strongest first; empty
## when it goes by what things can do alone.
var drawn_by: Array[StringName] = []
## A smell fainter than this where it stands does not draw it.
var least_smell := 0.0

## Capabilities that put it off a thing.
var but_not: Array[StringName] = []
## Metres from Wilson within which it leaves a thing alone; 0 when it does not mind.
var unseen_within := 0.0
## The resolution by which it leaves what it took behind something big in another
## place; empty when it hides nothing.
var hides: StringName = &""


func _init(p_id: StringName, p_resolution_id: StringName, p_wants: Array[StringName], p_every: float, p_carry_to: StringName = &"", p_takes_attached: bool = false) -> void:
	assert(p_id != &"" and p_resolution_id != &"", "ActorActDefinition requires id and resolution")
	assert(is_finite(p_every) and p_every > 0.0, "Actor act interval must be finite and positive")
	id = p_id
	resolution_id = p_resolution_id
	wants = p_wants.duplicate()
	every = p_every
	carry_to = p_carry_to
	takes_attached = p_takes_attached


func stable_key() -> String:
	return String(id)
