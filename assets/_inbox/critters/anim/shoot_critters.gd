extends SceneTree
## One film per critter: its clips one after the other, with the calls and footsteps clips.json gives them.
## Also the check that Godot reads the clips: a missing one ends the run with an error.
## Run from the project root with a display (Godot 4.7), once per animal:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 30 \
##       --write-movie out.avi --script assets/_inbox/critters/anim/shoot_critters.gd -- turtle [sound folder]
##
## Step by step and how it was kept compact:
## 1. the GLB is read at run time (GLTFDocument), so nothing has to be imported first (tracks are all kept,
##    or a joint that one clip does not move would fall to zero in it);
## 2. clips.json is the whole timeline: a looping clip is repeated until it has run for MIN_SECONDS;
## 3. the sound folder (assets/game/actors of the audio repository) holds <bank>_NN.wav or .ogg files; walks use
##    the takes of `step_sand` (or of the animal's own step family) in turn; with no folder the film is silent.

const DIR: String = "res://assets/_inbox/critters/anim/"
const MIN_SECONDS: float = 3.2
## The snake's film tells its changes of state in order: coiled, out, moving, back in.
const ORDER: Dictionary = {"snake": ["idle", "uncoil", "move", "coil", "startle", "curious"]}
const NAMES: Dictionary = {
	"turtle": "Tartaruga", "hermit": "Caranguejo-eremita", "monkey": "Macaco", "boar": "Javali",
	"snake": "Cobra", "puffer": "Baiacu",
	"idle": "parado", "walk": "andando", "move": "rastejando", "uncoil": "desenrolando", "coil": "enrolando", "swim": "nadando", "startle": "susto",
	"happy": "alegre", "wave": "acenando", "steal": "roubando", "laugh": "rindo", "grumpy": "bravo",
	"curious": "curioso", "puff": "inflando"}


func _initialize() -> void:
	_run.call_deferred()


## Loads the animal, then plays clip by clip.
func _run() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var animal: String = args[0]
	var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "clips.json"))[animal]
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(DIR + "glb/%s.glb" % animal, state) != OK:
		_fail("cannot read the GLB")
		return
	var model: Node = document.generate_scene(state, 30.0, false, false)
	root.add_child(model)
	var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		_fail("no AnimationPlayer")
		return
	var player: AnimationPlayer = found[0]
	# The stretched snake is long, so it is seen from farther and higher.
	var label: Label = _stage(0.62 if animal in ["boar", "monkey"] else 0.42) if animal != "snake" \
			else _stage(1.05, 62.0, 36.0, 0.12)
	var speaker := AudioStreamPlayer.new()
	root.add_child(speaker)
	for clip: String in ORDER.get(animal, clips.keys()):
		if not player.has_animation(clip):
			_fail("missing clip " + clip)
			return
		var data: Dictionary = clips[clip]
		var times: int = ceili(MIN_SECONDS / data.seconds) if data.loop else 1
		label.text = "%s · %s" % [NAMES[animal], NAMES[clip]]
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR if data.loop else Animation.LOOP_NONE
		var folder: String = args[1] if args.size() > 1 else ""
		var steps: Dictionary = data.get("steps", {})
		var cues: Array = steps.get("at", [data.sound_at / data.seconds] if data.has("sound") else [])
		speaker.volume_db = steps.get("db", 0.0)
		speaker.pitch_scale = steps.get("pitch", 1.0)
		player.play(clip)
		var each: int = roundi(data.seconds * 30.0)
		var frames: Array = cues.map(func(share: float) -> int: return roundi(share * each) % each)
		var played: int = 0
		for frame: int in each * times + 9:
			# A looping clip sounds again at each turn; a walk takes the next take of the sand step each time.
			if frame < each * times and frame % each in frames:
				speaker.stream = _sound(folder, steps.get("bank", "step") + "_sand" if steps else str(data.sound), played % 5 + 1 if steps else 1)
				played += 1
				if speaker.stream != null:
					speaker.play()
			await process_frame
		speaker.stop()
	print("PASS shoot_critters %s: %s" % [animal, ", ".join(clips.keys())])
	quit()


## Sand, sun, sky colour, a camera at three quarters and the caption; returns the caption.
func _stage(height: float, around: float = 38.0, above: float = 24.0, look_at: float = -1.0) -> Label:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color("#b8a074")
	plane.material = sand
	ground.mesh = plane
	ground.position.y = -0.001
	root.add_child(ground)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 150, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 12.0
	sun.light_energy = 0.6
	root.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#a9d3dc")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#cfc8b8")
	world.environment.ambient_light_energy = 0.4
	root.add_child(world)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = height * 2.1
	root.add_child(camera)
	var azimuth: float = deg_to_rad(around)
	var tilt: float = deg_to_rad(above)
	var target := Vector3(0, height * 0.42 if look_at < 0.0 else look_at, 0)
	camera.look_at_from_position(target + Vector3(sin(azimuth) * cos(tilt), sin(tilt), -cos(azimuth) * cos(tilt)) * 6.0,
			target)
	var label := Label.new()
	label.position = Vector2(308, 140)
	label.add_theme_font_size_override(&"font_size", 30)
	label.add_theme_color_override(&"font_color", Color("#1d2b30"))
	root.add_child(label)
	return label


## One take of a bank, or null.
func _sound(folder: String, bank: String, take: int) -> AudioStream:
	for ending: String in ["ogg", "wav"]:
		var path: String = folder.path_join("%s_%02d.%s" % [bank, take, ending])
		if folder != "" and FileAccess.file_exists(path):
			return AudioStreamOggVorbis.load_from_file(path) if ending == "ogg" else AudioStreamWAV.load_from_file(path)
	return null


func _fail(why: String) -> void:
	push_error("FAIL shoot_critters: " + why)
	quit(1)
