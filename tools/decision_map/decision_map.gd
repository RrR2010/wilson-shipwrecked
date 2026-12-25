extends SceneTree

# The decision map: the decision core asked about many states, no time passing.
#
#   godot --headless --path . --script tools/decision_map/decision_map.gd -- [--out=temp/decision_map] [--config=res://path.json] [--layers=sweep,pair,random] [--samples=N] [--rotations=N] [--jobs=N]
#
# --jobs runs N child processes (default: two thirds of the processors). They take chunks of
# points as they get free; the parent appends the chunks in point order, so the
# output does not depend on the number of processes. See README.md.
# Exit 2 for usage errors, 3 when it cannot run.

const MapRunner = preload("res://tools/decision_map/map_runner.gd")
const MapReport = preload("res://tools/decision_map/map_report.gd")

const DEFAULT_CONFIG := "res://tools/decision_map/study_map.json"
## Untracked (.gitignore).
const DEFAULT_OUT := "temp/decision_map"
## Points a child takes at a time.
const MIN_CHUNK := 20
const MAX_CHUNK := 500


func _init() -> void:
	var options := {"out": DEFAULT_OUT, "config": DEFAULT_CONFIG, "layers": "", "samples": "", "rotations": "", "jobs": "", "child": ""}
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() != 2 or not options.has(parts[0]):
			print("USAGE: -- [--out=DIR] [--config=JSON] [--layers=sweep,pair,random] [--samples=N] [--rotations=N] [--jobs=N]")
			quit(2)
			return
		options[parts[0]] = parts[1]
	var config = JSON.parse_string(FileAccess.get_file_as_string(options.config))
	if not (config is Dictionary):
		print("ERROR cannot read %s" % options.config)
		quit(3)
		return
	if options.layers != "":
		config["layers"] = Array(options.layers.split(","))
	if options.samples != "":
		config["random"]["samples"] = int(options.samples)
	if options.rotations != "":
		config["rotations"] = int(options.rotations)
	var directory: String = options.out
	if not directory.is_absolute_path():
		directory = ProjectSettings.globalize_path("res://").path_join(directory)
	var started := Time.get_ticks_msec()
	var runner = MapRunner.new()
	var failure: String = runner.prepare(config)
	# A child: "--child=N" takes free chunks of N points until none is left.
	if options.child != "":
		if failure.is_empty():
			failure = _work(runner, directory, int(options.child))
		if not failure.is_empty():
			print("ERROR %s" % failure)
		quit(0 if failure.is_empty() else 3)
		return
	var jobs := maxi(1, int(options.jobs) if options.jobs != "" else OS.get_processor_count() * 2 / 3)
	if failure.is_empty():
		failure = _run(runner, directory, jobs)
	if not failure.is_empty():
		print("ERROR %s" % failure)
		quit(3)
		return
	var seconds := (Time.get_ticks_msec() - started) / 1000.0
	print("%d points in %.0f s (%.1f points/s) -> %s" % [runner.total(), seconds, runner.total() / seconds, directory])
	quit(0)


func _run(runner, directory: String, jobs: int) -> String:
	var report = MapReport.new()
	var failure: String = report.begin(runner, directory)
	if not failure.is_empty():
		return failure
	var chunk := clampi(runner.total() / (jobs * 40), MIN_CHUNK, MAX_CHUNK)
	var chunks: int = (runner.total() + chunk - 1) / chunk
	print("%d points in %d chunks over %d processes" % [runner.total(), chunks, jobs])
	if jobs == 1:
		for index in range(chunks):
			var result := _chunk(runner, report, index, chunk)
			if result.has("failure"):
				return result.failure
			failure = _take(runner, report, result)
			if not failure.is_empty():
				return failure
		return report.finish()
	var parts := directory.path_join("parts")
	_clear(parts)
	if DirAccess.make_dir_recursive_absolute(parts) != OK:
		return "cannot create %s" % parts
	var arguments: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", get_script().resource_path, "--"]
	arguments.append_array(Array(OS.get_cmdline_user_args()).filter(
		func(argument): return not argument.begins_with("--jobs=") and not argument.begins_with("--out=")))
	arguments.append_array(["--out=%s" % directory, "--child=%d" % chunk])
	var children: Array = []
	for job in range(jobs):
		children.append(OS.create_process(OS.get_executable_path(), arguments))
	while children.any(func(child): return OS.is_process_running(child)):
		OS.delay_msec(500)
	if children.any(func(child): return OS.get_process_exit_code(child) != 0):
		return "a child process failed; run with --jobs=1 to see why"
	for index in range(chunks):
		var file := FileAccess.open(parts.path_join("%d.bin" % index), FileAccess.READ)
		if file == null:
			return "chunk %d is missing" % index
		failure = _take(runner, report, file.get_var())
		if not failure.is_empty():
			return failure
	_clear(parts)
	return report.finish()


## A child's part: every chunk no other child has claimed.
func _work(runner, directory: String, chunk: int) -> String:
	var report = MapReport.new()
	var parts := directory.path_join("parts")
	for index in range((runner.total() + chunk - 1) / chunk):
		# Making the directory is the claim: only one process can.
		if DirAccess.make_dir_absolute(parts.path_join("claim_%d" % index)) != OK:
			continue
		var result := _chunk(runner, report, index, chunk)
		if result.has("failure"):
			return result.failure
		var file := FileAccess.open(parts.path_join("%d.bin" % index), FileAccess.WRITE)
		if file == null:
			return "cannot write chunk %d" % index
		file.store_var(result)
	return ""


## The rows of one chunk, with what the summary needs when it will be written.
func _chunk(runner, report, index: int, chunk: int) -> Dictionary:
	var share: Dictionary = runner.evaluate_range(index * chunk, mini((index + 1) * chunk, runner.total()))
	if share.failure != "":
		return {"failure": share.failure}
	var result: Dictionary = report.rows(share.points, runner.axis_ids())
	if runner.keeps_points():
		result["kept"] = share.points.map(func(point):
			return [point.id, point.choices, point.focus, point.reach, point.switch_share, point.switch_to, point.terms])
	return result


func _take(runner, report, result: Dictionary) -> String:
	for kept in result.get("kept", []):
		var point = runner.point_at(kept[0])
		point.choices = kept[1]
		point.focus = kept[2]
		point.reach = kept[3]
		point.switch_share = kept[4]
		point.switch_to = kept[5]
		point.terms = kept[6]
		runner.points.append(point)
	return report.add(result)


func _clear(parts: String) -> void:
	if not DirAccess.dir_exists_absolute(parts):
		return
	for name in DirAccess.get_directories_at(parts):
		DirAccess.remove_absolute(parts.path_join(name))
	for name in DirAccess.get_files_at(parts):
		DirAccess.remove_absolute(parts.path_join(name))
	DirAccess.remove_absolute(parts)
