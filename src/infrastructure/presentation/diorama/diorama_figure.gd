class_name DioramaFigure
extends Node3D

## Wilson in simple solids until he has a model, moved by hand-written poses. It is
## shown what he does and never tells anyone when a movement ends.

const SKIN := Color("#D9A27A")
const HAIR := Color("#5A3B28")
const SHIRT := Color("#E9DFC7")
const TROUSERS := Color("#5B7A8C")
const STRIDE := 2.3
const TURN_EASE := 10.0
const POSE_EASE := 8.0

## name -> [lean, arms forward, arms aside, crouch, legs forward, head down], degrees
## and, for the crouch, metres.
const POSES := {
	&"stand": [0.0, 4.0, 6.0, 0.0, 0.0, 0.0],
	&"use": [22.0, 62.0, 4.0, 0.12, 0.0, 14.0],
	&"low": [40.0, 60.0, 8.0, 0.32, 38.0, 12.0],
	&"mouth": [6.0, 118.0, -14.0, 0.0, 0.0, 6.0],
	&"sit": [2.0, 24.0, 6.0, 0.42, 82.0, 0.0],
	&"lie": [-86.0, 10.0, 18.0, 0.66, 0.0, 0.0],
	&"arms_out": [-4.0, 10.0, 84.0, 0.0, 0.0, -8.0],
	# Something on his head: arms half out to catch it, or both hands up at it.
	&"balance": [0.0, 22.0, 52.0, 0.04, 6.0, 0.0],
	&"drape": [0.0, 152.0, 24.0, 0.0, 0.0, 6.0],
	&"lean_in": [30.0, 12.0, 10.0, 0.06, 0.0, 6.0],
	&"run": [14.0, 40.0, 14.0, 0.0, 0.0, 0.0],
	&"strike": [18.0, 100.0, 4.0, 0.08, 0.0, 10.0],
	&"look_far": [-3.0, 8.0, 10.0, 0.0, 0.0, -6.0],
	&"look_up": [-10.0, 6.0, 12.0, 0.0, 0.0, -34.0],
	&"look_down": [10.0, 10.0, 6.0, 0.02, 0.0, 26.0],
	&"look_around": [0.0, 6.0, 10.0, 0.0, 0.0, -2.0],
	&"startled": [-16.0, 74.0, 46.0, 0.05, 0.0, -10.0],
	&"cheer": [-6.0, 168.0, 18.0, 0.0, 0.0, -18.0],
	&"stamp": [16.0, -14.0, 40.0, 0.06, 0.0, 22.0],
	&"think": [4.0, 128.0, -22.0, 0.0, 0.0, 14.0],
	&"recoil": [-18.0, 96.0, 20.0, 0.14, 0.0, 4.0],
}
## Poses that go on moving: how far the arms swing, and how often a second.
const BEATS := {&"use": [14.0, 1.6], &"strike": [52.0, 1.5], &"arms_out": [10.0, 1.2], &"mouth": [8.0, 0.9], &"low": [16.0, 1.4], &"cheer": [22.0, 2.2], &"stamp": [16.0, 2.6], &"startled": [6.0, 5.0], &"balance": [9.0, 0.7], &"drape": [6.0, 1.1]}
## Poses in which his feet go up and down on the spot: how high, and how often a second.
const HOPS := {&"cheer": [0.16, 1.1], &"stamp": [0.05, 2.6]}
## How far the head turns from side to side, degrees, where it is not just idling.
const GLANCES := {&"look_around": 58.0, &"look_far": 22.0, &"look_down": 5.0, &"startled": 0.0, &"balance": 0.0, &"drape": 0.0}

## Where what he holds goes.
var hands: Array[Node3D] = [Node3D.new(), Node3D.new()]
## Where what he wears or balances goes: the top of his head. A model that takes the
## place of these solids offers the same node.
var head_top := Node3D.new()
var _body := Node3D.new()
var _head := Node3D.new()
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _now: Array = POSES[&"stand"].duplicate()
var _pose: StringName = &"stand"
var _facing := 0.0
var _gait := 0.0
## Times a foot has come down since it was made; for the ear.
var footfalls := 0
var _time := 0.0
var _walking := 0.0


func _init() -> void:
	add_child(_body)
	_body.position.y = 0.78
	_add(_body, _pill(0.21, 0.62), Vector3(0, 0.32, 0), SHIRT)
	_add(_body, _box(Vector3(0.34, 0.2, 0.24)), Vector3(0, 0.03, 0), TROUSERS)
	_head.position.y = 0.72
	_body.add_child(_head)
	_add(_head, _ball(0.2), Vector3(0, 0.14, 0), SKIN)
	_add(_head, _ball(0.21), Vector3(0, 0.2, -0.045), HAIR)
	_add(_head, _ball(0.12), Vector3(0, 0.02, 0.1), HAIR)
	_add(_head, _ball(0.045), Vector3(0, 0.12, 0.2), SKIN)
	head_top.position = Vector3(0, 0.4, -0.02)
	_head.add_child(head_top)
	for side in [-1.0, 1.0]:
		_add(_head, _ball(0.025), Vector3(side * 0.075, 0.18, 0.172), Color("#241B18"))
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.25, 0.55, 0)
		_body.add_child(arm)
		_add(arm, _pill(0.065, 0.34), Vector3(0, -0.14, 0), SHIRT)
		_add(arm, _pill(0.05, 0.3), Vector3(0, -0.4, 0), SKIN)
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.1, 0.02, 0)
		_body.add_child(leg)
		_add(leg, _pill(0.085, 0.46), Vector3(0, -0.2, 0), TROUSERS)
		_add(leg, _pill(0.06, 0.36), Vector3(0, -0.56, 0), SKIN)
		_add(leg, _box(Vector3(0.12, 0.07, 0.24)), Vector3(0, -0.745, 0.05), SKIN)
		_legs.append(leg)
	for index in 2:
		hands[index].position = Vector3(0, -0.56, 0.05)
		_arms[1 - index].add_child(hands[index])


## `heading` is where he turns to, or zero to stay; `speed` in metres a second as seen.
func show_as(pose: StringName, heading: Vector2, speed: float, delta: float) -> void:
	_pose = pose if POSES.has(pose) else &"use"
	_time += delta
	if heading.length_squared() > 0.0001:
		_facing = lerp_angle(_facing, atan2(heading.x, heading.y), 1.0 - exp(-TURN_EASE * delta))
	rotation.y = _facing
	_walking = move_toward(_walking, clampf(speed / 3.0, 0.0, 1.4), delta * 6.0)
	_gait += speed * delta * STRIDE
	if speed > 0.0 and delta > 0.0 and int(_gait / PI) != int((_gait - speed * delta * STRIDE) / PI):
		footfalls += 1
	var eased := 1.0 - exp(-POSE_EASE * delta)
	for index in _now.size():
		_now[index] = lerpf(_now[index], POSES[_pose][index], eased)
	var beat: Array = BEATS.get(_pose, [0.0, 0.0])
	var swing: float = beat[0] * sin(_time * TAU * beat[1])
	var step := sin(_gait) * 34.0 * _walking
	var lying := clampf(-_now[0] / 86.0, 0.0, 1.0)
	var hop: Array = HOPS.get(_pose, [0.0, 0.0])
	var glance: float = GLANCES.get(_pose, 12.0)
	_body.position = Vector3(0, absf(sin(_time * PI * hop[1])) * hop[0] + 0.78 - _now[3] + absf(cos(_gait)) * 0.05 * _walking + sin(_time * 1.9) * 0.008, 0)
	_body.rotation_degrees = Vector3(_now[0] + 6.0 * _walking, 0, sin(_gait) * 2.5 * _walking + (sin(_time * 4.4) * 3.0 if _pose == &"balance" else 0.0))
	_head.rotation_degrees = Vector3(_now[5] - _now[0] * 0.5 * (1.0 - lying), sin(_time * (2.0 if glance > 30.0 else 0.6)) * glance * (1.0 - _walking) * (1.0 - lying), 0)
	for index in 2:
		var side := -1.0 if index == 0 else 1.0
		_arms[index].rotation_degrees = Vector3(-_now[1] - swing + side * step * 0.8, 0, side * _now[2])
		# Legs keep under him when the body leans, unless he lies down.
		_legs[index].rotation_degrees = Vector3(-_now[4] - _now[0] * (1.0 - lying) - side * step, 0, side * 2.0)


func _add(parent: Node3D, mesh: Mesh, at: Vector3, tint: Color) -> void:
	var shown := MeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.roughness = 0.9
	shown.mesh = mesh
	shown.material_override = paint
	shown.position = at
	parent.add_child(shown)


static func _ball(radius: float) -> Mesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 14
	mesh.rings = 8
	return mesh


static func _pill(radius: float, height: float) -> Mesh:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = maxf(height, radius * 2.0)
	mesh.radial_segments = 12
	mesh.rings = 4
	return mesh


static func _box(extent: Vector3) -> Mesh:
	var mesh := BoxMesh.new()
	mesh.size = extent
	return mesh
