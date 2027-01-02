class_name ProjectIdeaStore
extends "res://src/domain/core/state_owner.gd"

## Owner of the projects Wilson thought of from something he was exploring
## (BEHAVIORAL_MODEL.md §13): a belief that a work can be made, not knowledge of how.
## At most one idea per project definition, ever, which bounds it.

enum Status {
	HYPOTHESIS,  # trying it
	PROVEN,      # a stage of it stood
	UNWORKABLE,  # he gave it up as impossible
	LEARNED,     # given up, then he came to know the interactions himself
	SET_ASIDE,   # never tried in a long while; it may come back to him
}

## Guesses remembered as already tried, per slot.
const MAX_TRIED := 8


class Idea:
	extends RefCounted
	var definition_id
	## The thing that gave him the idea.
	var inspiration
	var status: int
	## Failed installs since one last stayed up.
	var failures: int = 0
	## Seconds since he had it or last tried something of it.
	var untried: float = 0.0
	## slot id -> the feature cue he thinks a part must show there
	var guesses: Dictionary = {}
	## slot id -> cues that did not work there, oldest first
	var tried: Dictionary = {}

	func _init(p_definition_id, p_inspiration, p_status: int = Status.HYPOTHESIS) -> void:
		assert(p_definition_id != null and p_inspiration != null, "A project idea requires a definition and what inspired it")
		assert(p_status >= 0 and p_status < Status.size(), "Invalid idea status")
		definition_id = p_definition_id
		inspiration = p_inspiration
		status = p_status


## Seconds before he can have another idea.
var wait: float = 0.0
var _ideas: Dictionary = {}
## Goal key -> [goal id, the thing he saw that may one day bring it to mind].
var _seeds: Dictionary = {}


func sow(definition_id, inspiration) -> bool:
	assert(definition_id != null and inspiration != null, "A seed requires a goal and what left it")
	if _seeds.has(definition_id.key()):
		return false
	_seeds[definition_id.key()] = [definition_id, inspiration]
	return true


## What left the seed of that goal, or null.
func seed_of(definition_id):
	return _seeds[definition_id.key()][1] if _seeds.has(definition_id.key()) else null


## [goal id, what left it], in the order he saw them.
func seeds() -> Array:
	return _seeds.values()


func take_seed(definition_id) -> void:
	_seeds.erase(definition_id.key())


func add(idea) -> bool:
	if _ideas.has(idea.definition_id.key()):
		return false
	_ideas[idea.definition_id.key()] = idea
	return true


func get_idea(definition_id):
	return _ideas.get(definition_id.key())


## The one he is still trying out, or null.
func open_idea():
	for idea in ideas():
		if idea.status == Status.HYPOTHESIS:
			return idea
	return null


## In stable order.
func ideas() -> Array:
	var keys: Array = _ideas.keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	return keys.map(func(key): return _ideas[key])


func snapshot_entries() -> Array:
	return ideas()
