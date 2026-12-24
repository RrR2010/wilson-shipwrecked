extends "res://src/application/simulation/motion_port.gd"

## Movement without a scene: a requested move arrives on the next tick.

var _status: int = MotionStatus.IDLE
var _target = null


func request_move(_actor, target_ref) -> bool:
	_target = target_ref
	_status = MotionStatus.MOVING
	return true


func cancel_move(_actor) -> void:
	_target = null
	_status = MotionStatus.CANCELLED


func get_status(_actor) -> int:
	return _status


func get_target(_actor):
	return _target


func tick() -> void:
	if _status == MotionStatus.MOVING:
		_status = MotionStatus.ARRIVED
