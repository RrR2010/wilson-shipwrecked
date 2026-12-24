extends SceneTree

## Headless, read-only probe of the living simulation (Issue #121).
##
## Runs the living scene for simulated seconds and records every semantic step
## through the scene's optional trace observer. It never samples rendered frames
## and never mutates simulation state.
##
## Usage (from the repository root):
##   godot --headless --path . --script tools/living_simulation/simulation_probe.gd -- --seconds=600
##
## Options (after `--`):
##   --seconds=N          simulated duration (default 600)
##   --speed=1|4|16       calibration speed, wall-clock only (default 16)
##   --categories=a,b     decision,action,food,weather,chest,drive (default all)
##   --from=T --to=T      simulated-time window for printed and logged events
##   --max-lines=N        printed event lines, 0..30 (default 12)
##   --step=semantic_step_N  print candidates and scores for one step seen in this run
##   --out=PATH           JSON Lines log (default user://living_simulation_probe.jsonl)

const SCENE_PATH := "res://tools/living_simulation/living_simulation.tscn"
const MAX_BOOT_FRAMES := 180
const MAX_RUN_FRAMES := 400000
const Options = preload("res://tools/living_simulation/simulation_probe_options.gd")
const Recorder = preload("res://tools/living_simulation/simulation_probe_recorder.gd")
const Report = preload("res://tools/living_simulation/simulation_probe_report.gd")
const MAX_DETAIL_CANDIDATES := 15

var _events: Array = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var options: Dictionary = Options.parse(OS.get_cmdline_user_args())
	if not options.ok:
		print("simulation probe: invalid option: %s" % options.error)
		quit(2)
		return

	var packed: PackedScene = load(SCENE_PATH)
	if packed == null:
		print("simulation probe: scene failed to load: %s" % SCENE_PATH)
		quit(1)
		return
	var scene = packed.instantiate()
	var recorder := Recorder.new(String(options.step))
	var events: Array = _events
	scene.set_trace_observer(func(trace): events.append_array(recorder.ingest(trace, scene.observation_snapshot())))
	root.add_child(scene)

	var live := false
	for _frame in range(MAX_BOOT_FRAMES):
		if scene.boot_error() != "":
			break
		if scene.is_live():
			live = true
			break
		await physics_frame
	if not live:
		print("simulation probe: scene did not become live: %s" % scene.boot_error())
		scene.queue_free()
		await process_frame
		Engine.time_scale = 1.0
		quit(1)
		return

	var overlay = scene.get_node_or_null("CalibrationOverlay")
	if overlay != null:
		if not overlay.set_speed_multiplier(options.speed):
			print("simulation probe: calibration overlay rejected speed %s" % str(options.speed))
			quit(1)
			return
	else:
		Engine.time_scale = options.speed

	var start_time := float(scene.observation_snapshot().get("simulation_time", 0.0))
	var target_time: float = start_time + float(options.seconds)
	var frames := 0
	while float(scene.observation_snapshot().get("simulation_time", 0.0)) < target_time and frames < MAX_RUN_FRAMES:
		await physics_frame
		frames += 1
		if scene.boot_error() != "":
			print("simulation probe: scene failed during run: %s" % scene.boot_error())
			break

	var final_time := float(scene.observation_snapshot().get("simulation_time", 0.0))
	Engine.time_scale = 1.0
	scene.queue_free()
	await process_frame

	var matching: Array = Recorder.filter_events(_events, options.categories, float(options.from), float(options.to))
	var log_path: String = options.out
	var written := _write_log(log_path, matching)
	if written < 0:
		print("simulation probe: could not write log %s" % log_path)
		quit(1)
		return

	var summary: Dictionary = recorder.summary()
	for line in Report.summary_lines(summary, final_time - start_time, matching.size(), written, _display_path(log_path)):
		print(line)
	if options.step != "":
		for line in recorder.step_detail_lines(MAX_DETAIL_CANDIDATES):
			print(line)
	else:
		print("events (first %d of %d in window):" % [mini(int(options.max_lines), matching.size()), matching.size()])
		for line in Report.event_lines(matching, int(options.max_lines)):
			print(line)
	quit(0)


## Writes one JSON object per line. Returns the number of lines, or -1 on failure.
func _write_log(path: String, events: Array) -> int:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return -1
	for event in events:
		file.store_line(JSON.stringify(event))
	file.close()
	return events.size()


func _display_path(path: String) -> String:
	if path.begins_with("user://"):
		return ProjectSettings.globalize_path(path)
	return path
