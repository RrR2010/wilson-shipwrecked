extends SceneTree

## The statistics panel: it adds up samples right, every id of the content has words,
## the G key shows it, the report is copied and saved, and reading a run for it
## changes nothing in the run.
##
## Example: godot --headless --path . --script tests/headless/stats_panel_test.gd
## With `-- --steps=20000` the scene part watches a longer life.

const Stats = preload("res://src/infrastructure/presentation/stats/run_stats.gd")
const Report = preload("res://src/infrastructure/presentation/stats/stats_report.gd")
const Words = preload("res://src/infrastructure/presentation/diorama/diorama_words.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const SCENE := "res://scenes/first_island.tscn"

var _failures: Array[String] = []


func _initialize() -> void:
	await _run()
	if _failures.is_empty():
		print("PASS stats_panel_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL stats_panel_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_adds_up()
	_the_series_stays_bounded()
	_measures_the_rhythm()
	await _in_the_scene()


## A sample as StatsProbe gives it, with `over` on top of a quiet one.
func _sample(seconds: float, over: Dictionary = {}) -> Dictionary:
	return {
		"seconds": seconds, "activity": "idle", "needs": {&"wish": 0.2}, "vitality": 1.0, "affect": {}, "feelings": {},
		"weather": "calm", "place": "here", "running": {}, "outcomes": [], "events": [], "works": {},
	}.merged(over, true)


func _adds_up() -> void:
	var stats = Stats.new({"theft_events": ["took"], "blow_events": ["hit"], "given_events": ["kicked"], "high_need": 0.7})
	var theft := {"event": "took", "mine": false, "by": "bird", "target": "nut", "source": "", "on_him": false, "from": "hand"}
	var blow := {"event": "hit", "mine": false, "by": "", "target": "wilson", "source": "nut", "on_him": true, "from": ""}
	stats.add(_sample(0.0))
	stats.add(_sample(1.0, {"running": {"id": "a", "act": "dig"}, "activity": "act:dig"}))
	stats.add(_sample(2.0, {"outcomes": [{"id": "a", "act": "dig", "result": "found"}], "events": [theft], "vitality": 0.9}))
	stats.add(_sample(3.0, {"running": {"id": "b", "act": "dig"}, "needs": {&"wish": 0.8}, "place": "there"}))
	stats.add(_sample(4.0, {"events": [blow], "works": {"hut": {"state": "active", "parts": 1}}, "affect": {"joy": 0.9}}))
	stats.add(_sample(5.0, {"works": {"hut": {"state": "completed", "parts": 3}}, "weather": "wet"}))
	_expect(is_equal_approx(stats.seconds, 5.0), "time adds up: %s" % stats.seconds)
	_expect(is_equal_approx(stats.activity["act:dig"] + stats.activity["idle"], 5.0), "all of it is in some activity")
	_expect(stats.actions == {"dig": {"found": 1, "interrupted": 1}}, "results by act: %s" % stats.actions)
	_expect(stats.thefts == {"bird|hand": 1} and stats.blows == {"nut": 1}, "thefts and blows: %s %s" % [stats.thefts, stats.blows])
	_expect(is_equal_approx(stats.health_lost, 0.1), "health lost: %s" % stats.health_lost)
	_expect(stats.places["there"].visits == 1 and stats.places["here"].visits == 2, "visits: %s" % stats.places)
	_expect(stats.works["hut"].completed == 1 and stats.works["hut"].parts == 3, "works: %s" % stats.works)
	_expect(stats.feelings["joy"].times == 1, "feelings: %s" % stats.feelings)
	_expect(is_equal_approx(stats.needs["wish"].high, 1.0), "time with a high need: %s" % stats.needs)
	var kinds: Array = stats.log.map(func(entry): return entry[1])
	for kind in ["theft", "blow", "work", "place", "feeling", "weather"]:
		_expect(kinds.has(kind), "the timeline tells a %s: %s" % [kind, kinds])


## A life written by hand, a sample a second, with each measure known in advance.
func _measures_the_rhythm() -> void:
	var stats = Stats.new({
		"rhythm": {"asleep_acts": ["nap"], "one_activity_acts": ["eat"], "body_needs": ["wish"], "long_walk_seconds": 3, "hole_seconds": 6, "long_hole_seconds": 10},
		"face": {"faces": {"joy": {}, "fear": {}, "neutral": {}, "happy": {}, "low": {}}, "face_from": 0.2,
			"grades": {"strong_from": 2.0, "soft_below": 0.0},
			"mood": {"full_at": 1.0, "happy": {}, "low": {}, "low_needs": {}}},
	})
	var at := [0.0]
	var live := func(seconds: int, over: Dictionary) -> void:
		for second in seconds:
			at[0] += 1.0
			stats.add(_sample(at[0], over))
	stats.add(_sample(0.0))
	# A walk for little, then one for a pressing need.
	live.call(4, {"activity": "walk"})
	live.call(1, {})
	live.call(4, {"activity": "walk", "needs": {&"wish": 0.9}})
	live.call(1, {"moment": "look", "activity": "moment:look"})
	# Twelve quiet seconds, then two feelings of which only the stronger shows.
	live.call(12, {})
	live.call(1, {"affect": {"joy": 0.9, "fear": 0.5}})
	live.call(10, {"activity": "act:nap"})
	# The same dig three times with the same result, and two meals that count as one.
	for index in 3:
		var dig := {"id": "d%d" % index, "act": "dig", "target": "x"}
		live.call(1, {"running": dig, "outcomes": [dig.merged({"result": "found"})]})
	for index in 2:
		live.call(1, {"running": {"id": "e%d" % index, "act": "eat", "target": "y"}})
	var rhythm = stats.rhythm
	_expect(is_equal_approx(rhythm.walked, 8.0) and is_equal_approx(rhythm.awake, at[0] - 10.0), "walking while awake: %s of %s" % [rhythm.walked, rhythm.awake])
	_expect(rhythm.long_walks == 2 and rhythm.little_walks == 1, "long walks: %d, for little %d" % [rhythm.long_walks, rhythm.little_walks])
	var quiet: Dictionary = rhythm.quiet_stretches()
	_expect(quiet.holes == 2 and quiet.long == 1 and quiet.top[0][0] == 12.0, "quiet stretches: %s" % quiet)
	_expect(rhythm.acts == 4 and rhythm.repeats == 2 and rhythm.thirds == 1 and rhythm.stale == 1 and rhythm.streaks == {"dig": 3},
		"repeats: %s" % [[rhythm.acts, rhythm.repeats, rhythm.thirds, rhythm.stale, rhythm.streaks]])
	_expect(rhythm.felt == {"joy": 1, "fear": 1} and rhythm.shown == {"joy": 1}, "on screen: %s of %s" % [rhythm.shown, rhythm.felt])


func _the_series_stays_bounded() -> void:
	var stats = Stats.new()
	for second in 20000:
		stats.add(_sample(float(second)))
	_expect(stats.series.size() <= Stats.SERIES_SIZE, "the series is capped: %d" % stats.series.size())
	_expect(stats.series[0][0] == 0.0 and stats.series[-1][0] > 19000.0, "and still covers the whole run")
	_expect(stats.log.size() <= Stats.LOG_SIZE, "the log is capped")


func _in_the_scene() -> void:
	var steps := 600
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--steps="):
			steps = int(argument.trim_prefix("--steps="))
	var scene = load(SCENE).instantiate()
	root.add_child(scene)
	await process_frame
	scene.set_process(false)
	_expect(not scene.view.is_empty(), "the scene starts its run")
	if scene.view.is_empty():
		return
	for index in steps:
		scene.step_now()
	scene.settle()
	var panel = scene.statistics
	var stats = panel.stats
	_expect(is_equal_approx(stats.seconds, scene.view.seconds), "every step was counted: %s of %s" % [stats.seconds, scene.view.seconds])
	_expect(not stats.actions.is_empty() and not stats.needs.is_empty() and not stats.places.is_empty(), "a life leaves numbers")
	# Reading a run for the panel leaves it as it was.
	var before := _state(scene.run)
	panel.read(scene.run, null, scene.view, scene.view)
	_expect(_state(scene.run) == before, "reading changes nothing")
	_every_id_has_words(scene)
	await _the_key_shows_it(scene, panel)
	# The scene notes its own missing words too; only what the report asks for counts here.
	scene.words.missing.clear()
	var told: String = panel.report()
	for tab in Report.TABS:
		_expect(told.contains("## " + scene.words.of("stats", "tab_" + tab)), "the report has %s" % tab)
	panel.copy()
	var path: String = panel.save()
	_expect(path != "" and FileAccess.get_file_as_string(path) == panel.report(), "the report is saved: %s" % path)
	if path != "":
		DirAccess.remove_absolute(path)
	_expect(scene.words.missing.is_empty(), "words for everything told, without: %s" % [scene.words.missing.keys()])
	if "--print" in OS.get_cmdline_user_args():
		print(told)
	scene.free()


func _every_id_has_words(scene) -> void:
	var content = scene.run.content
	var pack: Dictionary = ContentPackLoader.read(scene.pack_path)
	for event in pack.events:
		scene.words.of("results", event.id)
	for project in pack.projects:
		scene.words.of("works", project.id)
	for place in content.place_definitions():
		scene.words.of("places", String(place.id.value))


func _the_key_shows_it(scene, panel) -> void:
	_expect(not panel.visible, "hidden until asked for")
	_press(KEY_G)
	await process_frame
	_expect(panel.visible, "G shows it")
	for tab in Report.TABS:
		panel.show_tab(tab)
		await process_frame
		await process_frame
		_expect(not panel.view.blocks.is_empty() and panel.view.custom_minimum_size.y > 0.0, "%s draws something" % tab)
	_press(KEY_T)
	await process_frame
	_expect(not panel.visible and scene.tuning.visible, "T swaps it for the tuning panel")
	_press(KEY_G)
	await process_frame
	_expect(panel.visible and not scene.tuning.visible, "and G swaps back")
	_press(KEY_ESCAPE)
	await process_frame
	_expect(not panel.visible, "Esc closes it")


func _press(key: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = key
	event.physical_keycode = key
	event.pressed = true
	root.push_input(event)


func _state(run) -> String:
	return JSON.stringify(SimulationSnapshotService.new().capture_owners(run.owners))


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
