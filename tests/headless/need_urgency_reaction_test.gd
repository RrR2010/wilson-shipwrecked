extends SceneTree

## Needs advance inside the orchestrator's drive stage, so a need that crosses an
## urgency band makes Wilson reconsider in that same step, not at the next
## periodic review.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PACK := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"
## Hunger rises 0.003 a step, so it turns pressing (0.55) on step 4.
const START_HUNGER := 0.5465
const RATE_PER_STEP := 0.001
const CROSSING_STEP := 4

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS need_urgency_reaction_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL need_urgency_reaction_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	# No food about, or he would have eaten before it asks.
	pack.scenario.placements = pack.scenario.placements.filter(func(placed): return placed.type != "berry_bush")
	var text := JSON.stringify(pack)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	_expect(content.ok, "content loads: %s" % [content.diagnostics])
	if not content.ok:
		return
	var rig = ExperienceRig.new()
	var failure: String = rig.start(
		content.value, ScenarioLayoutLoader.new().load_json(text).value, 11,
		content.value.get_wilson_profile_definition(&"explorer"), {&"hunger": START_HUNGER}
	)
	_expect(failure.is_empty(), "the rig starts: %s" % failure)
	if not failure.is_empty():
		return

	for step in range(1, CROSSING_STEP + 1):
		var trace = rig.step()
		var triggers: Array = trace.stage_results[&"reconsideration_triggers"]
		var urgent := triggers.has(ReconsiderationGate.Trigger.DRIVE_URGENCY_CHANGE)
		_expect(trace.stage_results.get(&"drive_progression") != null, "step %d advances needs inside the cycle" % step)
		_expect(urgent == (step == CROSSING_STEP), "step %d raises the urgency trigger only on the crossing: %s" % [step, triggers])
		if step == 1:
			var hunger: float = rig.owners.drives.value(&"hunger")
			_expect(is_equal_approx(hunger, START_HUNGER + RATE_PER_STEP), "needs advance once a step: %f" % hunger)
		if step == CROSSING_STEP:
			_expect(trace.stage_results.get(&"decision") != null, "he reconsiders on the crossing step")
	_completed = true


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
