extends Node3D
## One visual instance follows the existing World possession relation.

const CRATE := preload("res://assets/models/props/wreck_crate.scn")
const SPYGLASS := preload("res://assets/models/props/salvage_spyglass.scn")
const PICKUP_SECONDS := 0.27

var _home: Marker3D
var _carry: Marker3D
var _item: Node3D
var _flight: Tween


func mount(wreck: Node3D, pickup_marker: Node3D, wilson_visual: Node3D) -> void:
	var crate := CRATE.instantiate() as Node3D
	crate.name = "WreckCrateVisual"
	crate.position = Vector3(0.95, 0.0, 0.0)
	wreck.add_child(crate)

	_home = Marker3D.new()
	_home.name = "SpyglassRestAnchor"
	_home.position = Vector3(0.0, 0.716, 0.0)
	_home.rotation_degrees.y = -16.0
	pickup_marker.add_child(_home)

	_carry = Marker3D.new()
	_carry.name = "SpyglassCarryAnchor"
	# The current calibration Wilson has no hand rig. Keep the prop in the
	# silhouette beside him, on the same visual root as his body and poses.
	_carry.position = Vector3(0.39, 0.94, 0.30)
	_carry.rotation_degrees = Vector3(0.0, -13.0, 31.0)
	wilson_visual.add_child(_carry)

	_item = SPYGLASS.instantiate() as Node3D
	_item.name = "SpyglassModel"


func project_grip(grip_position: Vector3) -> void:
	# The marker keeps its authored orientation; only its position tracks the hand.
	_carry.global_position = grip_position


func home_position() -> Vector3:
	return _home.global_position


func project_possession(is_held: bool, animated_contact := false) -> void:
	var target := _carry if is_held else _home
	var current := _item.get_parent()
	if current == target:
		return
	if _flight != null:
		_flight.kill()
		_flight = null
	if current == null:
		target.add_child(_item)
		_item.transform = Transform3D.IDENTITY
		return
	_item.reparent(target, true)
	if not is_held or animated_contact:
		_item.transform = Transform3D.IDENTITY
		return
	# Only the visible motion is eased. The World has already committed pickup.
	_flight = _item.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flight.tween_property(_item, "transform", Transform3D.IDENTITY, PICKUP_SECONDS)
