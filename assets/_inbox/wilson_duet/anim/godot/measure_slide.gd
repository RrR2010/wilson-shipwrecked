extends SceneTree
## Foot slide measurement of Wilson's clips, run inside a throwaway Godot project that imported the GLB.
## Gaits are moved forward at their speed; every other clip is played in place, where a planted sole must not move.
##
## Setup and run (from an empty folder):
##   copy wilson_anim.glb and this file there, create an empty project.godot, then
##   godot --headless --path . --import
##   godot --headless --path . --script measure_slide.gd
##
## Step by step: instance the imported scene, play each gait with its AnimationPlayer, skin the sole vertices on the
## CPU from the Skeleton3D poses (what the GPU would draw), move them forward at the clip speed and measure how far
## a vertex travels horizontally while it touches the ground. A perfectly planted foot travels 0.

## Clip name -> travel speed in m/s (the brief's values).
const SPEEDS: Dictionary[String, float] = {
	"walk_neutral": 1.5, "walk_happy": 1.5, "walk_low": 1.5, "walk_carry": 1.5, "run": 3.0,
}
## A sole vertex touches the ground below this height (metres).
const CONTACT: float = 0.006
## Samples per second, four times the key rate, so interpolation between keys is measured too.
const RATE: float = 120.0

var _skeleton: Skeleton3D
var _player: AnimationPlayer
## Sole vertices: {foot: int, rest: Vector3, binds: Array[Array]} with [bone index, bind pose, weight].
var _soles: Array[Dictionary] = []


func _initialize() -> void:
	_run.call_deferred()


## Instance the model, collect the sole vertices, then measure every gait.
func _run() -> void:
	var scene: Node = (load("res://wilson_anim.glb") as PackedScene).instantiate()
	root.add_child(scene)
	await process_frame
	_skeleton = scene.find_children("*", "Skeleton3D", true, false)[0]
	_player = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var names: PackedStringArray = _player.get_animation_list()
	print("Godot ", Engine.get_version_info()["string"], " | bones ", _skeleton.get_bone_count(), " | clips ", names.size())
	for clip: String in names:
		print("CLIP %s %.3f s" % [clip, _player.get_animation(clip).length])
	_collect_soles(scene)
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		for i: int in instance.get_blend_shape_count():
			print("blend shape %s default %.1f" % [instance.mesh.get_blend_shape_name(i), instance.get_blend_shape_value(i)])
	print("sole vertices: ", _soles.size())
	for clip: String in SPEEDS:
		_measure(clip, SPEEDS[clip])
	for clip: String in names:
		if not SPEEDS.has(clip) and clip != "RESET":
			_measure(clip, 0.0)
	quit()


## Keep the vertices that lie flat on the ground in the rest pose (both soles).
func _collect_soles(scene: Node) -> void:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var instance: MeshInstance3D = node
		if instance.name != "body":
			continue
		var skin: Skin = instance.skin
		for surface: int in instance.mesh.get_surface_count():
			var arrays: Array = instance.mesh.surface_get_arrays(surface)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / verts.size()
			for i: int in verts.size():
				if verts[i].y > 0.002:
					continue
				var binds: Array[Array] = []
				for k: int in per:
					var weight: float = weights[i * per + k]
					if weight <= 0.0:
						continue
					var bind: int = bones[i * per + k]
					var bone: int = skin.get_bind_bone(bind)
					if bone < 0:
						bone = _skeleton.find_bone(skin.get_bind_name(bind))
					binds.append([bone, skin.get_bind_pose(bind), weight])
				_soles.append({"foot": 0 if verts[i].x > 0.0 else 1, "binds": binds, "rest": verts[i]})


## Skinned position of one sole vertex in skeleton space.
func _skinned(vertex: Dictionary) -> Vector3:
	var out: Vector3 = Vector3.ZERO
	for bind: Array in vertex["binds"]:
		var pose: Transform3D = _skeleton.get_bone_global_pose(bind[0]) * (bind[1] as Transform3D)
		out += (pose * (vertex["rest"] as Vector3)) * (bind[2] as float)
	return _skeleton.global_transform * out


## Walk two cycles at ``speed`` (Wilson faces +Z) and report slide, sinking and footfall instants.
func _measure(clip: String, speed: float) -> void:
	var length: float = _player.get_animation(clip).length
	_player.play(clip)
	# Gaits run two cycles; a clip in place runs once, up to (not past) its last frame.
	var cycles: float = 2.0 if speed > 0.0 else 1.0
	var steps: int = roundi(length * cycles * RATE) - (0 if speed > 0.0 else 1)
	var anchor: Array[Variant] = []
	anchor.resize(_soles.size())
	var previous: Array[Vector3] = []
	previous.resize(_soles.size())
	var drift: Array[float] = [0.0, 0.0]
	var path: float = 0.0
	var time_down: float = 0.0
	var lowest: float = 1.0
	var down: Array[bool] = [false, false]
	var samples_down: Array[int] = [0, 0]
	var falls: Array[PackedStringArray] = [PackedStringArray(), PackedStringArray()]
	for step: int in steps + 1:
		var time: float = step / RATE
		_player.seek(fmod(time, length), true)
		var touching: Array[bool] = [false, false]
		for i: int in _soles.size():
			var foot: int = _soles[i]["foot"]
			var point: Vector3 = _skinned(_soles[i]) + Vector3(0.0, 0.0, speed * time)
			lowest = minf(lowest, point.y)
			if point.y > CONTACT:
				anchor[i] = null
				continue
			touching[foot] = true
			var flat: Vector2 = Vector2(point.x, point.z)
			if anchor[i] == null:
				anchor[i] = flat
			else:
				path += flat.distance_to(Vector2(previous[i].x, previous[i].z))
				time_down += 1.0 / RATE
				drift[foot] = maxf(drift[foot], flat.distance_to(anchor[i] as Vector2))
			previous[i] = point
		for foot: int in 2:
			if touching[foot] and not down[foot] and step > 0:
				falls[foot].append("%.3f" % fmod(time, length))
			down[foot] = touching[foot]
			samples_down[foot] += int(touching[foot])
	var slide_speed: float = path / maxf(time_down, 0.001)
	if speed == 0.0:
		print("PLACE %-16s len %.3f s | max drift L %.1f mm R %.1f mm | mean slide %.3f m/s | lowest sole %.1f mm" % [
			clip, length, drift[0] * 1000.0, drift[1] * 1000.0, slide_speed, lowest * 1000.0])
		return
	print("SLIDE %-13s len %.3f s | max drift L %.1f mm R %.1f mm | mean slide %.3f m/s = %.1f %% of %.1f m/s | lowest sole %.1f mm | footfalls L [%s] R [%s] | on ground L %.0f %% R %.0f %%" % [
		clip, length, drift[0] * 1000.0, drift[1] * 1000.0, slide_speed, 100.0 * slide_speed / speed, speed,
		lowest * 1000.0, ", ".join(falls[0]), ", ".join(falls[1]),
		100.0 * samples_down[0] / (steps + 1), 100.0 * samples_down[1] / (steps + 1)])
