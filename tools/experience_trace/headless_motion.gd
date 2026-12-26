extends "res://src/application/simulation/motion_port.gd"

## Movement without a scene. Where the World gives points, the walker goes straight
## toward the target at walking speed, one step of the simulation per tick;
## otherwise a requested move arrives on the next tick.

const STEP_SECONDS := preload("res://src/application/simulation/autonomy_composition.gd").STEP_SECONDS
## Metres per second, the speed the living scene's motion adapter binds by default.
const WALK_SPEED := 3.0

## WorldQuery, read only; null moves without points.
var _world
var _status: int = MotionStatus.IDLE
var _target = null
var _point = null


func _init(world_query = null) -> void:
	_world = world_query


func request_move(actor, target_ref) -> bool:
	_target = target_ref
	_point = null if _world == null else _world.get_runtime_point(actor)
	_status = MotionStatus.MOVING
	return true


func cancel_move(_actor) -> void:
	_target = null
	_point = null
	_status = MotionStatus.CANCELLED


func get_status(_actor) -> int:
	return _status


func get_target(_actor):
	return _target


func get_point(_actor):
	return _point


func saved_state() -> Dictionary:
	return {"status": _status, "target": _target, "point": _point}


func restore_state(state: Dictionary) -> void:
	_status = state["status"]
	_target = state["target"]
	_point = state["point"]


func tick() -> void:
	if _status != MotionStatus.MOVING:
		return
	var destination = null if _point == null else _world.get_runtime_point(_target)
	if destination != null:
		_point = _point.move_toward(destination, WALK_SPEED * STEP_SECONDS)
		if _point != destination:
			return
	_status = MotionStatus.ARRIVED
