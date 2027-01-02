extends SceneTree
## Frames of every effect inside the real island scene, to judge them in motion (side tasks 5.1 and 5.2).
## Run from the project root with a display:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 960x540 \
##       --script docs/design-reviews/side-tasks/effects_motion.gd -- <output folder> [only,these,shots]
##
## Step by step and how it was kept compact:
## 1. the scene is loaded once and its run is held still; only the picture is told of weather and moments;
## 2. each entry of SHOTS says where to look, how close, the weather and what happens in it;
## 3. every shot warms up two seconds, then records `<shot>_<frame>.png`.

const SCENE := "res://scenes/first_island.tscn"
const FPS: float = 12.0
const SECONDS: float = 4.0
## name -> [looked at: a thing id, "him" or "shore", picture height in metres, weather, "fall", a moment or ""]
const SHOTS: Dictionary = {
	"spring": ["spring_1", 4.0, &"clear", ""], "rain": ["him", 8.0, &"rain", ""], "storm": ["him", 10.0, &"storm", ""],
	"dust": ["him", 4.5, &"clear", "fall"], "waves": ["shore", 7.0, &"clear", ""], "leaves": ["big_palm_1", 11.0, &"clear", ""],
	"discovery": ["him", 4.0, &"clear", "wonder"], "idea": ["him", 4.0, &"clear", "idea"], "fright": ["him", 4.0, &"clear", "surprise"],
}


func _initialize() -> void:
	_run.call_deferred()


## One shot after another in the same scene.
func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var out: String = arguments[0]
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	scene.set_process(false)
	await process_frame
	for name: String in SHOTS:
		if arguments.size() > 1 and not arguments[1].split(",").has(name):
			continue
		var shot: Array = SHOTS[name]
		var point: Vector2 = scene.view.at
		if shot[0] == "shore":
			# The point of the island's edge nearest to him.
			var edge := Array(scene.effects.air.shore)
			edge.sort_custom(func(a, b): return Vector2(a.x, a.z).distance_to(scene.view.at) < Vector2(b.x, b.z).distance_to(scene.view.at))
			point = Vector2(edge[0].x, edge[0].z)
		elif scene.view.things.has(shot[0]):
			point = scene.view.things[shot[0]].at
		scene.view.weather = shot[2]
		scene.eye.height = shot[1]
		for frame: int in int((SECONDS + 2.0) * FPS):
			var kept: int = frame - int(2.0 * FPS)
			if kept == 3:
				if shot[3] == "fall":
					scene.effects.land(Vector3(point.x + 0.8, 0, point.y + 0.4), "sand")
				elif shot[3] != "":
					scene.effects.air.moment(shot[3], scene.figure.head_top.global_position)
			scene._draw_between(1.0, 1.0 / FPS)
			# The camera is held on the shot, not on him; rain and air go where it looks.
			scene.eye.following = false
			scene.eye._focus = Vector3(point.x, 0.8, point.y)
			scene.eye.place_now()
			scene.effects.weather(shot[2] != &"clear", 1.0 if shot[2] == &"storm" else 0.0, Vector3(point.x, 0, point.y), 1.0)
			scene.look.clear_view(scene.eye.global_position, Vector3(point.x, 0.4, point.y), 0.0)
			await process_frame
			if kept >= 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%03d.png" % [out, name, kept])
		print(name)
	quit()
