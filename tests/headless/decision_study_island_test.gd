extends SceneTree

## The study pack of the decision-space study (tools/decision_study/content) loads
## and composes a run for every authored profile, and one short run uses several of
## its food and water sources. The rest of the pack is only loaded here, not
## exercised. `-- --report` prints what the run did.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")

const PACK := "res://tools/decision_study/content/study_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const START_NEEDS := {&"hunger": 0.6, &"thirst": 0.7, &"stimulation": 0.6}
## Long enough to use several sources; a step on this pack costs about 0.1 s.
const STEPS := 24
const PLAYED := &"explorer"
## The rig's own world never advances, so the test advances it: weather, renewal
## and growth, this many steps at a time.
const WORLD_EVERY := 10

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS decision_study_island_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL decision_study_island_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var report := OS.get_cmdline_user_args().has("--report")
	var text := FileAccess.get_file_as_string(PACK)
	var pack = JSON.parse_string(text)
	var profiles = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))
	_expect(pack is Dictionary and profiles is Dictionary, "the pack and the profiles are JSON objects")
	if not (pack is Dictionary and profiles is Dictionary):
		return
	pack["profiles"] = profiles["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	_expect(content.ok, "content loads: %s" % [content.diagnostics])
	if not content.ok:
		return

	for record in profiles["profiles"]:
		if _start(content.value, text, StringName(record["id"])) == null:
			return

	var rig = _start(content.value, text, PLAYED)
	if rig == null:
		return
	var used := {}
	var acts := {}
	for index in range(STEPS):
		rig.step()
		for learned in rig.recorder.last_recorded:
			var thing: StringName = learned.kinds.get(&"target", learned.kinds.get(&"component", &""))
			var line := "%s %s -> %s" % [learned.action, thing, learned.outcome]
			acts[line] = acts.get(line, 0) + 1
			if learned.outcome == &"ate" or learned.outcome == &"drank":
				used[thing] = true
		if index % WORLD_EVERY == WORLD_EVERY - 1:
			_advance_world(rig, WORLD_EVERY * ExperienceRig.STEP_SECONDS)
	_expect(used.size() >= 2, "more than one source fed or watered him: %s" % [used.keys()])
	if report:
		var lines: Array = acts.keys()
		lines.sort()
		print("\n".join(lines.map(func(line): return "%s x%d" % [line, acts[line]])))
		print("sources used: %s" % [used.keys()])
	_completed = true


## A run over its own reading of the scenario, which a run writes into.
func _start(content, text: String, profile: StringName):
	var layout = ScenarioLayoutLoader.new().load_json(text)
	_expect(layout.ok, "scenario loads: %s" % [layout.diagnostics])
	if not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content, layout.value, 5, content.get_wilson_profile_definition(profile), START_NEEDS)
	_expect(failure.is_empty(), "%s starts: %s" % [profile, failure])
	return rig if failure.is_empty() else null


func _advance_world(rig, seconds: float) -> void:
	var step := SimulationStepContext.new(&"study_world", seconds, seconds, null, [], [])
	var result = rig.runtime.world_advance.advance(seconds, step)
	rig.runtime.derived_invalidator.apply(result.change_set)
	for diagnostic in result.diagnostics:
		_failures.append("world advance: %s" % diagnostic)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
