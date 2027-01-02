class_name EmotionDefinition
extends "res://src/domain/content/content_definition.gd"

## One authored emotion: which appraisals raise it and how strongly, how long it
## takes to fade and which responses it calls for. Appraisals and responses are
## closed vocabulary (DOMAIN_OPERATIONS.md §13); the emotion itself is content.

const HARM_EXPECTED: StringName = &"harm_expected"
## Another actor's act kept him from what he pursues.
const GOAL_BLOCKED: StringName = &"goal_blocked_by_actor"
## His own try came to nothing: no one did it to him.
const GOAL_FAILED: StringName = &"goal_failed"
const LOST_VALUED: StringName = &"lost_something_valued"
const BETTER_THAN_EXPECTED: StringName = &"better_than_expected"
const REACHED_AFTER_EFFORT: StringName = &"goal_reached_after_effort"
## A hunch that someone took what he cares about; always the weaker one.
const SUSPECTED: StringName = &"suspected_of_taking"
## Something like what a memory is about; only a memory raises it, never content.
const REMINDED: StringName = &"reminded"
## Something changed all at once, and he has seldom seen that.
const UNEXPECTED_CHANGE: StringName = &"unexpected_change"
## A try of his showed him something it had never shown.
const DISCOVERED: StringName = &"discovered"
## He took the time to look, and it did him good.
const SAVOURED: StringName = &"savoured"
## Something struck him or did him harm: he feels it now, whatever he expects next.
const HURT: StringName = &"hurt"
## A work of his came undone.
const LOST_WORK: StringName = &"lost_work"
## Something of his body, worked out by the table of feelings; never authored.
const FELT: StringName = &"felt"
const APPRAISALS: Array[StringName] = [HARM_EXPECTED, GOAL_BLOCKED, GOAL_FAILED, LOST_VALUED, BETTER_THAN_EXPECTED, REACHED_AFTER_EFFORT, SUSPECTED, UNEXPECTED_CHANGE, DISCOVERED, SAVOURED, HURT, LOST_WORK]
## Appraisals that only perceived events with authored ids can raise.
const EVENT_APPRAISALS: Array[StringName] = [GOAL_BLOCKED, GOAL_FAILED, LOST_VALUED, SAVOURED, HURT]

const AVOID: StringName = &"avoid"
const CONFRONT: StringName = &"confront"
const REPEAT: StringName = &"repeat"
const CELEBRATE: StringName = &"celebrate"
## Go and see what it is.
const EXAMINE: StringName = &"examine"
## Pause over it.
const DWELL: StringName = &"dwell"
const RESPONSES: Array[StringName] = [AVOID, CONFRONT, REPEAT, CELEBRATE, EXAMINE, DWELL]

var id: StringName
var fade_seconds: float
## appraisal -> {"intensity": float, "events": Array[StringName], "after": int}
var appraisals: Dictionary
## response -> intensity it takes to call for it
var responses: Dictionary
## response -> intensity from which it no longer calls for it, where it has one
var response_limits: Dictionary
## How far full intensity widens reach.
var reach_shift: float
## Felt less than this it shows as the other emotion named, a smaller reaction; empty for none.
var mild_below := 0.0
var mild_shows: StringName = &""


func _init(p_id: StringName, p_fade_seconds: float, p_appraisals: Dictionary, p_responses: Dictionary, p_reach_shift: float = 0.0, p_response_limits: Dictionary = {}) -> void:
	assert(p_id != &"", "EmotionDefinition requires id")
	assert(is_finite(p_fade_seconds) and p_fade_seconds > 0.0, "An emotion requires a fade")
	id = p_id
	fade_seconds = p_fade_seconds
	appraisals = p_appraisals.duplicate(true)
	responses = p_responses.duplicate()
	reach_shift = p_reach_shift
	response_limits = p_response_limits.duplicate()


## The emotion whose reaction it has when felt this strongly.
func shows_as(intensity: float) -> StringName:
	return mild_shows if mild_shows != &"" and intensity < mild_below else id


## Whether it then has him go against someone or something, or keep away from it.
func grips(intensity: float) -> bool:
	return calls_for(CONFRONT, intensity) or calls_for(AVOID, intensity)


func calls_for(response: StringName, intensity: float) -> bool:
	return responses.has(response) and intensity >= float(responses[response]) and intensity < float(response_limits.get(response, INF))


func stable_key() -> String:
	return String(id)
