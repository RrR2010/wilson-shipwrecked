class_name StimulusStore
extends "res://src/domain/core/state_owner.gd"

## The part of the interaction rules that is still to happen: stimuli waiting for
## their step, and the time and weather each group of things has yet to be told of.
## It is World state and is saved, so that a load in the middle of a chain goes on.

## Slow changes reach a thing once in this many steps, a group at each.
const SLOW_GROUPS := 10

## Steps taken, which says whose turn it is and keys the draws.
var turn := 0
## First to arrive first: [{stimulus, strength, source: ref or null, target: ref}].
var _waiting: Array = []
## When each rare result last came about, and any that cost him something, in seconds
## lived (RareLuck).
var came: Dictionary = {}
var costly_at = null
## Group -> {elapsed: seconds, doses: {stimulus id: strength times seconds}}.
var _owed: Array = []


func _init() -> void:
	for index in SLOW_GROUPS:
		_owed.append({"elapsed": 0.0, "doses": {}})


func wait(stimulus: Dictionary) -> void:
	assert(stimulus.target != null and is_finite(stimulus.strength), "StimulusStore requires a target and a finite strength")
	_waiting.append(stimulus)


func take_waiting(limit: int) -> Array:
	var taken: Array = _waiting.slice(0, limit)
	_waiting = _waiting.slice(limit)
	return taken


## Time that passed for everything, with how strong each exposure was.
func add_time(elapsed: float, strengths: Dictionary) -> void:
	for group in _owed:
		group.elapsed += elapsed
		for stimulus_id in strengths:
			group.doses[stimulus_id] = group.doses.get(stimulus_id, 0.0) + strengths[stimulus_id] * elapsed


func take_time(group_index: int) -> Dictionary:
	var taken: Dictionary = _owed[group_index]
	_owed[group_index] = {"elapsed": 0.0, "doses": {}}
	return taken


func snapshot_entries() -> Dictionary:
	return {"turn": turn, "waiting": _waiting.duplicate(), "owed": _owed.duplicate(true), "came": came.duplicate(), "costly_at": costly_at}


## Only for a restore; `owed` holds a record per group, or none at all.
func restore(p_turn: int, waiting: Array, owed: Array) -> void:
	turn = p_turn
	_waiting = waiting.duplicate()
	if not owed.is_empty():
		assert(owed.size() == SLOW_GROUPS, "StimulusStore requires every group")
		_owed = owed.duplicate(true)
