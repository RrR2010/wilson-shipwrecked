extends SceneTree
## The second camera of the mock-ups: a live close-up of Wilson in the island itself.
## Run: godot --path . --rendering-driver opengl3 --script <this file> -- --out=<folder>
var OUT := "shots"
var _scene
var _cam := Camera3D.new()
var _view := SubViewport.new()
var _faces: Dictionary

func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			OUT = argument.trim_prefix("--out=")
	_take()

func _take() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	_faces = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_look.json"))["faces"]
	_scene = load("res://scenes/first_island.tscn").instantiate()
	root.add_child(_scene)
	_scene.set_process(false)
	# 1. A small viewport on the same world: the island is the background of his face.
	_view.size = Vector2i(640, 560)
	_view.world_3d = root.world_3d
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_cam.fov = 30.0
	_view.add_child(_cam)
	_cam.current = true
	# 2. The opening moment (by day) and a later one (lit as dusk), each with some faces.
	await _moment("day", 75.0, ["neutral", "wonder", "joy", "surprise"])
	await _moment("work", 700.0, ["sadness", "anger", "serenity"])
	var numbers: Dictionary = _scene.look.data["daylight"]["phases"]["dusk"]
	_scene._light_now = {}
	for key in numbers:
		_scene._light_now[key] = Color(numbers[key]) if numbers[key] is String else float(numbers[key])
	_scene.view = _scene.view.duplicate()
	_scene.view.daylight = &"dusk"
	await _draw("dusk", ["sadness"])
	quit(0)

func _moment(name: String, seconds: float, faces: Array) -> void:
	while _scene.view.seconds < seconds:
		_scene.step_now()
	await _draw(name, faces)

func _draw(name: String, faces: Array) -> void:
	_scene.panel.visible = false
	_scene.markers.visible = false
	_scene.statistics.visible = false
	var eye = _scene.eye
	eye.follow()
	eye.height = 10.0
	eye.tilt = 34.0
	eye.lens = 40.0
	eye.place_now()
	for frame in 10:
		_scene._draw_between(1.0, 0.1)
		await process_frame
	var body = _scene.figure.body
	# 3. The camera stands in front of his head; what is closer than him is clipped away.
	var head: Vector3 = body.root.global_transform * body.bone_at("Head").origin + Vector3(0, 0.14, 0)
	var front: Vector3 = body.root.global_transform.basis.z.normalized()
	var side := front.cross(Vector3.UP).normalized()
	_cam.position = head + front * 1.75 + side * 0.45 + Vector3(0, 0.12, 0)
	_cam.look_at(head)
	_cam.near = maxf(0.05, _cam.position.distance_to(head) - 0.7)
	for face in faces:
		body.show_face(_faces[face])
		for frame in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		_view.get_texture().get_image().save_png(OUT + "/cam_" + name + "_" + face + ".png")
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + "/" + name + "_b.png")
