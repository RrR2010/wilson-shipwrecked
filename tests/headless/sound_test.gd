extends SceneTree

## The sound of the picture, without any recorded sound: the bank reads a folder of
## made-up files, finds nothing without one, and the cues follow events, surfaces,
## weather and pause.

const Bank = preload("res://src/infrastructure/presentation/sound/sound_bank.gd")
const Resolver = preload("res://src/infrastructure/presentation/sound/cue_resolver.gd")
const Stage = preload("res://src/infrastructure/presentation/sound/sound_stage.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")

const FOLDER := "user://sound_test"

var _failures: Array[String] = []
var _completed := false


func _initialize() -> void:
	await _run()
	_remove(ProjectSettings.globalize_path(FOLDER))
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS sound_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL sound_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	await process_frame
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/sound_look.json"))
	var folder := _make_folder()
	var bank = Bank.new(folder, look.manifests)
	_expect(not bank.is_empty() and bank.size_of("step_sand") == 2, "files of one name make a group")
	_expect(bank.first(["split_wood", "hit_wood", "hit_sand"]) == "hit_sand", "the first group there is is taken")
	_expect(bank.stream("hit_sand", 0) != null, "a sound is read from the folder")
	_expect(bank.first(["nothing_at_all"]) == "" and bank.missing.has("nothing_at_all"), "what is missing is noted")
	_expect(Bank.new("", look.manifests).is_empty(), "without a folder there are no sounds")
	_expect(Bank.find_folder("no_folder_of_this_name_anywhere") == "" or not OS.get_environment(Bank.FOLDER_VARIABLE).is_empty(), "no folder is found where there is none")

	look["falling"] = 0.35
	var resolver = Resolver.new(look)
	var surface := func(point: Vector2) -> String: return "rock" if point.x > 0.0 else "sand"
	var fall := {"event": "came_down", "thing": "a", "point": Vector2(-3, 0), "material": "husk", "family": "plant", "own": false}
	var view := {"at": Vector2.ZERO, "events": [fall], "moment": {}, "happenings": {"a": {"from": Vector2.ZERO, "share": 0.0, "seconds": 2.0}}}
	var cues: Array = resolver.cues({}, view, surface)
	_expect(cues.size() == 2, "a fall rustles and lands")
	_expect(cues[1].groups == ["hit_husk", "hit_plant", "hit_sand"], "it lands by its material, else by the ground: %s" % [cues[1].groups])
	_expect(cues[1].delay > 0.0 and cues[0].delay == 0.0, "it lands when the picture shows it land")
	_expect(cues[1].at == fall.point, "where it is")
	var meal := {"event": "ate", "thing": "b", "point": Vector2(1, 0), "material": "flesh", "family": "food", "own": false}
	var others: Array = resolver.cues({}, {"at": Vector2.ZERO, "events": [meal], "moment": {}}, surface)
	_expect(others.filter(func(cue): return cue.voice).is_empty(), "another's meal has not his voice")
	meal.own = true
	var his: Array = resolver.cues({}, {"at": Vector2.ZERO, "events": [meal], "moment": {}}, surface)
	_expect(his.any(func(cue): return cue.voice), "his own has")
	var glad := {"kind": "joy", "target": ""}
	_expect(resolver.cues({}, {"moment": glad}, surface).size() == 1, "a moment is voiced once")
	_expect(resolver.cues({"moment": glad}, {"moment": glad}, surface).is_empty(), "not again while it lasts")
	_expect(resolver.step_groups("rock") == ["step_rock"], "steps follow the surface")

	var stage = Stage.new()
	root.add_child(stage)
	stage.build(look, folder, GroundPlan.read("res://content/first_island_ground.json"), surface)
	stage.set_muted(false, false)
	stage.set_volume(0.5, false)
	var calm := {"at": Vector2.ZERO, "weather": "clear", "daylight": "day", "things": {}, "events": [], "moment": {}}
	var stormy: Dictionary = calm.merged({"weather": "storm"}, true)
	var levels: Dictionary = stage.layer_levels(calm)
	_expect(levels.rain_leaves <= Stage.SILENT and levels.amb_surf_near > Stage.SILENT, "no rain in clear weather")
	_expect(levels.spring_water <= Stage.SILENT, "no spring, no sound of it")
	levels = stage.layer_levels(stormy)
	_expect(levels.rain_leaves > Stage.SILENT and levels.amb_forest_life <= Stage.SILENT, "a storm is heard and quiets the creatures")

	stage.hear({}, stormy)
	stage.advance(0.1, 1.0, Vector3.ZERO, 17.0, 0.0)
	var bed := AudioServer.get_bus_index(&"Ambience")
	var open := AudioServer.get_bus_volume_db(bed)
	stage.advance(0.1, 0.0, Vector3.ZERO, 17.0, 0.0)
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(bed), open - 8.0), "paused, the ambience is 8 dB lower")
	stage.advance(0.1, 1.0, Vector3.ZERO, 17.0, 0.0)
	_expect(is_equal_approx(AudioServer.get_bus_volume_db(bed), open), "and comes back")
	var game := AudioServer.get_bus_index(&"Game")
	stage.set_muted(true, false)
	_expect(AudioServer.is_bus_mute(game), "it can be muted")
	stage.set_muted(false, false)
	_expect(not AudioServer.is_bus_mute(game) and is_equal_approx(AudioServer.get_bus_volume_db(game), linear_to_db(0.5)), "and the volume holds")
	stage.footfall(Vector2(1, 1))
	stage.free()

	var silent = Stage.new()
	root.add_child(silent)
	silent.build(look, "", GroundPlan.read("res://content/first_island_ground.json"), surface)
	silent.hear({}, stormy)
	silent.advance(1.0, 1.0, Vector3.ZERO, 17.0, 0.0)
	silent.footfall(Vector2.ZERO)
	silent.free()
	await process_frame
	_completed = true


## A folder as the private one is laid out, with a few short silent files.
func _make_folder() -> String:
	var folder := ProjectSettings.globalize_path(FOLDER)
	DirAccess.make_dir_recursive_absolute(folder.path_join("assets/game"))
	var files: Array = []
	for id in ["step_sand_01", "step_sand_02", "step_rock_01", "hit_sand_01", "amb_surf_near_01", "rain_leaves_01", "voice_joy_short_01"]:
		var wave := AudioStreamWAV.new()
		wave.format = AudioStreamWAV.FORMAT_16_BITS
		wave.mix_rate = 22050
		var data := PackedByteArray()
		data.resize(4410)
		wave.data = data
		var path := "assets/game/%s.wav" % id
		wave.save_to_wav(folder.path_join(path))
		files.append({"id": id, "file": path})
	var manifest := FileAccess.open(folder.path_join("assets/game/manifest.json"), FileAccess.WRITE)
	manifest.store_string(JSON.stringify({"files": files}))
	manifest.close()
	return folder


func _remove(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for name in DirAccess.get_directories_at(path):
		_remove(path.path_join(name))
	for name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
