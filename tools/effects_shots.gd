extends SceneTree

## Pictures of the effects inside the game: the spring, rain over it and over the
## camera's usual view, and the dust of a landing near him.
##   <godot> --path . --script res://tools/effects_shots.gd -- --out=temp/vfx

const SCENE := "res://scenes/first_island.tscn"


func _initialize() -> void:
	var out := "temp/vfx"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	_take(out)


func _take(out: String) -> void:
	await process_frame
	root.size = Vector2i(1280, 720)
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	scene.set_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var spring: Vector2 = scene.view.things["spring_1"].at
	var wilson: Vector2 = scene.view.at
	# [name, looked at, metres of the picture's height, weather]
	for shot in [["game_spring", spring, 4.0, &""], ["game_rain_spring", spring, 8.0, &"rain"],
			["game_rain", wilson, 10.0, &"rain"], ["game_dust", wilson + Vector2(1.2, 0.6), 5.0, &""]]:
		# Only the picture is told of this weather; the run knows nothing of it.
		if shot[3] != &"":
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
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [out, shot[0]])
		print(shot[0])
	quit(0)
