extends SceneTree

## Pictures of the effects inside the game: the spring, rain over it and over the
## camera's usual view, and the dust of a landing near him.
##   <godot> --path . --fixed-fps 60 --script res://tools/effects_shots.gd -- --scene=<scene.tscn> --out=temp/vfx
## `--thing=<id>` names the water to look at.


func _initialize() -> void:
	var options := {"scene": "", "out": "temp/vfx", "thing": "spring_1"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if DisplayServer.get_name() == "headless" or options.scene == "":
		push_error("Needs a renderer and --scene")
		quit(1)
		return
	_take(options)


func _take(options: Dictionary) -> void:
	var out: String = options.out
	await process_frame
	root.size = Vector2i(1280, 720)
	var scene = load(options.scene).instantiate()
	root.add_child(scene)
	scene.set_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var spring: Vector2 = scene.view.things[options.thing].at
	var wilson: Vector2 = scene.view.at
	# [name, looked at, metres of the picture's height, weather]
	for shot in [["game_spring", spring, 4.0, &"clear"], ["game_rain_spring", spring, 5.0, &"rain"],
			["game_rain", wilson, 10.0, &"rain"], ["game_dust", wilson + Vector2(1.2, 0.6), 5.0, &"clear"]]:
		# Only the picture is told of this weather; the run knows nothing of it.
		scene.view.weather = shot[3]
		scene.eye.height = shot[2]
		for frame in 150:
			if shot[0] == "game_dust" and frame == 135:
				scene.effects.land(Vector3(shot[1].x, 0, shot[1].y), scene.ground.surface_at(shot[1]))
			scene._draw_between(1.0, 1.0 / 60.0)
			# The camera is held on the shot, not on him; rain goes where it looks.
			scene.eye.following = false
			scene.eye._focus = Vector3(shot[1].x, 0.4, shot[1].y)
			scene.eye.place_now()
			# Nothing is made see-through: that follows him, not the point of the shot.
			scene.look.clear_view(scene.eye.global_position, Vector3(shot[1].x, 0.4, shot[1].y), 0.0)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
		print(shot[0])
	quit(0)
