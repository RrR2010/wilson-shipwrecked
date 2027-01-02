class_name Thought
extends RefCounted

## What is on Wilson's mind now, for whoever shows it: ids of the domain and nothing
## of how they look. Derived and never saved. It holds only what he believes.

const THINKING: StringName = &"thinking"
const REMEMBERING: StringName = &"remembering"
const FEELING: StringName = &"feeling"
## He does not know why it came to nothing.
const CONFUSION: StringName = &"confusion"
const HURT: StringName = &"hurt"

var mode: StringName
## The same while it is the same thought, which may only gain something.
var id: String
## What it is about: {"object", "category"} while he knows what it is; only
## "category" when he does not; {"trait", "value"} when nothing but one
## characteristic is left; {"cause"} for something without a body. Empty for nothing.
var target: Dictionary = {}
## As `target`, for what he does it with.
var held: Dictionary = {}
var intent: StringName = &""
## {"axis", "band"} of the state that is in the way, or empty.
var obstacle: Dictionary = {}
## HURT when what he remembers did that.
var happened: StringName = &""
## An emotion, or CONFUSION.
var emotion: StringName = &""
var need: StringName = &""
## A work or goal of his it is about, by its definition; `over` when he lets go of it.
var work: StringName = &""
var over := false
## What it is for (Purpose), or empty.
var purpose: String = ""


## Plain data; what is absent is left out.
func to_record() -> Dictionary:
	var result := {"mode": String(mode), "thought_id": id}
	for name in ["target", "held", "obstacle"]:
		if not get(name).is_empty():
			result[name] = get(name).duplicate()
	for name in ["intent", "happened", "emotion", "need", "work"]:
		if get(name) != &"":
			result[name] = String(get(name))
	if purpose != "":
		result["purpose"] = purpose
	if over:
		result["over"] = true
	return result
