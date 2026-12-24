class_name ActivityStep
extends RefCounted

## One immutable step of an activity. MOVE goes to a participant; FETCH goes to it
## and runs an authored action on it alone; ACT goes to `role` (or stays when empty)
## and runs an action with every participant. Which action and which participant
## are data; the executor knows only the three kinds.

enum Kind { MOVE, FETCH, ACT }

## Up to three fetches and then the act.
const MAX_STEPS := 4
const DEFAULT_TIME_LIMIT := 60.0

var kind: int
## Role of the activity's participant to move to; empty means no movement.
var role_name: StringName
## Authored ActionResolutionDefinition; empty for MOVE.
var resolution_id: StringName
## Seconds allowed to travel and start; a running action is bounded by its duration.
var time_limit: float


func _init(p_kind: int, p_role_name: StringName, p_resolution_id: StringName, p_time_limit: float) -> void:
	assert(p_kind >= 0 and p_kind < Kind.size(), "Invalid ActivityStep kind")
	assert(p_kind == Kind.ACT or p_role_name != &"", "MOVE and FETCH require a participant role")
	assert((p_kind == Kind.MOVE) == (p_resolution_id == &""), "Only MOVE has no resolution")
	assert(is_finite(p_time_limit) and p_time_limit > 0.0, "Step time limit must be finite and positive")
	kind = p_kind
	role_name = p_role_name
	resolution_id = p_resolution_id
	time_limit = p_time_limit


static func move(p_role_name: StringName, p_time_limit: float = DEFAULT_TIME_LIMIT):
	return new(Kind.MOVE, p_role_name, &"", p_time_limit)


static func fetch(p_role_name: StringName, p_resolution_id: StringName, p_time_limit: float = DEFAULT_TIME_LIMIT):
	return new(Kind.FETCH, p_role_name, p_resolution_id, p_time_limit)


static func act(p_resolution_id: StringName, p_role_name: StringName = &"", p_time_limit: float = DEFAULT_TIME_LIMIT):
	return new(Kind.ACT, p_role_name, p_resolution_id, p_time_limit)
