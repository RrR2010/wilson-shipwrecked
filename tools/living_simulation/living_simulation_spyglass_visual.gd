extends Node3D
## One visual instance follows the existing World possession relation.

const CRATE := preload("res://assets/models/props/wreck_crate.scn")
const SPYGLASS := preload("res://assets/models/props/salvage_spyglass.scn")
const PICKUP_SECONDS := 0.27

var _home: Marker3D
var _carry: Marker3D
var _item: Node3D
var _flight: Tween
var _grip_offset := Vector3.ZERO
var _eyepiece_offset := Vector3.ZERO


func mount(wreck: Node3D, pickup_marker: Node3D, wilson_visual: Node3D) -> void:
	var crate := CRATE.instantiate() as Node3D
	crate.name = "WreckCrateVisual"
	wreck.add_child(crate)
	crate.global_position = pickup_marker.global_position + Vector3(-0.55, 0.0, 0.0)
	crate.rotation.y = deg_to_rad(-8.0)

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
	# The artist-authored anchor marks the center of the leather grip, not
	# the model's origin. Offsetting the model keeps the tube inside the hand.
	var grip := _item.find_child("ANCHOR_GRIP", true, false) as Node3D
	_grip_offset = _model_offset(grip)
	# Offset comes from the packed art, avoiding duplicate model dimensions.
	_eyepiece_offset = _model_offset(_item.find_child("Back lens", true, false) as Node3D)


func _model_offset(node: Node3D) -> Vector3:
	if node == null:
		return Vector3.ZERO
	var relative := node.transform
	var cursor := node.get_parent() as Node3D
	while cursor != null and cursor != _item:
		relative = cursor.transform * relative
		cursor = cursor.get_parent() as Node3D
	return relative.origin


func grip_offset() -> Vector3:
	return _grip_offset


func eyepiece_offset() -> Vector3:
	return _eyepiece_offset


func project_scope_pose(pose: Transform3D) -> void:
	_carry.global_transform = pose

func project_grip(grip: Transform3D) -> void:
	_carry.global_transform = Transform3D(grip.basis, grip.origin - grip.basis * _grip_offset)


func project_stowed(at: Vector3, facing: Basis) -> void:
	var angled := facing.orthonormalized() * Basis(Vector3.FORWARD, deg_to_rad(74.0))
	project_grip(Transform3D(angled, at))


func home_position() -> Vector3:
	return _home.to_global(_grip_offset)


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
