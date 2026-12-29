extends "res://assets/_inbox/critters/anim/shoot_critters.gd"
## One continuous take of the snake, to check the changes of state with Godot's own blending: coiled, uncoil,
## two loops of move, coil, coiled. The node moves as clips.json says, over pebbles that show the ground.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 \
##       --write-movie out.avi --script assets/_inbox/critters/anim/shoot_snake_flow.gd -- [sound folder] [cut]
##
## Step by step and how it was kept compact:
## 1. it extends shoot_critters.gd for the stage, the sounds and the constants;
## 2. each clip starts with a cross-fade of BLEND seconds (AnimationPlayer.play's custom blend);
## 3. "cut" leaves "move" half way through a loop, the worst moment to switch;
## 4. the node follows "speed" (move) or the "travel" samples (uncoil, coil), and the camera follows the node;
## 5. it prints the largest jump of any body joint in one frame (whole clip and at the switch into it) and the
##    shortest body segment (built 0.057 m long), to compare clips.

const BLEND: float = 0.25


## Plays the round and measures it.
func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var folder: String = args[0] if args.size() > 0 else ""
	var loops: float = 2.5 if args.size() > 1 else 2.0
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "clips.json"))["snake"]
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(DIR + "glb/snake.glb", state) != OK:
		_fail("cannot read the GLB")
		return
	var model: Node3D = document.generate_scene(state, 30.0, false, false)
	root.add_child(model)
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var skeleton: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var label: Label = _stage(1.05, 62.0, 36.0, 0.12)
	_pebbles()
	var camera: Camera3D = root.get_camera_3d()
	var from: Vector3 = camera.position
	var speaker := AudioStreamPlayer.new()
	root.add_child(speaker)
	var base := Vector3.ZERO
	var before: PackedVector3Array = []
	for part: Array in [["idle", 1.6], ["uncoil", clips.uncoil.seconds], ["move", clips.move.seconds * loops],
			["coil", clips.coil.seconds], ["idle", 2.0]]:
		var clip: String = part[0]
		var data: Dictionary = clips[clip]
		label.text = "Cobra · %s" % NAMES[clip]
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if data.loop else Animation.LOOP_NONE
		player.play(clip, BLEND)
		var offset := Vector3.ZERO
		var jump: float = 0.0
		var shortest: float = INF
		var switch_jump: float = 0.0
		for frame: int in roundi(part[1] * 30.0):
			if data.has("sound") and frame == roundi(data.get("sound_at", 0.0) * 30.0):
				speaker.stream = _sound(folder, data.sound, 1)
				if speaker.stream != null:
					speaker.play()
			await process_frame
			var time: float = (frame + 1) / 30.0
			if data.has("travel"):
				offset = _at(data.travel, time)
			elif data.has("speed"):
				offset = Vector3(0, 0, -data.speed * time)
			model.position = base + offset
			camera.position = from + model.position
			var now: PackedVector3Array = []
			for i: int in 34:
				now.append(skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("body_%02d" % i)).origin)
			for i: int in before.size():
				jump = maxf(jump, now[i].distance_to(before[i]))
				if frame < roundi(BLEND * 30.0) + 2:
					switch_jump = maxf(switch_jump, now[i].distance_to(before[i]))
			for i: int in 33:
				shortest = minf(shortest, now[i].distance_to(now[i + 1]))
			# The first frames of the take still show the pose the skeleton was loaded in.
			before = now if Engine.get_process_frames() > 3 else PackedVector3Array()
		base += offset
		speaker.stop()
		print("FLOW %-7s largest jump %.3f m/frame (%.3f at the switch), shortest segment %.3f m" % [
				clip, jump, switch_jump, shortest])
	print("PASS shoot_snake_flow")
	quit()


## Position in the travel samples ([seconds, x, z]) at a time.
func _at(samples: Array, time: float) -> Vector3:
	for i: int in range(1, samples.size()):
		if time <= samples[i][0]:
			var a: Array = samples[i - 1]
			var b: Array = samples[i]
			var share: float = (time - a[0]) / maxf(b[0] - a[0], 0.001)
			return Vector3(a[1], 0, a[2]).lerp(Vector3(b[1], 0, b[2]), share)
	return Vector3(samples[-1][1], 0, samples[-1][2])


## Small darker stones along the way, always in the same places.
func _pebbles() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("#8d7a56")
	for i: int in 220:
		var pebble := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = random.randf_range(0.015, 0.035)
		ball.height = ball.radius
		ball.radial_segments = 6
		ball.rings = 2
		ball.material = stone
		pebble.mesh = ball
		pebble.position = Vector3(random.randf_range(-3.5, 3.5), 0.0, random.randf_range(-11.0, 4.0))
		root.add_child(pebble)
