extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const WorldCommitResult = preload("res://src/domain/world/world_commit_result.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DriveProgressionService = preload("res://src/domain/cognition/drive_progression_service.gd")
const DriveCandidateDefinition = preload("res://src/domain/cognition/drive_candidate_definition.gd")
const DriveCandidateSource = preload("res://src/domain/cognition/drive_candidate_source.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const GroundedDriveConsequenceService = preload("res://src/application/simulation/grounded_drive_consequence_service.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

const PACK_PATH := "res://tests/headless/fixtures/need_island.json"
const CORE_IDS: Array[StringName] = [&"hunger", &"thirst", &"energy", &"comfort", &"stimulation"]

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS need_data_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL need_data_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_test_core_needs_come_from_data()
	_test_sixth_need_by_data_only()
	_test_thirst_is_relieved_by_data()
	_test_loader_rejects_invalid_needs()
	_completed = true


func _test_core_needs_come_from_data() -> void:
	var needs = NeedSet.core()
	_expect_equal(needs.ids(), CORE_IDS, "core needs, thirst included, in declared order")
	_expect_equal(needs.boredom_ids(), [&"stimulation"] as Array[StringName], "only stimulation is boredom")
	var drives = DriveState.new()
	_expect_equal(drives.need_ids(), CORE_IDS, "drive state defaults to the core needs")
	_expect_equal(drives.value(&"thirst"), 0.0, "thirst starts satisfied")


func _test_sixth_need_by_data_only() -> void:
	var content = _content()
	if content == null:
		return
	var needs = content.need_set()
	_expect_equal(needs.ids(), CORE_IDS + ([&"warmth"] as Array[StringName]), "pack need extends the core set")

	var definition = SimulationBootstrapDefinition.new(
		DomainId.place(&"beach"), [EntityBootstrapSeed.new(DomainId.entity(&"spring_1"), DomainId.entity_type(&"spring"), DomainId.place(&"beach"))],
		[], [], null, 1.0, {&"warmth": 0.5}
	)
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(DeterministicScenarioDefinition.new(&"sixth_need", 1, definition), content)
	_expect_true(boot.ok, "sixth need bootstraps through the common boundary")
	if not boot.ok:
		return
	var drives = boot.owners.drives
	_expect_equal(drives.value(&"warmth"), 0.5, "authored initial value")

	var progressed = DriveProgressionService.new(drives, needs.rates()).advance(20.0)
	_expect_true(is_equal_approx(drives.value(&"warmth"), 0.7), "sixth need progresses at its authored rate")
	_expect_equal(progressed.upward_band_crossings, [&"warmth"] as Array[StringName], "sixth need crosses its band")

	var seek = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_warmth")
	var candidates = DriveCandidateSource.new(drives, [DriveCandidateDefinition.new(&"warmth", seek)]).generate()
	_expect_equal(candidates.size(), 1, "sixth need proposes a candidate")

	var urgencies := {}
	for need_id in drives.need_ids():
		urgencies[need_id] = drives.urgency(need_id)
	var mind = DecisionMind.derive(urgencies, 0.5, 0.0, [], 0.0, needs.boredom_ids())
	_expect_true(mind.focus > 0.0, "a sixth bodily need occupies focus")

	var snapshot: Dictionary = SimulationSnapshotService.new().capture(
		boot.owners.entities, boot.owners.relations, boot.owners.wilson_world_state,
		boot.owners.beliefs, boot.owners.current_intention, drives
	)
	var restored = SimulationSnapshotService.new().restore(JSON.parse_string(JSON.stringify(snapshot)), needs)
	_expect_equal(restored.drives.need_ids(), needs.ids(), "restore keeps the sixth need")
	_expect_true(is_equal_approx(restored.drives.value(&"warmth"), drives.value(&"warmth")), "sixth need value survives the round trip")

	var relief = _relieve(content, boot, &"huddle", &"warmed")
	_expect_equal(relief.code, &"drive_consequence_applied", "sixth need is relieved by an authored action")
	_expect_true(is_equal_approx(drives.value(&"warmth"), 0.4), "authored amount is removed")

	var unknown = SimulationOwnerBootstrapper.new().bootstrap(definition)
	_expect_false(unknown.ok, "a need outside the set is rejected at bootstrap")
	_expect_equal(unknown.code, &"unknown_need", "rejection names the cause")


func _test_thirst_is_relieved_by_data() -> void:
	var content = _content()
	if content == null:
		return
	var definition = SimulationBootstrapDefinition.new(
		DomainId.place(&"beach"), [EntityBootstrapSeed.new(DomainId.entity(&"spring_1"), DomainId.entity_type(&"spring"), DomainId.place(&"beach"))],
		[], [], null, 1.0, {&"thirst": 0.9}
	)
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(DeterministicScenarioDefinition.new(&"thirst", 1, definition), content)
	_expect_true(boot.ok, "thirsty scenario bootstraps")
	if not boot.ok:
		return
	_expect_equal(_relieve(content, boot, &"drink", &"spilled").code, &"drive_consequence_no_match", "another outcome relieves nothing")
	_expect_equal(_relieve(content, boot, &"drink", &"drank").code, &"drive_consequence_applied", "drinking relieves thirst")
	_expect_true(is_equal_approx(boot.owners.drives.value(&"thirst"), 0.4), "relief comes from the drink's property")


func _test_loader_rejects_invalid_needs() -> void:
	var need := {"id": "warmth", "kind": "bodily", "rate_per_second": 0.01}
	var relief := {"need": "warmth", "action": "huddle", "event": "warmed", "amount": 0.3}
	_expect_rejected([need], [], "has nothing to relieve it", "a need nothing can relieve")
	_expect_rejected([need], [relief.merged({"need": "cold"}, true)], "unknown need cold", "relief of an unknown need")
	_expect_rejected([need], [relief.merged({"action": "nap"}, true)], "Missing action definition", "relief by an unknown action")
	_expect_rejected([need], [relief.merged({"event": "nothing"}, true)], "Missing event definition", "relief on an unknown event")
	_expect_rejected([need], [relief.merged({"property": "hydration_relief"}, true)], "exactly one of", "both amount and property")
	_expect_rejected([need], [relief.merged({"amount": 0.0}, true)], "within (0,1]", "relief amount must be positive")
	_expect_rejected([need.merged({"id": "hunger"}, true)], [relief], "duplicate_need_definition", "core ids cannot be redeclared")
	_expect_rejected([need.merged({"kind": "mood"}, true)], [relief], "need kind", "unknown need kind")
	_expect_rejected([need.merged({"rate_per_second": "fast"}, true)], [relief], "rate_per_second", "rate must be a number")


func _expect_rejected(needs: Array, reliefs: Array, needle: String, label: String) -> void:
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK_PATH))
	pack["needs"] = needs
	pack["need_reliefs"] = reliefs
	var result = ContentPackLoader.new().load_dictionary(pack)
	_expect_false(result.ok, label + " is rejected")
	if not result.ok:
		_expect_true((String(result.code) + str(result.diagnostics)).contains(needle), "%s names the cause: %s %s" % [label, result.code, result.diagnostics])


func _relieve(content, boot, action: StringName, event: StringName):
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"target", RuntimeWorldRef.entity(DomainId.entity(&"spring_1")))
	var service = GroundedDriveConsequenceService.new(boot.owners.drives, content.need_relief_definitions(), boot.runtime.world_query)
	var outcome = ActionOutcome.new(StringName("%s_%s" % [action, event]), DomainId.action(action), bindings, [], DomainId.event_definition(event))
	return service.apply_grounded(outcome, WorldCommitResult.new(true, [], []))


func _content():
	var result = ContentPackLoader.new().load_json(FileAccess.get_file_as_string(PACK_PATH))
	_expect_true(result.ok, "need pack loads: %s" % str(result.diagnostics))
	return result.value if result.ok else null


func _expect_true(actual: bool, label: String) -> void:
	if not actual:
		_failures.append("Expected true: %s" % label)


func _expect_false(actual: bool, label: String) -> void:
	if actual:
		_failures.append("Expected false: %s" % label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
