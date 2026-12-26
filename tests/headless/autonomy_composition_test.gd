extends SceneTree

## The composition of the autonomous loop lives in src/: any host that gives it a
## bootstrapped run and a motion port gets the same choices as the headless rig,
## and a save is captured from the owner set by name.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const AutonomyComposition = preload("res://src/application/simulation/autonomy_composition.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const HeadlessMotion = preload("res://tools/experience_trace/headless_motion.gd")
const CoarseLocation = preload("res://tools/experience_trace/coarse_location.gd")

## Has other actors, so location perception is composed too.
const PACK := "res://tests/headless/fixtures/theft_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const NEEDS := {&"hunger": 0.6, &"thirst": 0.7, &"stimulation": 0.6}
const SEED := 5
const STEPS := 20

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS autonomy_composition_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL autonomy_composition_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var text := JSON.stringify(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	_expect(content.ok, "content loads: %s" % [content.diagnostics])
	if not content.ok:
		return
	_expect(content.value.has_actor_profiles(), "the pack has other actors")
	var profile = content.value.get_wilson_profile_definition(&"explorer")

	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, ScenarioLayoutLoader.new().load_json(text).value, SEED, profile, NEEDS)
	_expect(failure.is_empty(), "the rig starts: %s" % failure)

	var definition = ScenarioLayoutLoader.new().load_json(text).value
	definition.simulation.traits = profile.create_traits()
	definition.simulation.profile_knowledge = profile.knowledge
	definition.simulation.profile_memories = profile.memories
	definition.simulation.drive_values = NEEDS.duplicate()
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(
		DeterministicScenarioDefinition.new(definition.scenario_name, SEED, definition.simulation), content.value
	)
	_expect(boot.ok, "the run bootstraps: %s" % [boot.diagnostics])
	if not (failure.is_empty() and boot.ok):
		return
	var motion = HeadlessMotion.new()
	var composition = AutonomyComposition.new(
		content.value, boot.owners, boot.runtime, motion, CoarseLocation.View.new(boot.runtime.world_query, boot.owners.entities)
	)

	var chosen := 0
	for index in range(STEPS):
		rig.step()
		motion.tick()
		composition.step()
		var expected := _choice(rig.router.last_record)
		var actual := _choice(composition.router.last_record)
		_expect(expected == actual, "step %d chooses alike: %s / %s" % [index, expected, actual])
		if not actual.is_empty():
			chosen += 1
	_expect(chosen > 0, "he chose something")
	_expect(composition.clock == STEPS, "the composition counts its steps: %d" % composition.clock)
	var saved := _saved(composition.owners)
	_expect(saved == _saved(rig.owners), "both runs save alike")

	# A restored owner set names the body differently and saves by the same call.
	var copy = rig.restored_copy()
	_expect(copy != null and _saved(copy.owners) == saved, "the restored run saves alike")
	_completed = true


func _choice(record) -> String:
	if record == null or record.winner == null:
		return ""
	return "%s %s" % [record.winner.stable_key(), record.verdict]


func _saved(owners) -> String:
	return JSON.stringify(SimulationSnapshotService.new().capture_owners(owners))


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
