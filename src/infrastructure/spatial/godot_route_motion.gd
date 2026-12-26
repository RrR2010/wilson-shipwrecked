class_name GodotRouteMotion
extends "res://src/application/simulation/motion_port.gd"

## Wilson walking around obstacles, one step of the simulation per tick(), over the
## routes of a GodotWalkGround. The walk is worked out in simulation time and never
## read from a scene, so it is the same at any speed, with or without a picture; a
## scene draws `walked()`.
##
## A body stops short of what it walks to. It then reports the thing's own point, as
## the World needs to call it arrived, and keeps where the body stands for the next walk.

const STEP_SECONDS := preload("res://src/application/simulation/autonomy_composition.gd").STEP_SECONDS
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")

## Metres per second.
const WALK_SPEED := 3.0
## How far short of a thing he stops, and from how far he still reaches one that
## nobody can stand beside.
const STOP_SHORT := 0.6
const REACH := 4.0

var _world
var _entities
var _ground
## entity type id -> radius of what blocks the way.
var _solid: Dictionary
var _status: int = MotionStatus.IDLE
var _target = null
var _point = null
## Where the body stands, then the turns still ahead.
var _route := PackedVector2Array()
## The World point the route leads to.
var _goal = null
var _walked := PackedVector2Array()


func _init(world_query, entities, ground, solid: Dictionary) -> void:
	assert(world_query != null and entities != null and ground != null, "GodotRouteMotion requires the World and a ground")
	_world = world_query
	_entities = entities
	_ground = ground
	_solid = solid


func request_move(actor, target_ref) -> bool:
	var from = _world.get_runtime_point(actor)
	if from == null or _world.get_runtime_point(target_ref) == null:
		return false
	# Where he was left standing by the last walk, unless something else moved him.
	if _route.is_empty() or from != _point:
		_route = PackedVector2Array([from])
	_target = target_ref
	_goal = null
	_point = _route[0]
	_status = MotionStatus.MOVING
	return true


func cancel_move(_actor) -> void:
	_target = null
	_status = MotionStatus.CANCELLED


func get_status(_actor) -> int:
	return _status


func get_target(_actor):
	return _target


func get_point(_actor):
	return _point


## Where the body stands, or null before its first walk.
func body_point():
	return null if _route.is_empty() else _route[0]


## The turns of the last tick, from where the body stood to where it stands; one
## point or none when it did not walk.
func walked() -> PackedVector2Array:
	return _walked


func saved_state() -> Dictionary:
	return {"status": _status, "target": _target, "point": _point, "route": _route, "goal": _goal}


func restore_state(state: Dictionary) -> void:
	_status = state["status"]
	_target = state["target"]
	_point = state["point"]
	_route = state.get("route", PackedVector2Array())
	_goal = state.get("goal")
	_walked = PackedVector2Array()


func tick() -> void:
	_walked = PackedVector2Array()
	if _status != MotionStatus.MOVING:
		return
	var to = _world.get_runtime_point(_target)
	if to == null:
		_status = MotionStatus.ROUTE_INVALID
		return
	if to != _goal and not _lead_to(to):
		return
	_walked.append(_route[0])
	var left := WALK_SPEED * STEP_SECONDS
	while left > 0.0 and _route.size() > 1:
		var stretch := _route[0].distance_to(_route[1])
		if stretch > left:
			_route[0] = _route[0].move_toward(_route[1], left)
			left = 0.0
		else:
			_route.remove_at(0)
			left -= stretch
		_walked.append(_route[0])
	_point = _route[0]
	if _route.size() == 1:
		_point = to
		_status = MotionStatus.ARRIVED


## False when there is no way: then the walk is over.
func _lead_to(to: Vector2) -> bool:
	_settle_solids()
	_goal = to
	var way: PackedVector2Array = _ground.route(_route[0], to)
	if way.is_empty() or way[-1].distance_to(to) > REACH:
		_status = MotionStatus.ROUTE_INVALID if way.is_empty() else MotionStatus.BLOCKED
		return false
	# The route starts where one can stand; he may be a little off it.
	if way[0] != _route[0]:
		way.insert(0, _route[0])
	while way.size() > 1 and way[-1].distance_to(to) < STOP_SHORT:
		var before := way[-2]
		if before.distance_to(to) >= STOP_SHORT:
			way[-1] = to + (before - to).normalized() * STOP_SHORT
			break
		way.remove_at(way.size() - 1)
	_route = way
	return true


func _settle_solids() -> void:
	var solids: Array = []
	for entity in _entities.entities():
		if entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and entity.point != null and _solid.has(String(entity.type_id.value)):
			solids.append([entity.point, _solid[String(entity.type_id.value)]])
	_ground.set_solids(solids)
