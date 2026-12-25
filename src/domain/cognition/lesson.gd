class_name Lesson
extends RefCounted

## What one try taught: expected against perceived (DOMAIN_MODEL.md §15). A
## derived result of one step, never saved. Its readers know no object.

## Relief less surprising than this is what he counted on.
const COUNTED_ON := 0.5
## Origin of a lesson about something that happened to him, not an act of his.
const SUFFERED: StringName = &"suffered"

var origin: StringName = &"own"
var credibility: float = 1.0
var action: StringName
## The role he had in the perceived occurrence.
var self_role: StringName = &"actor"
## The perceived occurrence: its id, event kind and the sense that caught it.
var execution_id: StringName
var event_type
var modality: StringName = &"vision"
## True when the try happened and its felt result was at hand.
var tried: bool = false
## RoleBinding of the perceived participants.
var bindings
var kinds: Dictionary = {}
var cues: Array = []
var outcome: StringName
var new_outcome: bool = false
## Per effect: {effect, expected, occurred, surprise}. Surprise is what happened
## (0 or 1) less what he expected, his own tries with these kinds counted.
var effects: Array = []
## need id -> drop felt
var relief: Dictionary = {}
var harm: float = 0.0
## The need that pressed him most as he tried; empty when none did.
var need: StringName = &""


## The largest surprise among the effects, signed as good or bad news: harm that
## came unexpected is bad, harm expected that did not come is good.
func surprise() -> float:
	var result := 0.0
	for effect in effects:
		var value: float = effect["surprise"]
		if effect["effect"] == "hurts":
			value = -value
		if absf(value) > absf(result):
			result = value
	return result


## He felt relief he had not counted on.
func unexpected_relief() -> bool:
	return relief_surprise() > COUNTED_ON


## How unexpected the relief he felt was; 0 when he felt none.
func relief_surprise() -> float:
	var result := 0.0
	for effect in effects:
		if effect["occurred"] and String(effect["effect"]).begins_with("feels:"):
			result = maxf(result, effect["surprise"])
	return result
