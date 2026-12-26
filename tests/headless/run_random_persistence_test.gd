extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

var _failures: Array[String] = []


func _init() -> void:
	_run_test()
	if _failures.is_empty():
		print("PASS run_random_persistence_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL run_random_persistence_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_test() -> void:
	var island = DomainId.place(&"random_island")
	var seed_value := 9007199254740993
	var definition = SimulationBootstrapDefinition.new(island)
	var boot = SimulationOwnerBootstrapper.new().bootstrap(definition, RunRandomState.new(seed_value, 7))
	_expect_true(boot.ok, "bootstrap accepts a persisted run random state")
	if not boot.ok:
		return
	_expect_equal(boot.owners.run_random.run_seed, seed_value, "bootstrap keeps the exact run seed")
	_expect_equal(boot.owners.run_random.decision_number, 7, "bootstrap keeps the decision counter")
	var expected_draw: float = boot.owners.run_random.unit("hunger:eat")

	var snapshots = SimulationSnapshotService.new()
	var snapshot = _capture(snapshots, boot.owners)
	_expect_equal(int(snapshot.get("schema_version", -1)), SimulationSnapshotService.SCHEMA_VERSION, "snapshot uses the current schema")
	_expect_equal(int(snapshot.get("schema_version", -1)), 28, "run random state bumps the simulation snapshot schema past the run random version")

	var json_text := JSON.stringify(snapshot)
	var decoded = JSON.parse_string(json_text)
	_expect_true(decoded is Dictionary, "snapshot survives JSON parsing")
	if not (decoded is Dictionary):
		return
	var restored = snapshots.restore(decoded)
	_expect_equal(restored.run_random.run_seed, seed_value, "JSON round trip keeps a seed above 2^53 exactly")
	_expect_equal(restored.run_random.decision_number, 7, "JSON round trip keeps the decision counter")
	_expect_equal(restored.run_random.unit("hunger:eat"), expected_draw, "restored state draws the same number for the same key")
	_expect_true(restored.run_random != boot.owners.run_random, "restore creates a fresh run random owner")

	# A counter advanced before capture is what a restored run continues from.
	boot.owners.run_random.advance_decision()
	var advanced = _capture(snapshots, boot.owners)
	var advanced_restored = snapshots.restore(JSON.parse_string(JSON.stringify(advanced)))
	_expect_equal(advanced_restored.run_random.decision_number, 8, "advanced decision counter survives snapshot round trip")
	_expect_equal(advanced_restored.run_random.unit("hunger:eat"), RunRandomState.keyed_unit(seed_value, 8, "hunger:eat"), "restored draw uses the advanced decision number")

	var negative_seed := -123456789012345678
	var negative_boot = SimulationOwnerBootstrapper.new().bootstrap(definition, RunRandomState.new(negative_seed, 0))
	var negative_snapshot = JSON.parse_string(JSON.stringify(_capture(snapshots, negative_boot.owners)))
	var negative_restored = snapshots.restore(negative_snapshot)
	_expect_equal(negative_restored.run_random.run_seed, negative_seed, "negative seed survives JSON round trip exactly")


func _capture(snapshots, owners) -> Dictionary:
	return snapshots.capture(
		owners.entities,
		owners.relations,
		owners.wilson_world_state,
		owners.beliefs,
		owners.current_intention,
		owners.drives,
		owners.projects,
		owners.associations,
		owners.habits,
		owners.episodes,
		owners.presence,
		owners.environment,
		owners.dynamic_processes,
		owners.actors,
		owners.wilson_body_state,
		owners.actor_relationships,
		owners.run_random
	)


func _expect_true(condition: bool, label: String) -> void:
	if not condition:
		_failures.append("Expected true: %s" % label)


func _expect_equal(actual, expected, label: String) -> void:
	if actual != expected:
		_failures.append("Expected %s, got %s: %s" % [str(expected), str(actual), label])
