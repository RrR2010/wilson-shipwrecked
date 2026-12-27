class_name MotionPort
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

## Abstract movement execution boundary.
##
## The simulation requests/cancels semantic movement. Implementations own fine-grained
## engine progression and expose only semantic progress/outcomes back to simulation.

enum MotionStatus {
	IDLE,
	MOVING,
	ARRIVED,
	BLOCKED,
	ROUTE_INVALID,
	CANCELLED,
}

## Metres per second; the composition sets it where content says how fast he goes.
var speed := 3.0

func request_move(_actor_ref: RuntimeWorldRef, _target_ref: RuntimeWorldRef) -> bool:
	push_error("MotionPort.request_move() is abstract")
	return false

func cancel_move(_actor_ref: RuntimeWorldRef) -> void:
	push_error("MotionPort.cancel_move() is abstract")

func get_status(_actor_ref: RuntimeWorldRef) -> int:
	push_error("MotionPort.get_status() is abstract")
	return MotionStatus.IDLE

## Where the walker is (Vector2), or null for a port that follows no points.
func get_point(_actor_ref: RuntimeWorldRef):
	return null

func get_target(_actor_ref: RuntimeWorldRef) -> RuntimeWorldRef:
	push_error("MotionPort.get_target() is abstract")
	return null

## The walk under way, for a save: {status, target (RuntimeWorldRef or null),
## point (Vector2 or null)}, and for one that walks around things also {route
## (PackedVector2Array still ahead), goal (Vector2 or null)}. A port that a saved run
## goes through implements both.
func saved_state() -> Dictionary:
	push_error("MotionPort.saved_state() is abstract")
	return {"status": MotionStatus.IDLE, "target": null, "point": null}

func restore_state(_state: Dictionary) -> void:
	push_error("MotionPort.restore_state() is abstract")
