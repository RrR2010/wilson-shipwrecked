extends SceneTree
## Clean game pictures (no interface) and transparent portraits of Wilson, for mockups.
const Body = preload("res://src/infrastructure/presentation/wilson/wilson_body.gd")
# Folder that receives the pictures; change with: -- --out=<folder>
var OUT := "shots"
var _scene

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			OUT = argument.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(OUT)
	_take()

func _take() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	# 1. The island, with every piece of interface hidden.
	_scene = load("res://scenes/first_island.tscn").instantiate()
	root.add_child(_scene)
	_scene.set_process(false)
	var report := {}
	for shot in [["day", 75], ["beach", 260], ["work", 700], ["later", 1500], ["long", 2600]]:
		while _scene.view.seconds < float(shot[1]):
			_scene.step_now()
		_scene.panel.visible = false
		_scene.markers.visible = false
		_scene.statistics.visible = false
		var eye = _scene.eye
		eye.follow()
		eye.height = 10.0
		eye.tilt = 34.0
		eye.lens = 40.0
		await _shot(shot[0])
		var head: Vector2 = eye.unproject_position(_scene.figure.position + Vector3(0, 1.95, 0))
		report[shot[0]] = {"head": [head.x, head.y], "daylight": String(_scene.view.daylight), "weather": String(_scene.view.weather)}
	# 2. The same place at dusk, night and storm (light only, forced for the picture).
	var numbers: Dictionary = _scene.look.data["daylight"]["phases"]
	for name in ["dusk", "night"]:
		_scene._light_now = {}
		for key in numbers[name]:
			var value = numbers[name][key]
			_scene._light_now[key] = Color(value) if value is String else float(value)
		_scene.view = _scene.view.duplicate()
		_scene.view.daylight = StringName(name)
		await _shot(name)
	_scene.eye.show_everything()
	_scene.view.daylight = &"day"
	_scene._light_now = {}
	await _shot("map")
	print(JSON.stringify(report))
	_scene.queue_free()
	await process_frame
	await _portraits()
	quit(0)

func _shot(name: String) -> void:
	_scene.eye.place_now()
	for frame in 10:
		_scene._draw_between(1.0, 0.1)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "/" + name + ".png")

func _portraits() -> void:
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_look.json"))
	var view := SubViewport.new()
	view.size = Vector2i(512, 512)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var body = Body.load_from(look["model"])
	view.add_child(body.root)
	body.apply(body.sample([[look["idle"]["neutral"], 0.0, 1.0]]))
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color("#cfe0f2")
	environment.environment.ambient_light_energy = 0.6
	view.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -25, 0)
	sun.light_color = Color("#fff0d2")
	view.add_child(sun)
	var head: Vector3 = body.root.transform * body.bone_at("Head").origin
	print("head bone ", head)
	var camera := Camera3D.new()
	camera.fov = 24.0
	view.add_child(camera)
	camera.position = head + Vector3(0.45, 0.22, 2.3)
	camera.look_at(head + Vector3(0, 0.16, 0))
	camera.current = true
	for face in ["neutral", "happy", "joy", "sadness", "anger", "surprise", "fear", "sickness", "serenity", "amusement"]:
		body.show_face(look["faces"][face])
		for frame in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		view.get_texture().get_image().save_png(OUT + "/face_" + face + ".png")
