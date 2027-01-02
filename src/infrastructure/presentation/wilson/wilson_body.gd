class_name WilsonBody3D
extends RefCounted

## The skinned model and its clips, posed by hand: several clips may be weighted into
## one pose, so moods blend and nothing depends on a player running. Also turns the
## head and reaches with an arm over that pose.

## Every face shape key of the model: mouth, lids, gaze, brows, cheeks, nose and cartoon marks.
const FACE_SHAPES := ["mouth_open", "mouth_smile", "mouth_frown", "mouth_o", "mouth_wide", "mouth_press",
		"mouth_smirk_l", "mouth_smirk_r", "mouth_side", "tongue_out", "blink_l", "blink_r", "eye_wide", "eye_half",
		"eye_smile", "lid_angry", "lid_sad", "look_left", "look_right", "look_up", "look_down", "brow_knit",
		"brow_up_l", "brow_up_r", "cheek_puff", "nose_wrinkle", "tear", "sweat", "blush"]

var root: Node3D
var skeleton: Skeleton3D
## clip -> seconds.
var lengths: Dictionary = {}
var _clips: Dictionary = {}  # name -> {animation, rotations: {bone: track}, positions: {bone: track}}
var _body: MeshInstance3D
var _rotations: Array[Quaternion] = []
var _positions: Array[Vector3] = []


static func load_from(path: String):
	if not ResourceLoader.exists(path):
		return null
	var scene = load(path)
	if not scene is PackedScene:
		return null
	var made = new()
	if not made._take(scene.instantiate()):
		return null
	return made


func _take(model: Node3D) -> bool:
	root = model
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	var players := model.find_children("*", "AnimationPlayer", true, false)
	if skeletons.is_empty() or players.is_empty():
		model.free()
		return false
	skeleton = skeletons[0]
	var player: AnimationPlayer = players[0]
	for name in player.get_animation_list():
		var animation := player.get_animation(name)
		var held := {"animation": animation, "rotations": {}, "positions": {}}
		for track in animation.get_track_count():
			var bone := skeleton.find_bone(animation.track_get_path(track).get_concatenated_subnames())
			if bone < 0:
				continue
			match animation.track_get_type(track):
				Animation.TYPE_ROTATION_3D:
					held.rotations[bone] = track
				Animation.TYPE_POSITION_3D:
					held.positions[bone] = track
		_clips[String(name)] = held
		lengths[String(name)] = animation.length
	player.get_parent().remove_child(player)
	player.free()
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.find_blend_shape_by_name(&"mouth_open") >= 0:
			_body = mesh
	for bone in skeleton.get_bone_count():
		_rotations.append(skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
		_positions.append(skeleton.get_bone_rest(bone).origin)
	return true


func has(clip: String) -> bool:
	return _clips.has(clip)


## The pose of [[clip, seconds, weight]] mixed by weight: {rotations, positions}.
func sample(parts: Array) -> Dictionary:
	var rotations := _rotations.duplicate()
	var positions := _positions.duplicate()
	var total := 0.0
	for part in parts:
		if part[2] <= 0.0 or not _clips.has(part[0]):
			continue
		total += part[2]
		var share: float = part[2] / total
		var held: Dictionary = _clips[part[0]]
		var animation: Animation = held.animation
		for bone in rotations.size():
			var turned: Quaternion = _rotations[bone]
			if held.rotations.has(bone):
				turned = animation.rotation_track_interpolate(held.rotations[bone], part[1])
			rotations[bone] = turned if share >= 1.0 else rotations[bone].slerp(turned, share)
			var moved: Vector3 = _positions[bone]
			if held.positions.has(bone):
				moved = animation.position_track_interpolate(held.positions[bone], part[1])
			positions[bone] = positions[bone].lerp(moved, share)
	return {"rotations": rotations, "positions": positions}


static func blend(from: Dictionary, to: Dictionary, share: float) -> Dictionary:
	var rotations: Array[Quaternion] = []
	var positions: Array[Vector3] = []
	for bone in to.rotations.size():
		rotations.append(from.rotations[bone].slerp(to.rotations[bone], share))
		positions.append(from.positions[bone].lerp(to.positions[bone], share))
	return {"rotations": rotations, "positions": positions}


func apply(pose: Dictionary) -> void:
	for bone in skeleton.get_bone_count():
		skeleton.set_bone_pose_rotation(bone, pose.rotations[bone])
		skeleton.set_bone_pose_position(bone, pose.positions[bone])


## The bone in the skeleton's space, from the poses set, in or out of the tree.
func _global(bone: int) -> Transform3D:
	var at := skeleton.get_bone_pose(bone)
	var parent := skeleton.get_bone_parent(bone)
	while parent >= 0:
		at = skeleton.get_bone_pose(parent) * at
		parent = skeleton.get_bone_parent(parent)
	return at


## Where a bone is, in the space of the model's root.
func bone_at(name: String) -> Transform3D:
	var at := _global(skeleton.find_bone(name))
	var node: Node3D = skeleton
	while node != root:
		at = node.transform * at
		node = node.get_parent()
	return root.transform * at


## Turns a bone by `turn` given in the space of the skeleton.
func turn_bone(name: String, turn: Quaternion) -> void:
	var bone := skeleton.find_bone(name)
	if bone < 0:
		return
	var parent := skeleton.get_bone_parent(bone)
	var above := Quaternion.IDENTITY if parent < 0 else _global(parent).basis.get_rotation_quaternion()
	var now := _global(bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, above.inverse() * turn * now)


## Bends and aims an arm so that the point `held` (in the hand's space) goes `share` of
## the way to `target` (space of the model's root). A target out of reach is pointed at.
func reach(upper: String, lower: String, hand: String, held: Vector3, target: Vector3, share: float) -> void:
	var to_skeleton := bone_at(hand) * _global(skeleton.find_bone(hand)).affine_inverse()
	var aim := to_skeleton.affine_inverse() * target
	var a := _global(skeleton.find_bone(upper)).origin
	var b := _global(skeleton.find_bone(lower)).origin
	var c: Vector3 = _global(skeleton.find_bone(hand)) * held
	var first := a.distance_to(b)
	var second := b.distance_to(c)
	var far := clampf(a.distance_to(aim), absf(first - second) + 0.02, first + second - 0.005)
	var normal := (b - a).cross(c - b)
	normal = Vector3.RIGHT if normal.length() < 0.001 else normal.normalized()
	var has_now := (a - b).angle_to(c - b)
	var wants := acos(clampf((first * first + second * second - far * far) / (2.0 * first * second), -1.0, 1.0))
	turn_bone(lower, Quaternion(normal, (has_now - wants) * share))
	c = _global(skeleton.find_bone(hand)) * held
	if (c - a).length() > 0.001 and (aim - a).length() > 0.001:
		var full := Quaternion((c - a).normalized(), (aim - a).normalized())
		turn_bone(upper, Quaternion.IDENTITY.slerp(full, share))


## `values` has the shape keys, "brow_lift" (metres) and "brow_tilt" (degrees,
## positive raising the inner ends).
func show_face(values: Dictionary) -> void:
	if _body != null:
		for shape in FACE_SHAPES:
			var index := _body.find_blend_shape_by_name(shape)
			if index >= 0:
				_body.set_blend_shape_value(index, clampf(values.get(shape, 0.0), 0.0, 1.0))
	for side in [["LeftBrow", -1.0], ["RightBrow", 1.0]]:
		var bone := skeleton.find_bone(side[0])
		if bone < 0:
			continue
		var rest := skeleton.get_bone_rest(bone)
		skeleton.set_bone_pose_position(bone, rest.origin + Vector3(0, values.get("brow_lift", 0.0), 0))
		var tilt := Quaternion(Vector3.BACK, deg_to_rad(values.get("brow_tilt", 0.0)) * side[1])
		skeleton.set_bone_pose_rotation(bone, tilt * rest.basis.get_rotation_quaternion())


func shape(name: String) -> float:
	var index := -1 if _body == null else _body.find_blend_shape_by_name(name)
	return 0.0 if index < 0 else _body.get_blend_shape_value(index)
