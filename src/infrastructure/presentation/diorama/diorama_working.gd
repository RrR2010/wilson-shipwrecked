class_name DioramaWorking
extends RefCounted

## Moving parts that do something: a lid that opens, a canopy that unfolds, a handle
## that swings, a sling that gives under weight. The model says how each joint moves
## (glTF extras of its sockets: "motion" and limits); this file only says when. Only for
## the eye: nothing here changes what the simulation holds.
##
## Example:
##   var works := DioramaWorking.new(node.get_meta("joints"), node)
##   works.drive(true, "look_into", &"lean_in", false, false, false, false)
##   works.advance(delta)

const Rig = preload("res://src/infrastructure/presentation/diorama/diorama_rig.gd")

## Acts of Wilson on a thing that open it while they last.
const OPENS: Array[String] = ["look_into", "take", "shake"]
## Poses that put his weight on a thing.
const LOADS: Array[StringName] = [&"sit", &"lie"]
const MOTIONS: Array[String] = ["hinge", "fold", "swing", "sag"]
## The spring that opens and sags, a little under damped so that it settles with a bounce.
const STIFFNESS := 40.0
const DAMPING := 8.0
const SWING_HZ := 1.5
const SWING_FADE := 1.2

## Where each level is wanted and where it is, 0 to 1.
var want := {"open": 0.0, "sag": 0.0}
var now := {"open": 0.0, "sag": 0.0}
## How hard a handle or a sling is swinging, 0 to 1.
var energy := 0.0

var _root: Node3D
var _joints: Array[Dictionary] = []
var _speed := {"open": 0.0, "sag": 0.0}
var _time := 0.0
var _opens_in_rain := false


## `joints` as DioramaLook keeps them for a rigged thing; `root` is the thing's node.
func _init(joints: Dictionary, root: Node3D) -> void:
	_root = root
	for name in joints:
		var joint: Dictionary = joints[name]
		if MOTIONS.has(joint.extras.get("motion", "")):
			_joints.append({"node": joint.node, "rest": joint.node.transform, "extras": joint.extras})
			_opens_in_rain = _opens_in_rain or bool(joint.extras.get("rain_opens", false))
	_apply()


## Sets what is wanted from what goes on around the thing at this moment.
func drive(aimed_at: bool, act: String, pose: StringName, in_hand: bool, walking: bool, raining: bool, jolted: bool) -> void:
	want.open = 1.0 if (aimed_at and OPENS.has(act)) or (_opens_in_rain and raining and in_hand) else 0.0
	var loaded := aimed_at and LOADS.has(pose)
	# Getting on a sling also sets it rocking.
	var sat_down: bool = loaded and want.sag == 0.0 and bears()
	want.sag = 1.0 if loaded else 0.0
	if (in_hand and walking) or jolted or sat_down:
		energy = 1.0


func advance(delta: float) -> void:
	# Small fixed steps, so that a fast run does not make the spring blow up.
	var steps := clampi(ceili(delta * 60.0), 1, 30)
	var step := minf(delta, 0.5) / steps
	for _i in steps:
		for key in now:
			_speed[key] += ((want[key] - now[key]) * STIFFNESS - _speed[key] * DAMPING) * step
			now[key] += _speed[key] * step
	_time += delta
	energy *= exp(-SWING_FADE * delta)
	_apply()


## Whether it gives under weight.
func bears() -> bool:
	return _joints.any(func(joint: Dictionary) -> bool: return joint.extras.motion == "sag")


## How far a seat `height` above the thing's foot has gone down.
func seat_drop(height: float) -> float:
	for joint in _joints:
		if joint.extras.motion != "sag":
			continue
		var at: Transform3D = joint.rest
		var up: Node = joint.node.get_parent()
		while up != _root:
			at = (up as Node3D).transform * at
			up = up.get_parent()
		return (at.origin.y - height) * (lerpf(1.0, float(joint.extras.get("max_scale", 1.0)), now.sag) - 1.0)
	return 0.0


func _apply() -> void:
	for joint in _joints:
		var extras: Dictionary = joint.extras
		var rest: Transform3D = joint.rest
		var turned := rest.basis
		var at := rest.origin
		var axis: Vector3 = Rig.AXES[extras.get("axis", "x")]
		match extras.motion:
			"hinge":
				var degrees := lerpf(float(extras.get("min_deg", 0.0)), float(extras.get("max_deg", 90.0)), clampf(now.open, 0.0, 1.0))
				turned *= Basis(axis, deg_to_rad(degrees))
			"fold":
				# Folded is the rest pose turned by "from_deg", narrowed by "squeeze" and raised by "from_lift".
				var shut := 1.0 - clampf(now.open, 0.0, 1.08)
				turned *= Basis(axis, deg_to_rad(float(extras.get("from_deg", 0.0)) * shut))
				turned *= Basis.from_scale(Vector3(lerpf(1.0, float(extras.get("squeeze", 1.0)), shut), 1.0, 1.0))
				at.y += float(extras.get("from_lift", 0.0)) * shut
			"swing":
				turned *= Basis(axis, deg_to_rad(float(extras.get("max_deg", 20.0)) * energy * sin(_time * TAU * SWING_HZ)))
			"sag":
				turned *= Basis.from_scale(Vector3(1.0, lerpf(1.0, float(extras.get("max_scale", 1.0)), now.sag), 1.0))
		(joint.node as Node3D).transform = Transform3D(turned, at)
