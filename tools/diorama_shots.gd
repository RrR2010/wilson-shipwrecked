extends SceneTree

## Takes pictures of a scene that hosts a Diorama, with a renderer:
##   <godot> --path . --script res://tools/diorama_shots.gd -- --scene=<scene.tscn> --out=<folder> [--seconds=90] [--seed=1]
## It plays the run for so long without drawing it, waits for a moment with a thought
## and reasons to show, and saves the whole map, the view that follows him, that view
## turned, and one through what stands before him.
## With `--moments=<seconds>` it instead goes on to that time and takes one near picture
## of each kind of moment and purpose it meets.

const SIZE := Vector2i(1600, 900)

var _scene


func _initialize() -> void:
	var options := {"scene": "", "out": "", "seconds": "90"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if DisplayServer.get_name() == "headless" or options.scene == "" or options.out == "":
		push_error("Needs a renderer, --scene and --out")
		quit(1)
		return
	_take(options)


func _take(options: Dictionary) -> void:
	await process_frame
	root.size = SIZE
	_scene = load(options.scene).instantiate()
	root.add_child(_scene)
	if _scene.get("run") == null or _scene.view.is_empty():
		push_error("The scene hosts no run")
		quit(1)
		return
	_scene.set_process(false)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(options.out))
	while _scene.view.seconds < float(options.seconds):
		_scene.step_now()
	for more in 240:
		if not _scene.view.thought.is_empty() and _scene.view.why.get("reasons", []).size() > 1 and _scene.view.doing.is_empty():
			break
		_scene.step_now()
	if options.has("moments"):
		await _moments(options)
		quit(0)
		return
	print("at %.1f s: %s" % [_scene.view.seconds, _scene.view.why])
	var eye = _scene.eye
	await _shot(options.out, "follow")
	eye.turn = 130.0
	eye.tilt = 30.0
	await _shot(options.out, "rotated")
	eye.turn = 0.0
	eye.tilt = 38.0
	eye.lens = 4.0
	await _shot(options.out, "near_orthographic")
	eye.lens = eye.LENS
	eye.height = 9.0
	await _shot(options.out, "balloon_and_why")
	eye.show_everything()
	await _shot(options.out, "whole_map")
	quit(0)


## One near picture of each kind of moment and purpose met until `--moments` seconds.
func _moments(options: Dictionary) -> void:
	var seen := {}
	_scene.eye.lens = _scene.eye.LENS
	_scene.eye.height = 9.0
	while _scene.view.seconds < float(options.moments):
		_scene.step_now()
		var state: Dictionary = _scene.view
		var what: String = ("moment_%s_%s" % [state.moment.kind, state.thought.get("work", "")]).trim_suffix("_") if not state.moment.is_empty() \
				else ("purpose_" + state.why.get("purpose", "") if state.thought.has("purpose") else "")
		if state.happenings.size() > 0 and not seen.has("happening"):
			what = "happening"
		if what == "" or what == "purpose_" or seen.has(what):
			continue
		seen[what] = true
		for eased in 10:
			_scene._draw_between(1.0, 0.05)
		await _shot(options.out, what.validate_filename().replace(":", "_"))


func _shot(folder: String, name: String) -> void:
	_scene.eye.place_now()
	_scene._draw_between(1.0, 0.05)
	for frame in 8:
		_scene._draw_between(1.0, 0.05)
		await process_frame
	await RenderingServer.frame_post_draw
	var path := folder.path_join(name + ".png")
	print("saved " if root.get_texture().get_image().save_png(path) == OK else "NOT saved ", path)
