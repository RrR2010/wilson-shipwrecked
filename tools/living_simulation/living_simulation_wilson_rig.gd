extends Node3D
## Optional private art asset. Navigation still owns the CharacterBody3D.

const MODEL_PATH := "res://assets/models/characters/wilson_animated.scn"
const TRIPO_VISUAL_HEIGHT := 0.972755
const DESIGN_HEIGHT := 1.73
const DEFAULT_WALK_RATE := 1.48
const START_SPEED := 0.17
const STOP_SPEED := 0.09
const CROSSFADE := 0.18

var _body: CharacterBody3D
var _visual: Node3D
var _art: Node3D
var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _right_hand := -1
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


func right_grip_position() -> Vector3:
	var hand := _skeleton.get_bone_global_pose(_right_hand)
	return _skeleton.global_transform * hand.origin
