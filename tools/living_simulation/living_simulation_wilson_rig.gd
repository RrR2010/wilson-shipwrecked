extends Node3D
## Optional private art asset. Navigation still owns the CharacterBody3D.

const MODEL_PATH := "res://assets/models/characters/wilson_animated.scn"
const TRIPO_VISUAL_HEIGHT := 0.972755
const DESIGN_HEIGHT := 1.73
const DEFAULT_WALK_RATE := 1.48
const START_SPEED := 0.17
const STOP_SPEED := 0.09
const CROSSFADE := 0.18
const PALM_OFFSET := Vector3(0.052, 0.082, 0.020)
const TOOL_ANGLE := deg_to_rad(29.0)
const WINDUP := 2.16
const STRIKE := 2.64
const RECOVERY := 3.34
const MALLET_HEAD_OFFSET := 0.30
const SLEEP_POSE := 0.9
const STANDING_POSE := 6.10
# Eye position on the painted Wilson head, in unscaled bone-axis scene meters.
const PARCEL_PALM := Vector3(0.013, 0.115, 0.026)
const PARCEL_KNOT_HEIGHT := 0.115
const CHEST_BEND_START := 0.56
const CHEST_FULL_BEND := 1.43

const SCOPE_RIGHT_EYE := Vector3(-0.092, 0.251, 0.184)
const SCOPE_EYE_RELIEF := 0.052
const SCOPE_RIGHT_CONTACT := Vector3(-0.371, -0.070, 0.061)
const SCOPE_LEFT_CONTACT := Vector3(-0.271, -0.094, -0.066)
const SCOPE_RIGHT_PALM := Vector3(0.012, 0.140, 0.030)
const SCOPE_LEFT_PALM := Vector3(0.009, 0.163, 0.032)

var _body: CharacterBody3D
var _visual: Node3D
var _art: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _art_home := Vector3.ZERO
var _right_hand := -1
var _right_arm := -1
var _right_forearm := -1
var _right_fingers := -1
var _left_arm := -1
var _left_forearm := -1
var _left_hand := -1
var _head := -1
var _upper_legs: Array[int] = []
var _shins: Array[int] = []
var _feet: Array[int] = []
var _idle_callback_mode: int
var _mallet_pose := Transform3D.IDENTITY
var _scope_pose := Transform3D.IDENTITY
var _gesture_id: StringName = &""
var _observed_elapsed := -1.0
var _since_sample := 0.0
var _gesture_time := 0.0
var _commit_sample := -1.0
var _moving := false
var _facing := 0.0


func mount(visual: Node3D, body: CharacterBody3D) -> bool:
	if not ResourceLoader.exists(MODEL_PATH):
		return false
	var packed := load(MODEL_PATH) as PackedScene
	if packed == null:
		return false
	_visual = visual
	_body = body
	_art = packed.instantiate() as Node3D
	var nodes := _art.find_children("*", "AnimationPlayer", true, false)
	var bones := _art.find_children("*", "Skeleton3D", true, false)
	if nodes.size() != 1 or bones.size() != 1:
		_art.free()
		return false
	_anim = nodes[0] as AnimationPlayer
	_skeleton = bones[0] as Skeleton3D
	if not _anim.has_animation(&"idle") or not _anim.has_animation(&"walk"):
		_art.free()
		return false
	_right_hand = _skeleton.find_bone("mixamorig_RightHand")
	_right_arm = _skeleton.find_bone("mixamorig_RightArm")
	_right_forearm = _skeleton.find_bone("mixamorig_RightForeArm")
	_right_fingers = _skeleton.find_bone("mixamorig_RightHandIndex2")
	_left_arm = _skeleton.find_bone("mixamorig_LeftArm")
	_left_forearm = _skeleton.find_bone("mixamorig_LeftForeArm")
	_left_hand = _skeleton.find_bone("mixamorig_LeftHand")
	_head = _skeleton.find_bone("mixamorig_Head")
	for side in ["Right", "Left"]:
		_upper_legs.append(_skeleton.find_bone("mixamorig_" + side + "UpLeg"))
		_shins.append(_skeleton.find_bone("mixamorig_" + side + "Leg"))
		_feet.append(_skeleton.find_bone("mixamorig_" + side + "Foot"))
	_idle_callback_mode = _anim.callback_mode_process
	_art_home = _art.position
	_art.name = "AnimatedWilson"
	_art.scale *= DESIGN_HEIGHT / TRIPO_VISUAL_HEIGHT
	_visual.add_child(_art)
	for placeholder in ["Body", "Head", "ForwardMarker"]:
		var node := _visual.get_node_or_null(placeholder) as Node3D
		if node != null:
			node.hide()
	_facing = PI * 0.18
	_visual.rotation.y = _facing
	_anim.play(&"idle")
	_anim.advance(0.0)
	return true


func advance_pose(delta: float) -> void:
	if _anim == null:
		return
	if _gesture_id != &"":
		_art.position = _art_home
		_gesture_id = &""
		_moving = false
		_anim.callback_mode_process = _idle_callback_mode
		_anim.speed_scale = 1.0
		_anim.play(&"idle", CROSSFADE)
	var velocity := Vector2(_body.velocity.x, _body.velocity.z)
	var speed := velocity.length()
	var moving_now := speed > (STOP_SPEED if _moving else START_SPEED)
	if moving_now != _moving:
		_moving = moving_now
		_anim.play(&"walk" if _moving else &"idle", CROSSFADE)
	_anim.speed_scale = clampf(speed / DEFAULT_WALK_RATE, 0.65, 1.65) if _moving else 1.0
	if _moving:
		# The source art faces +Z; the turn is presentation-only.
		_facing = lerp_angle(_facing, atan2(velocity.x, velocity.y), 1.0 - exp(-13.0 * maxf(delta, 0.0)))
		_visual.rotation.y = _facing


func has_grip() -> bool:
	return _right_hand >= 0


func _wrist() -> Transform3D:
	var hand := _skeleton.global_transform * _skeleton.get_bone_global_pose(_right_hand)
	return hand.orthonormalized()


func right_grip_position() -> Vector3:
	return _wrist().origin


func spyglass_grip() -> Transform3D:
	var wrist := _wrist()
	return Transform3D(wrist.basis * Basis(Vector3.UP, TOOL_ANGLE), wrist * PALM_OFFSET)


## The simulation clock leads. Sample the clip at the corresponding pose; no
## animation signal or callback is allowed to modify the World.
func project_gesture(action: Dictionary, clip: StringName, target: Vector3, delta: float,
		contact_time := 0.0, end_time := 0.0, reach := false, start_time := 0.0) -> bool:
	if not _anim.has_animation(clip):
		return false
	var sample := _gesture_sample(action, clip, delta)
	var duration: float = action.duration
	var checkpoint: float = duration * float(action.commit_fraction)
	var end := minf(end_time, _anim.current_animation_length) if end_time > 0.0 else _anim.current_animation_length
	var direction := target - _body.global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.006:
		var angle := atan2(direction.x, direction.z)
		# The reach comes from Wilson's right, not straight down his centerline.
		angle += 0.45 if clip == &"forage_eat" else (0.18 if clip == &"pickup_waist" else (0.37 if clip == &"construct" else 0.0))
		_facing = lerp_angle(_facing, angle, 1.0 - exp(-19.0 * delta))
		_visual.rotation.y = _facing
	if contact_time > 0.0:
		if action.committed:
			# Render the exact grab pose when the authoritative checkpoint crosses.
			if _commit_sample < 0.0:
				_commit_sample = _observed_elapsed
			if _observed_elapsed == _commit_sample:
				sample = checkpoint + _since_sample
			_gesture_time = lerpf(contact_time, end, clampf(inverse_lerp(checkpoint, duration, sample), 0.0, 1.0))
		else:
			_gesture_time = lerpf(start_time, contact_time, clampf(sample / checkpoint, 0.0, 0.995))
	else:
		_gesture_time = end * clampf(sample / duration, 0.0, 1.0)
	_art.position = _art_home
	_anim.seek(_gesture_time, true, true)
	_skeleton.force_update_all_bone_transforms()
	if reach and has_grip() and _right_arm >= 0 and _right_forearm >= 0:
		var weight := smoothstep(contact_time - 0.48, contact_time - 0.06, _gesture_time)
		weight *= 1.0 - smoothstep(contact_time, contact_time + 0.22, _gesture_time)
		if weight > 0.0:
			var with_tool := clip == &"pickup_waist"
			var wrist := _wrist()
			var aim := target - wrist.basis * PALM_OFFSET if with_tool else target
			_aim_right_hand(aim, weight)
			if with_tool:
				# Let the reaching arm move, but preserve the authored palm
				# orientation so the grasp remains aligned with the prop.
				_set_wrist_orientation(wrist.basis)
			# Close small residual gaps when a berry hangs on the far side of
			# the shrub. This is visual weight shift, never actor movement.
			var remaining := target - (spyglass_grip().origin if with_tool else right_grip_position())
			if remaining.length() > 0.08:
				var lean := remaining.limit_length(0.22) * weight * smoothstep(0.08, 0.16, remaining.length())
				lean.y = clampf(lean.y, -0.06, 0.06)
				_art.position += _visual.global_basis.inverse() * lean
	return true


func _gesture_sample(action: Dictionary, clip: StringName, delta: float) -> float:
	if _gesture_id != action.id:
		_gesture_id = action.id
		_observed_elapsed = -1.0
		_commit_sample = -1.0
		_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		_anim.play(clip)
		_anim.speed_scale = 0.0
	var elapsed: float = action.elapsed
	if elapsed != _observed_elapsed:
		_observed_elapsed = elapsed
		_since_sample = 0.0
	else:
		_since_sample = minf(_since_sample + delta, 0.10)
	return elapsed + _since_sample


func project_construction(action: Dictionary, target: Vector3, delta: float) -> bool:
	if not has_grip() or not project_gesture(action, &"construct", target, delta, STRIKE, RECOVERY, false, WINDUP):
		return false
	var wrist := _wrist()
	var palm := wrist * PALM_OFFSET
	var contact := smoothstep(STRIKE - 0.19, STRIKE, _gesture_time) * (1.0 - smoothstep(STRIKE, STRIKE + 0.29, _gesture_time))
	# During the swing the mallet follows the hand; near impact turn its
	# head toward the workpiece and make a small final wrist adjustment.
	var default_axis := (wrist.basis.z * 0.88 - wrist.basis.y * 0.45).normalized()
	var desired_axis := (target - palm).normalized()
	var direction := default_axis.lerp(desired_axis, contact).normalized()
	if direction.is_zero_approx():
		direction = Vector3.UP
	if contact > 0.0 and _right_arm >= 0 and _right_forearm >= 0:
		_aim_right_hand(target - direction * MALLET_HEAD_OFFSET - wrist.basis * PALM_OFFSET, contact)
		_set_wrist_orientation(wrist.basis)
		palm = _wrist() * PALM_OFFSET
	var across := wrist.basis.x.slide(direction).normalized()
	if across.is_zero_approx():
		across = wrist.basis.z.slide(direction).normalized()
	_mallet_pose = Transform3D(Basis(across, direction, across.cross(direction)), palm)
	return true


## The telescope is still the existing carried item. Only the pose changes.
## Right hand controls the prop; the left follows the posed barrel, not a
## second copy or an independent track that could slide during the move.
func project_spyglass_scan(action: Dictionary, focus: Vector3, rest_grip: Vector3,
		eyepiece: Vector3, delta: float) -> bool:
	if mini(_head, mini(_right_hand, _left_hand)) < 0 or _body.global_position.distance_squared_to(focus) < 0.01:
		return false
	var duration := float(action.duration)
	if duration <= 0.0:
		return false
	var sample := _gesture_sample(action, &"idle", delta)
	var progress := clampf(sample / duration, 0.0, 1.0)
	var checkpoint := clampf(float(action.commit_fraction), 0.05, 0.95)
	# Establish the silhouette before the effect; only lower after the World
	# has committed it. Sampling follows pause/speed like the other gestures.
	var lifted_at := minf(0.42, checkpoint)
	var lift := smoothstep(0.0, lifted_at, progress)
	var lower_begin := clampf(maxf(0.72, checkpoint + 0.07), 0.72, 0.96)
	if bool(action.committed):
		lift *= 1.0 - smoothstep(lower_begin, 1.0, progress)
	var direction := focus - _body.global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.006:
		_facing = lerp_angle(_facing, atan2(direction.x, direction.z), 1.0 - exp(-19.0 * delta))
		_visual.rotation.y = _facing
	_art.position = _art_home
	_gesture_time = minf(0.57 + 0.33 * progress, _anim.current_animation_length)
	_anim.seek(_gesture_time, true, true)
	_skeleton.force_update_all_bone_transforms()

	var carry := spyglass_grip()
	if is_zero_approx(lift):
		_scope_pose = Transform3D(carry.basis, carry.origin - carry.basis * rest_grip)
		return true
	var eye := scope_eye()
	var view_axis := (focus - eye).normalized()
	if absf(view_axis.dot(Vector3.UP)) > 0.92:
		view_axis = _visual.global_basis.z.normalized()
	# One small search during the read, returning to the authored focus
	# at the effect checkpoint rather than aiming at empty scenery.
	var sweep_phase := clampf((progress - lifted_at) / maxf(0.001, checkpoint - lifted_at), 0.0, 1.0)
	view_axis = view_axis.rotated(Vector3.UP, sin(TAU * sweep_phase) * deg_to_rad(3.4))
	var up := Vector3.UP.slide(view_axis).normalized()
	var raised := Basis(view_axis, up, view_axis.cross(up)).orthonormalized()
	var scope_basis := carry.basis.slerp(raised, lift).orthonormalized()
	var raised_position := eye + view_axis * SCOPE_EYE_RELIEF - raised * eyepiece
	var contact := rest_grip.lerp(SCOPE_RIGHT_CONTACT, lift)
	var grip_world := carry.origin.lerp(raised_position + raised * SCOPE_RIGHT_CONTACT, lift)
	# Arc outward a little while the prop rotates, so the eyepiece doesn't
	# cut through the face on its way in or out.
	grip_world += view_axis * (sin(PI * lift) * 0.095)
	var right_fingers := (raised.y * 0.84 + raised.x * 0.52 - raised.z * 0.17).normalized()
	var right_palm_axis := (-raised.z * 0.86 + raised.x * 0.50).slide(right_fingers).normalized()
	var right_basis := _wrist().basis.slerp(Basis(right_palm_axis, right_fingers,
		right_palm_axis.cross(right_fingers)), lift).orthonormalized()
	var right_offset := PALM_OFFSET.lerp(SCOPE_RIGHT_PALM, lift)
	_aim_limb(_right_arm, _right_forearm, _right_hand,
		grip_world - right_basis * right_offset, 1.0, raised.z * 0.83 - raised.y * 0.55, lift)
	_set_hand_orientation(_right_hand, right_basis)
	_scope_pose = Transform3D(scope_basis, _wrist() * right_offset - scope_basis * contact)

	var support_world := _scope_pose * SCOPE_LEFT_CONTACT
	var left_fingers := (raised.y * 0.78 + raised.x * 0.49 + raised.z * 0.39).normalized()
	var left_palm_axis := (raised.z * 0.88 + raised.x * 0.47).slide(left_fingers).normalized()
	var left_basis := _bone_world(_left_hand).basis.slerp(Basis(left_palm_axis, left_fingers,
		left_palm_axis.cross(left_fingers)), lift).orthonormalized()
	var support := smoothstep(0.05, 0.94, lift)
	_aim_limb(_left_arm, _left_forearm, _left_hand,
		support_world - left_basis * SCOPE_LEFT_PALM, support, -raised.z * 0.72 - raised.y * 0.73, support)
	_set_hand_orientation(_left_hand, left_basis)
	return true


## Use just the planted-feet portion of the forage clip. The spine bends
## over the rim but the arm follows the latch or ration knot, not the clip's berry.
func project_chest_gesture(action: Dictionary, chest: Node3D, delta: float) -> bool:
	if not has_grip() or not _anim.has_animation(&"forage_eat"):
		return false
	var duration := float(action.duration)
	var checkpoint := duration * float(action.commit_fraction)
	var sample := _gesture_sample(action, &"forage_eat", delta)
	var approach := smoothstep(0.0, checkpoint, minf(sample, checkpoint))
	var recover := 0.0
	if bool(action.committed):
		if _commit_sample < 0.0:
			_commit_sample = _observed_elapsed
		var after := checkpoint + _since_sample if _observed_elapsed == _commit_sample else sample
		recover = smoothstep(checkpoint, duration, after)
	var reach := approach * (1.0 - recover)
	var opening: bool = action.kind == &"inspect_chest"
	var contact: Vector3 = chest.latch_position() if opening else chest.parcel_position() + Vector3.UP * PARCEL_KNOT_HEIGHT
	# World may admit the next action on the same step that opens the lid.
	# Carry the latch gesture into the beginning of the reach rather than
	# snapping back to idle while the lid is still in flight.
	var from_latch := 0.0
	if action.kind == &"withdraw_chest_item":
		from_latch = 1.0 - smoothstep(0.10, 0.87, float(chest.lid_progress()))

	# Face the chest itself, not a moving hinge or the decorative prop.
	var direction := chest.global_position - _body.global_position
	if Vector2(direction.x, direction.z).length_squared() > 0.006:
		_facing = lerp_angle(_facing, atan2(direction.x, direction.z) - 0.16, 1.0 - exp(-24.0 * delta))
		_visual.rotation.y = _facing
	_art.position = _art_home
	var bend := lerpf(reach, 0.72, from_latch)
	if opening:
		# A modest stoop to find the latch, followed by a separate peek over the rim.
		bend = 0.72 * reach
		if action.committed:
			bend = lerpf(bend, 0.80, sin(PI * recover))
	_gesture_time = lerpf(CHEST_BEND_START, CHEST_FULL_BEND, bend)
	_anim.seek(_gesture_time, true, true)
	_skeleton.force_update_all_bone_transforms()

	var weight := maxf(reach, from_latch)
	if opening and action.committed:
		# Follow the lid up through the first part of its travel, then let go.
		weight *= 1.0 - smoothstep(0.06, 0.47, recover)
	var forward := _visual.global_basis.z.normalized()
	var right := -_visual.global_basis.x.normalized()
	var fingers := (0.24 * forward - Vector3.UP).normalized()
	var palm_axis := (-right).slide(fingers).normalized()
	var hand_basis := _wrist().basis.slerp(Basis(palm_axis, fingers, palm_axis.cross(fingers)), weight).orthonormalized()
	var aim := (_wrist() * PARCEL_PALM).lerp(contact, weight)
	if not opening:
		# Clear the front plank on the way in and on the way out, without
		# moving the parcel in the chest before World transfers ownership.
		var above := contact + Vector3.UP * 0.38
		var idle := _wrist() * PARCEL_PALM
		aim = idle.lerp(above, smoothstep(0.0, 0.66, reach))
		aim.y += sin(PI * smoothstep(0.0, 0.47, reach)) * 0.16
		aim = aim.lerp(contact, smoothstep(0.69, 1.0, reach))
		if from_latch > 0.0:
			aim = aim.lerp(chest.latch_position(), from_latch)
	_aim_limb(_right_arm, _right_forearm, _right_hand,
		aim - hand_basis * PARCEL_PALM, 1.0, right + Vector3.UP * 0.12, 0.9 * weight)
	_set_wrist_orientation(hand_basis)
	return true


func chest_hand_contact() -> Vector3:
	return _wrist() * PARCEL_PALM


func ration_hand_pose() -> Transform3D:
	return Transform3D(_visual.global_basis.orthonormalized(), chest_hand_contact() - Vector3.UP * PARCEL_KNOT_HEIGHT)


func scope_pose() -> Transform3D:
	return _scope_pose


func scope_eye() -> Vector3:
	return _bone_world(_head) * SCOPE_RIGHT_EYE


func scope_support_palm() -> Vector3:
	return _bone_world(_left_hand) * SCOPE_LEFT_PALM


func _bone_world(bone: int) -> Transform3D:
	return (_skeleton.global_transform * _skeleton.get_bone_global_pose(bone)).orthonormalized()


func _pose_point(in_meters: Vector3) -> Vector3:
	return _art.global_position + _visual.global_basis.orthonormalized() * in_meters


func mallet_pose() -> Transform3D:
	return _mallet_pose


func project_rest(action: Dictionary, cot: Marker3D, delta: float) -> bool:
	if not _anim.has_animation(&"stand_up"):
		return false
	var sample := _gesture_sample(action, &"stand_up", delta)
	var progress := clampf(sample / float(action.duration), 0.0, 1.0)
	var tuck := 1.0
	if progress < 0.32:
		tuck = progress / 0.32
	elif progress > 0.70:
		tuck = (1.0 - progress) / 0.30
	_gesture_time = lerpf(STANDING_POSE, SLEEP_POSE, tuck)
	var cot_facing := cot.global_basis.z
	var angle := atan2(cot_facing.x, cot_facing.z)
	_facing = lerp_angle(_facing, angle, 1.0 - exp(-19.0 * delta))
	_visual.rotation.y = _facing
	_art.position = _art_home
	# The reverse clip's pelvis travels back naturally. This only fits its
	# origin to the cot as Wilson sits; his simulation body stays at arrival.
	var on_cot := 1.0 - smoothstep(2.7, 5.75, _gesture_time)
	var fit := cot.global_position - _body.global_position
	_art.position += _visual.global_basis.inverse() * fit * on_cot
	_anim.seek(_gesture_time, true, true)
	_skeleton.force_update_all_bone_transforms()
	var cozy := 1.0 - smoothstep(1.25, 2.7, _gesture_time)
	if cozy > 0.0:
		# The original clip starts with arms spread on the floor. Fold both
		# arms inside the cot instead of leaving the hands over the rails.
		_aim_limb(_right_arm, _right_forearm, _right_hand,
			_pose_point(Vector3(-0.20, 0.13, -0.43)), cozy)
		_aim_limb(_left_arm, _left_forearm, _left_hand,
			_pose_point(Vector3(0.18, 0.16, -0.54)), cozy)
		for side in range(_feet.size()):
			var x := -0.12 if side == 0 else 0.12
			_aim_limb(_upper_legs[side], _shins[side], _feet[side],
				_pose_point(Vector3(x, 0.073, 0.14)), 0.89 * cozy)
	return true


func sleep_bubble_position() -> Vector3:
	var head := _skeleton.find_bone("mixamorig_Head")
	var head_position := _skeleton.to_global(_skeleton.get_bone_global_pose(head).origin) if head >= 0 else _art.global_position
	return head_position + Vector3.UP * 0.78


func gesture_time() -> float:
	return _gesture_time


func fruit_grip_position(contact_time: float) -> Vector3:
	var wrist := right_grip_position()
	if _right_fingers < 0:
		return wrist
	var fingers := _skeleton.to_global(_skeleton.get_bone_global_pose(_right_fingers).origin)
	return wrist.lerp(fingers, 0.84 * smoothstep(contact_time, contact_time + 0.32, _gesture_time))


func belt_position() -> Vector3:
	return _visual.to_global(Vector3(0.28, 0.76, -0.07))


## A small two-bone reach adjustment, with the animated elbow as the bend
## reference. It cannot extend the arm beyond its measured bone lengths.
func _aim_right_hand(target: Vector3, weight: float) -> void:
	_aim_limb(_right_arm, _right_forearm, _right_hand, target, weight)


func _aim_limb(arm: int, forearm: int, hand: int, target: Vector3, weight: float,
		world_elbow_direction := Vector3.ZERO, elbow_weight := 0.0) -> void:
	if mini(arm, mini(forearm, hand)) < 0:
		return
	var shoulder := _skeleton.get_bone_global_pose(arm).origin
	var elbow := _skeleton.get_bone_global_pose(forearm).origin
	var wrist := _skeleton.get_bone_global_pose(hand).origin
	var destination := wrist.lerp(_skeleton.to_local(target), weight)
	var upper := shoulder.distance_to(elbow)
	var lower := elbow.distance_to(wrist)
	var axis := (destination - shoulder).normalized()
	if axis.is_zero_approx() or minf(upper, lower) < 0.001:
		return
	var distance := clampf(shoulder.distance_to(destination), absf(upper - lower) + 0.001, upper + lower - 0.001)
	var along := (upper * upper - lower * lower + distance * distance) / (2.0 * distance)
	var bend := (elbow - shoulder).slide(axis).normalized()
	if elbow_weight > 0.0:
		var hinted_bend := (_skeleton.global_basis.inverse() * world_elbow_direction).slide(axis).normalized()
		if not hinted_bend.is_zero_approx():
			bend = bend.lerp(hinted_bend, elbow_weight).normalized()
	if bend.is_zero_approx():
		bend = Vector3.UP.slide(axis).normalized()
	if bend.is_zero_approx():
		bend = Vector3.RIGHT.slide(axis).normalized()
	var desired_elbow := shoulder + axis * along + bend * sqrt(maxf(upper * upper - along * along, 0.0))
	_rotate_bone_toward(arm, elbow - shoulder, desired_elbow - shoulder)
	var moved_elbow := _skeleton.get_bone_global_pose(forearm).origin
	var moved_wrist := _skeleton.get_bone_global_pose(hand).origin
	_rotate_bone_toward(forearm, moved_wrist - moved_elbow, shoulder + axis * distance - moved_elbow)


func _rotate_bone_toward(bone: int, from: Vector3, to: Vector3) -> void:
	if from.is_zero_approx() or to.is_zero_approx():
		return
	var parent_rotation := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var turn := Quaternion(from.normalized(), to.normalized())
	var local_turn := parent_rotation.inverse() * turn * parent_rotation
	_skeleton.set_bone_pose_rotation(bone, (local_turn * _skeleton.get_bone_pose_rotation(bone)).normalized())
	_skeleton.force_update_all_bone_transforms()


func _set_wrist_orientation(world_basis: Basis) -> void:
	_set_hand_orientation(_right_hand, world_basis)


func _set_hand_orientation(bone: int, world_basis: Basis) -> void:
	var parent := _skeleton.get_bone_parent(bone)
	var parent_basis := (_skeleton.global_basis * _skeleton.get_bone_global_pose(parent).basis).orthonormalized()
	var local_basis := (parent_basis.inverse() * world_basis).orthonormalized()
	_skeleton.set_bone_pose_rotation(bone, local_basis.get_rotation_quaternion())
	_skeleton.force_update_all_bone_transforms()
