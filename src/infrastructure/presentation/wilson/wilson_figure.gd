class_name WilsonFigure
extends Node3D

## Wilson as a skinned model. It offers what the diorama uses of a figure (`hands`,
## `head_top`, `footfalls`, `show_as`) and takes, besides, `cue` with the views it
## draws. It is shown what he does and never tells anyone when a movement ends.

const Body = preload("res://src/infrastructure/presentation/wilson/wilson_body.gd")
const Cues = preload("res://src/infrastructure/presentation/wilson/wilson_cues.gd")

const TURN_EASE := 10.0
const MOOD_EASE := 1.6
const FACE_EASE := 7.0
## Seconds either side of a contact over which the arm is led to the thing.
const REACH_SECONDS := 0.35
const HEAD_EYES := 1.45
## A blink: how long it takes, and the least and most seconds from one to the next.
const BLINK_SECONDS := 0.18
const BLINK_GAP := Vector2(2.0, 5.5)
## The lid shapes a blink takes over, so that they do not add up past a shut eye.
const LIDS := ["eye_wide", "eye_half", "eye_smile", "lid_angry", "lid_sad"]

## Where what he holds goes: the right hand, then the left.
var hands: Array[Node3D] = [Node3D.new(), Node3D.new()]
## Where what he wears or balances goes: the top of his head.
var head_top := Node3D.new()
## Times a foot has come down since it was made; for the ear.
var footfalls := 0
## What is shown: a key that changes when the movement does, and its weighted clips.
var playing := ""
var parts: Array = []
var body: Body
var cues: Cues

var _standing: Dictionary = {}
var _next: Dictionary = {}
var _shown := 0.0
## Where what he acts on is, or null.
var _target = null
var _facing := 0.0
var _gait := 0.0
var _clock := 0.0
## Seconds of the movement shown that is timed here and not by the simulation.
var _since := 0.0
## Plays of clips so far, which choose among the variations.
var _plays := 0
var _last_elapsed := 0.0
var _last_key := ""
var _mood := {"neutral": 1.0, "happy": 0.0, "low": 0.0}
var _face: Dictionary = {}
var _from: Dictionary = {}
var _pose: Dictionary = {}
var _fade := 1.0
var _look_at := Vector2.ZERO
## An act or a reaction still being finished: {entry, elapsed, duration, commit, key}.
var _tail: Dictionary = {}
## Per hand: the basis that makes a held thing stand upright when he stands still.
var _grips: Array = []
var _event_seconds := -1.0
var _blink_at := BLINK_GAP.x
var _blinks := 0


## Null when the model or the file is missing.
static func make(look_path: String):
	if not FileAccess.file_exists(look_path):
		return null
	var look = JSON.parse_string(FileAccess.get_file_as_string(look_path))
	if not look is Dictionary:
		return null
	var made_body = Body.load_from(look["model"])
	if made_body == null:
		return null
	var made = new()
	made._build(look, made_body)
	return made


func _build(look: Dictionary, made_body: Body) -> void:
	body = made_body
	cues = Cues.new(look)
	body.root.scale = Vector3.ONE * float(look["scale"])
	add_child(body.root)
	_pose = body.sample([[look["idle"]["neutral"], 0.0, 1.0]])
	body.apply(_pose)
	for name in ["RightHand", "LeftHand"]:
		var socket: Node3D = body.root.find_child("SOCKET_HAND_%s" % name.left(1), true, false)
		var held := socket.position if socket != null else Vector3.ZERO
		_grips.append({"bone": name, "at": held, "upright": body.bone_at(name).basis.orthonormalized().inverse()})
	for hand in hands:
		add_child(hand)
	add_child(head_top)
	_follow()


## `standing` is the view shown, `next` the one drawn towards, `shown` the seconds of
## the way between, `target` the point of what he acts on or null.
func cue(standing: Dictionary, next: Dictionary, shown: float, target = null) -> void:
	_standing = standing
	_next = next
	_shown = shown
	_target = target


## `heading` is where he turns to, or zero to stay; `speed` in metres a second as seen.
func show_as(pose: StringName, heading: Vector2, speed: float, delta: float) -> void:
	_clock += delta
	_since += delta
	if heading.length_squared() > 0.0001:
		_facing = lerp_angle(_facing, atan2(heading.x, heading.y), 1.0 - exp(-TURN_EASE * delta))
	rotation.y = _facing
	var wanted: Dictionary = cues.mood(_standing)
	for name in _mood:
		_mood[name] = lerpf(_mood[name], wanted[name], 1.0 - exp(-MOOD_EASE * delta))
	var act: Dictionary = {} if speed > 0.05 else Cues.act_at(_standing, _next, _shown)
	var now := _choose(pose, speed, delta, act)
	if now.key != playing:
		_from = _pose
		_fade = 0.0 if playing != "" else 1.0
		playing = now.key
		if now.has("fresh"):
			_since = 0.0
	# The same act begun again counts as another play of its clip.
	if now.get("elapsed", 0.0) < _last_elapsed or now.key != _last_key:
		_plays += 1
	_last_elapsed = now.get("elapsed", 0.0)
	_last_key = now.key
	parts = _parts(now, speed, delta)
	_fade = minf(1.0, _fade + delta / float(cues.look["fade_seconds"]))
	_pose = body.sample(parts)
	if _fade < 1.0 and not _from.is_empty():
		_pose = Body.blend(_from, _pose, smoothstep(0.0, 1.0, _fade))
	body.apply(_pose)
	_turn_head(pose, speed, act)
	_reach(now)
	_show_face(now, delta)
	_follow()


## {key, entry, ...}: walking, else the act, else a reaction, else the pose's clips,
## else what he was finishing, else standing about.
func _choose(pose: StringName, speed: float, delta: float, act: Dictionary) -> Dictionary:
	var look: Dictionary = cues.look
	if speed > 0.05:
		_tail = {}
		var way := "carry" if cues.carrying(_standing) else ("run" if cues.urgent(_standing) else String(look["gait"]["calm"]))
		return {"key": "gait:%s" % way, "way": way}
	if not act.is_empty():
		var entry: Dictionary = cues.of_act(act.act)
		var held := {
			"key": "act:%s:%s" % [act.act, act.get("target", "")], "entry": entry,
			"elapsed": act.elapsed, "duration": act.get("duration", 0.0), "commit": act.get("commit", 0.0),
		}
		_tail = held.duplicate() if not (entry.has("chain") or entry.get("cycle", false)) else {}
		return held
	var moment: Dictionary = _standing.get("moment", {})
	var reaction = look["moments"].get(moment.get("kind", ""))
	for event in _standing.get("events", []):
		if (event.own or event.get("upon_him", false)) and look["events"].has(event.event) and _standing.seconds != _event_seconds:
			_event_seconds = _standing.seconds
			_tail = {"key": "event:%s:%s" % [event.event, _event_seconds], "entry": look["events"][event.event], "elapsed": 0.0, "duration": 0.0, "commit": 0.0, "first": true}
	# What befell him is seen before what he makes of it.
	if reaction != null and not _tail.get("first", false):
		var key := "moment:%s:%s" % [moment.kind, moment.get("target", "")]
		var elapsed := _since if playing == key else 0.0
		return {"key": key, "entry": reaction, "elapsed": elapsed, "duration": 0.0, "fresh": true}
	if not _tail.is_empty():
		_tail.elapsed += delta
		var whole: float = _tail.duration if _tail.duration > 0.0 else body.lengths[_tail.entry.clip]
		if _tail.elapsed < whole:
			return _tail
		_tail = {}
		if reaction != null:
			return _choose(pose, speed, 0.0, act)
	var posed = look["poses"].get(String(pose))
	if posed != null:
		var key := "pose:%s" % pose
		var elapsed := _since if playing == key else 0.0
		return {"key": key, "entry": posed, "elapsed": elapsed, "duration": 0.0, "fresh": true}
	return {"key": "idle"}


func _parts(now: Dictionary, speed: float, delta: float) -> Array:
	var look: Dictionary = cues.look
	if now.has("way"):
		var gait: Dictionary = look["gait"]
		var clips: Array = []
		if now.way == "walk":
			for name in _mood:
				clips.append([gait["walk"][name], _mood[name]])
		else:
			clips.append([gait[now.way], 1.0])
		var pace := float(gait["run_speed" if now.way == "run" else "walk_speed"])
		# The clips are played at the rate that keeps the feet where they are put.
		var length: float = body.lengths[clips[0][0]]
		var before := _gait
		_gait += speed * delta / (pace * length)
		if int(_gait * 2.0) != int(before * 2.0):
			footfalls += 1
		var cycle := fposmod(_gait, 1.0)
		return clips.map(func(clip): return [clip[0], cycle * body.lengths[clip[0]], clip[1]])
	if now.has("entry"):
		var found: Array = Cues.clip_at(now.entry, body.lengths, now.elapsed, now.get("duration", 0.0), now.get("commit", 0.0))
		return [[cues.varied(found[0], _plays + found[2]), found[1], 1.0]]
	var result: Array = []
	for name in _mood:
		var clip: String = look["idle"][name]
		var length: float = body.lengths[clip]
		result.append([cues.varied(clip, int(_clock / length)), fposmod(_clock, length), _mood[name]])
	return result


## Where the pose says to look, and down to what he acts on.
func _turn_head(pose: StringName, speed: float, act: Dictionary) -> void:
	var rule: Dictionary = cues.look["head"].get(String(pose), {})
	var pitch: float = rule.get("pitch", 0.0)
	var yaw: float = sin(_clock * 1.3) * float(rule.get("sweep", 0.0))
	var aim := Vector2.ZERO
	if _target != null and speed <= 0.05 and not act.is_empty():
		var local: Vector3 = to_local(_target) if is_inside_tree() else transform.affine_inverse() * _target
		var flat := Vector2(local.x, local.z).length()
		if flat > 0.15 and flat < 8.0:
			aim = Vector2(clampf(rad_to_deg(atan2(local.x, local.z)), -45.0, 45.0),
					clampf(rad_to_deg(atan2(HEAD_EYES - local.y, flat)) * 0.45, -20.0, 30.0))
	_look_at = _look_at.lerp(aim, 0.2)
	pitch += _look_at.y
	yaw += _look_at.x
	if absf(pitch) > 0.1 or absf(yaw) > 0.1:
		body.turn_bone("Head", Quaternion(Vector3.UP, deg_to_rad(yaw)) * Quaternion(Vector3.RIGHT, deg_to_rad(pitch)))


## Leads the right hand to what he acts on, around the contact of the clip.
func _reach(now: Dictionary) -> void:
	if _target == null or not now.has("entry") or not now.entry.get("reach", false) or parts.is_empty():
		return
	var share := 1.0 - absf(parts[0][1] - float(now.entry["contact"])) / REACH_SECONDS
	if share <= 0.0:
		return
	var local: Vector3 = to_local(_target) if is_inside_tree() else transform.affine_inverse() * _target
	# Only what is in front of him and near; else the clip is left as it is.
	if local.z <= 0.0 or Vector2(local.x, local.z).length() > 1.1:
		return
	body.reach("RightArm", "RightForeArm", "RightHand", _grips[0].at, local, smoothstep(0.0, 1.0, share) * 0.85)


func _show_face(now: Dictionary, delta: float) -> void:
	var moment: String = now.key.get_slice(":", 1) if now.key.begins_with("moment:") else ""
	var clip: String = parts[0][0] if parts.size() == 1 else ""
	var wanted: Dictionary = cues.face(_standing, moment, now.get("entry", {}), clip).duplicate()
	if now.key == "idle":
		var passing := cues.flourish(_standing, "happy" if _mood.happy > 0.5 else "neutral", _clock)
		if not passing.is_empty():
			wanted = passing.duplicate()
	if now.has("entry"):
		var entry: Dictionary = now.entry
		for shape in Body.FACE_SHAPES:
			if entry.has(shape) and now.elapsed > 0.0:
				wanted[shape] = maxf(wanted.get(shape, 0.0), float(entry[shape]))
		if entry.get("talks", false):
			wanted["mouth_open"] = 0.2 + 0.5 * absf(sin(_clock * 9.0))
	var eased := 1.0 - exp(-FACE_EASE * delta)
	for key in Body.FACE_SHAPES + ["brow_lift", "brow_tilt"]:
		_face[key] = lerpf(_face.get(key, 0.0), wanted.get(key, 0.0), eased)
	body.show_face(_blinked(_face))


## `face` with the eyelids of a blink over it, when one is under way.
func _blinked(face: Dictionary) -> Dictionary:
	var into := _clock - _blink_at
	if into < 0.0:
		return face
	if into >= BLINK_SECONDS:
		_blinks += 1
		_blink_at = _clock + lerpf(BLINK_GAP.x, BLINK_GAP.y, posmod(hash(_blinks), 1000) / 1000.0)
		return face
	var shut := sin(PI * into / BLINK_SECONDS)
	var result := face.duplicate()
	for key in LIDS:
		result[key] = result.get(key, 0.0) * (1.0 - shut)
	for key in ["blink_l", "blink_r"]:
		result[key] = maxf(result.get(key, 0.0), shut)
	return result


## Puts the holders of things where the hands and the head are.
func _follow() -> void:
	for index in 2:
		var bone: Transform3D = body.bone_at(_grips[index].bone)
		var turned: Basis = bone.basis.orthonormalized() * _grips[index].upright
		hands[index].transform = Transform3D(turned, bone * _grips[index].at)
	var head := body.bone_at("Head")
	var above: float = float(cues.look["head_top"]) - body.skeleton.get_bone_global_rest(body.skeleton.find_bone("Head")).origin.y
	head_top.transform = Transform3D(head.basis.orthonormalized(), head.origin + head.basis.orthonormalized() * Vector3(0, above, 0))
