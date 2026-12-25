extends SceneTree

## The headless experience host advances the World it composed: weather changes,
## rain renews a source, grows a product and wears a covering, with no help from
## the test. Runs the study pack with few things and short authored durations.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

const PACK := "res://tools/decision_study/content/study_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const KEPT: Array[String] = ["puddle_1", "sail_1", "palm_1"]
const STEPS := 30

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS experience_rig_world_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL experience_rig_world_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	pack.scenario.placements = pack.scenario.placements.filter(func(placed): return KEPT.has(placed.id))
	for placed in pack.scenario.placements:
		if placed.id == "puddle_1":
			placed["quantity"] = 0
	# Clear for one second, then rain that lasts the whole run.
	for definition in pack.weather:
		definition.min_duration = 1 if definition.id == "clear" else 1000
		definition.max_duration = definition.min_duration
	pack.weather_transitions = pack.weather_transitions.filter(func(transition):
		return [transition.from, transition.to] in [["clear", "rain"], ["rain", "clear"], ["storm", "rain"], ["drought", "clear"]])
	for definition in pack.renewals:
		definition.seconds_empty_to_full = 5
	for definition in pack.growth:
		definition.seconds_per_attempt = 5
		definition.chance = 1.0

	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not (content.ok and layout.ok):
		return
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"), {})
	_expect(failure.is_empty(), "the run starts: %s" % failure)
	if not failure.is_empty():
		return
	var things: int = rig.owners.entities.entities().size()
	for index in range(STEPS):
		var trace = rig.step()
		for diagnostic in trace.stage_results[&"world_advance"].diagnostics:
			_failures.append("world advance: %s" % diagnostic)
	_expect(rig.owners.environment.weather == &"rain", "the weather turned: %s" % rig.owners.environment.weather)
	var puddle = rig.owners.entities.get_entity(DomainId.entity(&"puddle_1"))
	_expect(float(puddle.quantity) > 0.0, "the rain filled the puddle: %s" % puddle.quantity)
	var sail = DomainId.entity(&"sail_1")
	var integrity = rig.runtime.world_query.get_instance_property(
		preload("res://src/domain/core/runtime_world_ref.gd").entity(sail), DomainId.property(&"integrity"))
	_expect(float(integrity) < 1.0, "the rain wore the sail: %s" % integrity)
	_expect(rig.owners.entities.entities().size() > things, "something grew")
	_completed = true


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
