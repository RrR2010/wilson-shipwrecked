class_name Lesson
extends RefCounted

## What one try taught: expected against perceived (DOMAIN_MODEL.md §15). A
## derived result of one step, never saved. Its readers know no object.

var origin: StringName = &"own"
var credibility: float = 1.0
var action: StringName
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
