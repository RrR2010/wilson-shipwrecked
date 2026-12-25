extends SceneTree

# The decision map: the decision core asked about many states, no time passing.
#
#   godot --headless --path . --script tools/decision_map/decision_map.gd -- [--out=temp/decision_map] [--config=res://path.json] [--layers=sweep,pair,random] [--samples=N] [--rotations=N] [--jobs=N]
#
# --jobs splits the points over N child processes (default: half the processors).
# Exit 2 for usage errors, 3 when it cannot run.

const MapRunner = preload("res://tools/decision_map/map_runner.gd")

const DEFAULT_CONFIG := "res://tools/decision_map/study_map.json"
## Untracked (.gitignore).
const DEFAULT_OUT := "temp/decision_map"


func _init() -> void:
	var options := {"out": DEFAULT_OUT, "config": DEFAULT_CONFIG, "layers": "", "samples": "", "rotations": "", "jobs": "", "shard": ""}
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
	var runner = MapRunner.new()
	runner.log_every = 50
	var started := Time.get_ticks_msec()
	var failure: String = runner.prepare(config)
	# A child: "--shard=i/n" evaluates its share and leaves it in the folder.
	if options.shard != "":
		var share: PackedStringArray = options.shard.split("/")
		if failure.is_empty():
			failure = runner.evaluate_share(int(share[0]), int(share[1]))
		if failure.is_empty() and not runner.save_share(directory.path_join("share_%s.bin" % share[0]), int(share[0]), int(share[1])):
			failure = "cannot write the share"
		if not failure.is_empty():
			print("ERROR %s" % failure)
		quit(0 if failure.is_empty() else 3)
		return
	var jobs := maxi(1, int(options.jobs) if options.jobs != "" else OS.get_processor_count() / 2)
	if failure.is_empty():
		failure = runner.evaluate_share(0, 1) if jobs == 1 else _in_children(runner, directory, jobs)
	if failure.is_empty():
		failure = runner.write(directory)
	if not failure.is_empty():
		print("ERROR %s" % failure)
		quit(3)
		return
	print("%d points in %.0f s -> %s" % [runner.points.size(), (Time.get_ticks_msec() - started) / 1000.0, directory])
	quit(0)


## Runs this script once per share and takes the results in.
func _in_children(runner, directory: String, jobs: int) -> String:
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return "cannot create %s" % directory
	var arguments: Array = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", get_script().resource_path, "--"]
	arguments.append_array(Array(OS.get_cmdline_user_args()).filter(
		func(argument): return not argument.begins_with("--jobs=") and not argument.begins_with("--out=")))
	arguments.append("--out=%s" % directory)
	var children: Array = []
	for shard in range(jobs):
		children.append(OS.create_process(OS.get_executable_path(), arguments + ["--shard=%d/%d" % [shard, jobs]]))
	print("%d points over %d processes: %s" % [runner.points.size(), jobs, children])
	while children.any(func(child): return OS.is_process_running(child)):
		OS.delay_msec(1000)
	var failed := ""
	for shard in range(jobs):
		var path := directory.path_join("share_%d.bin" % shard)
		if OS.get_process_exit_code(children[shard]) != 0 or not runner.load_share(path):
			failed = "shard %d failed" % shard
		DirAccess.remove_absolute(path)
	return failed
