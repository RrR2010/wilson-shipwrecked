extends SceneTree

# Starting knowledge of the scenario and of the chosen profile reaches a fresh
# production run through the same seeding as a scenario run, and persists.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const NewRunDefinition = preload("res://src/application/bootstrap/new_run_definition.gd")
const NewRunBootstrapService = preload("res://src/application/bootstrap/new_run_bootstrap_service.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const ProductNewRunGenerator = preload("res://src/application/bootstrap/product_new_run_generator.gd")
const ProductNewRunParameters = preload("res://src/application/bootstrap/product_new_run_parameters.gd")
const ProductWorldGenerationProfile = preload("res://src/application/bootstrap/product_world_generation_profile.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")
const RunRuntimeRestoreService = preload("res://src/infrastructure/persistence/run_runtime_restore_service.gd")

const FIXTURE := "res://tests/headless/fixtures/intuition_island.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS new_run_knowledge_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL new_run_knowledge_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = [{
		"id": "born_knowing", "curiosity": 0.5, "risk_tolerance": 0.5, "independence": 0.5, "pros": ["a"], "cons": ["b"],
		"knowledge": [{"action": "drink", "need": "energy", "confidence": 0.2, "expected_relief": 0.1}],
	}]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return
	_scenario_and_profile_knowledge_are_seeded_and_persist(content.value, layout.value)
	_a_generated_run_carries_its_profile_knowledge(content.value)
	_bad_knowledge_is_refused(content.value, layout.value)
	_completed = true


func _scenario_and_profile_knowledge_are_seeded_and_persist(content, scenario) -> void:
	var simulation = scenario.simulation
	simulation.profile_knowledge = content.get_wilson_profile_definition(&"born_knowing").knowledge
	var run = NewRunBootstrapService.new().bootstrap(NewRunDefinition.new(&"run", scenario.gameplay_seed, simulation), content)
	var development = DeterministicScenarioBootstrapService.new().bootstrap(scenario, content)
	_expect(run.ok and development.ok, "both bootstrap: %s %s" % [run.diagnostics, development.diagnostics])
	if not run.ok or not development.ok:
		return
	var known := _known(run.owners)
	_expect(known.has("drink act feels:thirst"), "scenario knowledge: %s" % [known])
	_expect_equal(known.get("drink act feels:energy"), 0.2, "profile knowledge")
	_expect_equal(str(run.owners.experience.to_record()), str(development.owners.experience.to_record()), "seeded as in a scenario run")
	print("TRACE new run knows %s" % [known])

	var owners = run.owners
	var snapshot = SimulationSnapshotService.new().capture(
		owners.entities, owners.relations, owners.wilson_world_state, owners.beliefs, owners.current_intention,
		owners.drives, owners.projects, owners.associations, owners.habits, owners.episodes, owners.presence,
		owners.environment, owners.dynamic_processes, owners.actors, owners.wilson_body_state,
		owners.actor_relationships, owners.run_random, owners.traits, owners.experience, owners.emotions, owners.suspicions
	)
	var restored = RunRuntimeRestoreService.new().restore(
		JSON.parse_string(JSON.stringify(snapshot)),
		JSON.parse_string(JSON.stringify(ActionExecutionSnapshotService.new().capture(run.runtime.action_execution))),
		content
	)
	_expect(restored.ok, "restores: %s %s" % [restored.code, restored.diagnostics])
	if restored.ok:
		_expect_equal(_known(restored.simulation), known, "persisted, not seeded twice")


func _a_generated_run_carries_its_profile_knowledge(content) -> void:
	var generated = ProductNewRunGenerator.new().generate(
		ProductNewRunParameters.new(&"run", 7, &"empty", 0.0, [], &"born_knowing"),
		ProductWorldGenerationProfile.new(&"empty", [DomainId.place(&"beach")]), content
	)
	_expect(generated.ok, "generates: %s" % [generated.diagnostics])
	if not generated.ok:
		return
	var run = NewRunBootstrapService.new().bootstrap(generated.definition, content)
	_expect(run.ok, "bootstraps: %s" % [run.diagnostics])
	if run.ok:
		_expect_equal(_known(run.owners), {"drink act feels:energy": 0.2}, "born with the profile's hunch")


func _bad_knowledge_is_refused(content, scenario) -> void:
	var simulation = scenario.simulation
	simulation.profile_knowledge = [{
		"action": &"fly", "need": &"thirst", "confidence": 0.2, "expected_relief": 0.1,
		"role": &"", "capability": &"", "property": &"", "value": "",
	}]
	var run = NewRunBootstrapService.new().bootstrap(NewRunDefinition.new(&"run", 1, simulation), content)
	_expect(not run.ok and run.code == &"unknown_knowledge_reference", "an unknown action is refused: %s" % run.code)


func _known(owners) -> Dictionary:
	var result := {}
	for line in owners.experience.hunches():
		for cue in line.weights:
			result["%s %s %s" % [line.action, cue, line.effect]] = line.weights[cue]
	return result


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
