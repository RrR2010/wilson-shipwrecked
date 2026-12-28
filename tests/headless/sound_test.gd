extends SceneTree

## The sound of the picture, without any recorded sound: the bank reads a folder of
## made-up files, finds nothing without one, and the cues follow events, surfaces,
## weather and pause.

const Bank = preload("res://src/infrastructure/presentation/sound/sound_bank.gd")
const Resolver = preload("res://src/infrastructure/presentation/sound/cue_resolver.gd")
const Stage = preload("res://src/infrastructure/presentation/sound/sound_stage.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const Tunables = preload("res://src/infrastructure/presentation/tuning/tunables.gd")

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
	_the_voice_follows_what_is_shown(resolver, look, surface)
	_the_voice_is_the_shown_one(look, folder, surface)
	_a_layer_moves_smoothly()
	_long_lines_are_for_what_weighs(look, folder, surface)
	_values_are_tuned_and_given_back()

	var stage = Stage.new()
	root.add_child(stage)
	stage.build(look, folder, GroundPlan.read("res://content/first_island_ground.json"), surface)
	stage.set_muted(false, false)
	stage.set_volume(0.5, false)
	var calm := {"at": Vector2.ZERO, "weather": "clear", "daylight": "day", "things": {}, "events": [], "moment": {}}
	var stormy: Dictionary = calm.merged({"weather": "storm"}, true)
	var levels: Dictionary = stage.layer_levels(calm)
	_expect(levels.rain_leaves <= Stage.SILENT and levels.amb_surf_near > Stage.SILENT, "no rain in clear weather")
	_expect(levels.amb_wind > Stage.SILENT and levels.amb_wind_strong <= Stage.SILENT, "a breeze in clear weather")
	_expect(levels.spring_water <= Stage.SILENT, "no spring, no sound of it")
	levels = stage.layer_levels(stormy)
	_expect(levels.rain_leaves > Stage.SILENT and levels.amb_forest_life <= Stage.SILENT, "a storm is heard and quiets the creatures")
	_expect(levels.amb_wind <= Stage.SILENT and levels.amb_wind_strong > Stage.SILENT, "a storm blows hard")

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


## Every emotion the content has, whether the balloon alone shows it or a moment does,
## asks for its own voice, once.
func _the_voice_follows_what_is_shown(resolver, look: Dictionary, surface: Callable) -> void:
	var icons: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/icons/thought/icon_map.json"))
	for emotion in icons.emotion:
		_expect(look.reactions.has(emotion), "%s has a voice" % emotion)
		var balloon := {"thought": {"mode": "thinking", "thought_id": "t", "emotion": emotion}, "moment": {}}
		var held := {"thought": {"mode": "feeling", "thought_id": "m", "emotion": emotion}, "moment": {"kind": emotion, "target": ""}}
		for view in [balloon, held]:
			var cues: Array = resolver.cues({}, view, surface).filter(func(cue): return cue.voice)
			_expect(cues.size() == 1 and cues[0].tone == emotion and cues[0].groups == look.reactions[emotion].groups and cues[0].chance == 1.0,
					"%s is voiced as itself, always: %s" % [emotion, cues])
			_expect(resolver.cues(view, view, surface).is_empty(), "%s is voiced once" % emotion)
	var shout := {"event": "shouted", "thing": "", "point": null, "material": "", "family": "", "own": true}
	var glad := {"at": Vector2.ZERO, "events": [shout], "moment": {"kind": "joy", "target": ""}}
	var cues: Array = resolver.cues({}, glad, surface)
	_expect(cues.size() == 1 and cues[0].tone == "joy", "no angry shout under a glad face: %s" % [cues])
	var angry := {"at": Vector2.ZERO, "events": [shout], "moment": {"kind": "anger", "target": ""}}
	cues = resolver.cues({}, angry, surface)
	_expect(cues.size() == 1 and cues[0].groups == ["voice_frustrated_short"], "a shout carries the anger: %s" % [cues])
	var looking := {"moment": {"kind": "look", "target": "a"}}
	cues = resolver.cues({}, looking, surface)
	_expect(cues.size() == 1 and cues[0].kind == Resolver.QUIET, "a quiet look murmurs")


## The stage says what is shown even when another voice is still sounding.
func _the_voice_is_the_shown_one(look: Dictionary, folder: String, surface: Callable) -> void:
	var stage = Stage.new()
	root.add_child(stage)
	stage.build(look, folder, GroundPlan.read("res://content/first_island_ground.json"), surface)
	stage.set_muted(false, false)
	var chop := {"event": "struck_hard", "thing": "", "point": Vector2.ZERO, "material": "", "family": "", "own": true}
	var calm := {"at": Vector2.ZERO, "weather": "clear", "daylight": "day", "things": {}, "events": [], "moment": {}, "thought": {}}
	var before := calm
	for feeling in ["anger", "joy", "frustration"]:
		var view := calm.merged({"moment": {"kind": feeling, "target": ""}, "events": [chop]}, true)
		var said: int = stage.spoken.size()
		stage.hear(before, view)
		stage.advance(0.01, 1.0, Vector3.ZERO, 17.0, 0.0)
		var wanted: String = look.reactions[feeling].groups[0]
		_expect(stage.spoken.slice(said).has(wanted) and stage.spoken[-1] == wanted, "%s is heard at once: %s" % [feeling, stage.spoken])
		before = view
	stage.free()


## Long for a very strong feeling, or a fairly strong new one; short otherwise, and
## two long ones never close together.
func _long_lines_are_for_what_weighs(look: Dictionary, folder: String, surface: Callable) -> void:
	var stage = Stage.new()
	root.add_child(stage)
	stage.build(look, folder, GroundPlan.read("res://content/first_island_ground.json"), surface)
	stage.set_muted(false, false)
	var calm := {"at": Vector2.ZERO, "weather": "clear", "daylight": "day", "things": {}, "events": [], "moment": {}, "thought": {}, "feelings": {}}
	var said := func(strength: float, about: String, wait: float) -> String:
		stage.advance(wait, 1.0, Vector3.ZERO, 17.0, 0.0)
		var view := calm.merged({"moment": {"kind": "joy", "target": about}, "feelings": {"joy": {"strength": strength, "about": about}}}, true)
		stage.hear(calm, view)
		stage.advance(0.01, 1.0, Vector3.ZERO, 17.0, 0.0)
		return stage.spoken[-1]
	_expect(said.call(0.4, "a", 100.0) == "voice_joy_short", "a small joy is short, new as it is")
	_expect(said.call(0.6, "b", 100.0) == "voice_joy_aloud", "a fairly strong new one is long")
	_expect(said.call(0.6, "b", 100.0) == "voice_joy_short", "the same again is short")
	_expect(said.call(0.9, "b", 100.0) == "voice_joy_aloud", "a very strong one is long")
	_expect(said.call(0.9, "c", 10.0) == "voice_joy_short", "not two long ones close together")
	stage.free()


func _values_are_tuned_and_given_back() -> void:
	var tunables = Tunables.new()
	var data := {}
	var definitions: Array = Tunables.read_definitions()
	for definition in definitions:
		if not data.has(definition.file):
			data[definition.file] = JSON.parse_string(FileAccess.get_file_as_string("res://" + definition.file))
			tunables.add_file(definition.file, data[definition.file], definitions)
	_expect(tunables.items.size() == definitions.size(), "every tunable names a value there is")
	for item in tunables.items:
		_expect(item.default >= item.min and item.default <= item.max, "%s: its default is within its range" % item.id)
	var file := "content/sound_look.json"
	var before: float = data[file].step.db
	tunables.set_value("footsteps", before - 3.0)
	tunables.set_value("voice", 500.0)
	_expect(data[file].step.db == before - 3.0, "a change is written where it is read from")
	var text: Dictionary = JSON.parse_string(tunables.as_text())
	_expect(text[file].step.db == before - 3.0 and text[file].buses.Voice == tunables.item("voice").max, "the text holds the blocks of the files: %s" % [text])
	_expect(text[file].buses.has("World") and text[file].buses.has("Ambience"), "each block whole")
	var saved := FOLDER + "/tuning.json"
	_expect(tunables.save(saved), "it can be saved")
	tunables.reset()
	_expect(data[file].step.db == before, "and reset")
	tunables.load_saved(saved)
	_expect(data[file].step.db == before - 3.0, "and comes back")


## The one player of a layer never leaps across the listener as the camera moves.
func _a_layer_moves_smoothly() -> void:
	var plan = GroundPlan.read("res://content/first_island_ground.json")
	var places := PackedVector3Array()
	for point in plan.outline:
		places.append(Vector3(point.x, plan.height_at(point), point.y))
	var bounds := AABB(places[0], Vector3.ZERO)
	for place in places:
		bounds = bounds.expand(place)
	var last := Vector3.INF
	var steps := 400
	var worst := 0.0
	for index in steps + 1:
		var ears := bounds.position.lerp(bounds.end, index / float(steps)) + Vector3.UP * 6.0
		var side: Vector3 = Stage.emitter_for(places, ears) - ears
		if last != Vector3.INF:
			worst = maxf(worst, side.distance_to(last))
		last = side
	var stride := bounds.size.length() / steps
	_expect(worst < stride * 12.0, "it glides: a %.2f m step moves it at most %.2f m" % [stride, worst])


## A folder as the private one is laid out, with a few short silent files.
func _make_folder() -> String:
	var folder := ProjectSettings.globalize_path(FOLDER)
	DirAccess.make_dir_recursive_absolute(folder.path_join("assets/game"))
	var files: Array = []
	for id in ["step_sand_01", "step_sand_02", "step_rock_01", "hit_sand_01", "amb_surf_near_01", "rain_leaves_01", "voice_joy_short_01", "voice_frustrated_short_01", "voice_frustrated_aloud_01", "voice_effort_short_01", "voice_curious_aloud_01", "voice_joy_aloud_01"]:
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
