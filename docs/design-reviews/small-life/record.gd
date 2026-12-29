extends SceneTree

## Records the small life in the real game scene, one folder of PNG frames per shot.
##
## Example (frames, then a video with ffmpeg):
##   godot --path . -s docs/design-reviews/small-life/record.gd -- /tmp/frames night,day
##
## A shot is: hour of the day, camera height in metres, tilt, where to look, seconds and
## how it goes: "" all out already, "arrive" from none, "rain" rain starting after a while.
## The simulation is held still so that only the scene moves.

const SCENE := "res://scenes/first_island.tscn"
const FPS := 24
const SHOTS := {
	"night_arrive": [&"night", 14.0, 36.0, "him", 24.0, "arrive"],
	"night_close": [&"night", 8.0, 30.0, "him", 6.0, ""],
	"night_rain": [&"night", 14.0, 36.0, "him", 9.0, "rain"],
	"day": [&"day", 17.0, 38.0, "him", 6.0, ""],
	"day_close": [&"day", 7.0, 34.0, "him", 7.0, ""],
	"sea": [&"day", 9.0, 46.0, "shore", 11.0, ""],
}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var arguments := OS.get_cmdline_user_args()
	var out: String = arguments[0]
	# A third argument "still" keeps only the last frame of each shot, for a quick look.
	var still := arguments.size() > 2 and arguments[2] == "still"
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	scene.set_process(false)
	await process_frame
	scene.panel.visible = false
	scene.markers.visible = false
	# One picture first, so that he stands where the run has him.
	scene._draw_between(1.0, 1.0 / FPS)
	for name: String in SHOTS:
		if arguments.size() > 1 and not arguments[1].split(",").has(name):
			continue
		var shot: Array = SHOTS[name]
		var him: Vector3 = scene.figure.position
		var focus := him
		if shot[3] == "shore":
			# The water nearest to him.
			var water: Array = Array(scene.life.shallows)
			water.sort_custom(func(a: Vector3, b: Vector3): return a.distance_to(him) < b.distance_to(him))
			focus = water[0]
		scene.view.daylight = shot[0]
		scene._light_now = {}
		for kind: String in scene.life.presence:
			scene.life.presence[kind] = float(scene.life.data.presence[kind][String(shot[0])])
		scene.view.weather = &"clear"
		scene.eye.height = shot[1]
		scene.eye.tilt = shot[2]
		DirAccess.make_dir_recursive_absolute("%s/%s" % [out, name])
		# Two seconds unrecorded, so that everything has found its place.
		for frame: int in int((float(shot[4]) + 2.0) * FPS):
			var kept: int = frame - 2 * FPS
			if shot[5] == "arrive" and kept <= 0:
				scene.life.presence.fireflies = 0.0
			if shot[5] == "rain" and kept == 3 * FPS:
				scene.view.weather = &"rain"
			scene._draw_between(1.0, 1.0 / FPS)
			scene.eye.following = false
			scene.eye._focus = Vector3(focus.x, 0.6, focus.z)
			scene.eye.place_now()
			scene.look.clear_view(scene.eye.global_position, focus + Vector3(0, 0.9, 0), 0.0)
			await process_frame
			if kept >= 0 and (not still or kept == int(float(shot[4]) * FPS) - 1):
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s/%04d.png" % [out, name, kept])
		print(name, " at ", focus)
	quit()
