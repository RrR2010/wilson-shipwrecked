extends SceneTree

## Renewal declared by content only (#128): a data pack is loaded, bootstrapped through
## the common scenario boundary and advanced by the composed World services.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")

const PACK_PATH := "res://tests/headless/fixtures/renewal_island.json"
const SEED := 7

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run_tests()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS renewal_content_pack_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL renewal_content_pack_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_tests() -> void:
	_test_rain_refills_declared_source_and_scarce_plants_are_unaffected()
	_test_declared_gates_and_chance()
	_test_loader_rejects_bad_renewal_records()
	_completed = true


func _test_rain_refills_declared_source_and_scarce_plants_are_unaffected() -> void:
	var both = _boot([["spring_1", "spring", 0], ["bush_1", "berry_bush", 0]])
	var plants_only = _boot([["bush_1", "berry_bush", 0]])
	if both == null or plants_only == null:
		return
	_advance(both, 1.0)
	_advance(plants_only, 1.0)
	_expect_float(_progress(both, "bush_1"), 1.5 * 100.0 / 600.0, "the scarce plant pool gets its own bounded boost")
	_advance(both, 99.0)
	_advance(plants_only, 99.0)
	_expect_equal(_quantity(both, "spring_1"), 0, "a dry source stays empty")
	_advance(both, 100.0)
	_advance(plants_only, 100.0)
	_expect_equal(_quantity(both, "spring_1"), 4, "rain refills the source")
	_expect_equal(_quantity(both, "bush_1"), _quantity(plants_only, "bush_1"), "plant stock is the same with or without the source")
	_expect_float(_progress(both, "bush_1"), _progress(plants_only, "bush_1"), "plant progress is the same with or without the source")


func _test_declared_gates_and_chance() -> void:
	var rows := [["fungus_1", "fungus", 0], ["fungus_2", "fungus", 0], ["log_1", "fallen_log", null], ["trap_1", "fish_trap", 0], ["trap_2", "fish_trap", 0]]
	var boot = _boot(rows, [["fungus_1", "log_1"]], {"trap_2": {"submerged": true}})
	if boot == null:
		return
	_advance(boot, 100.0)
	var expected := 0
	for attempt in range(10):
		if RunRandomState.keyed_unit(SEED, attempt, "renewal/log_fruiting/%s" % DomainId.entity(&"fungus_1").sort_key()) < 0.5:
			expected += 1
	_expect_equal(_quantity(boot, "fungus_1"), expected, "declared chance draws are keyed by the run seed")
	_expect_equal(_quantity(boot, "fungus_2"), 0, "declared partner gate holds without a partner")
	_expect_equal(_quantity(boot, "trap_1"), 0, "declared requirement holds while unmet")
	_expect_equal(_quantity(boot, "trap_2"), 1, "declared requirement lets the set trap catch")


func _test_loader_rejects_bad_renewal_records() -> void:
	var cases: Array = [
		["missing capacity", func(r): r[0].erase("capacity_property")],
		["unknown field", func(r): r[0]["chanse"] = 0.5],
		["rate not a number", func(r): r[0]["seconds_empty_to_full"] = "50"],
		["rate not positive", func(r): r[0]["seconds_empty_to_full"] = 0],
		["threshold out of range", func(r): r[1]["scarcity_threshold"] = 0.0],
		["boost below one", func(r): r[1]["max_multiplier"] = 0.5],
		["chance out of range", func(r): r[2]["chance"] = 1.5],
		["chance without counter", func(r): r[2].erase("cycle_property")],
		["undeclared capacity property", func(r): r[0]["capacity_property"] = "nowhere"],
		["capacity property not numeric", func(r): r[0]["capacity_property"] = "submerged"],
		["unknown capability", func(r): r[0]["required_capability"] = "drinkible"],
		["conditions not a list", func(r): r[0]["conditions"] = {}],
		["negative factor", func(r): r[0]["conditions"][0]["with"] = -1.0],
		["condition without factor", func(r): r[0]["conditions"][0].erase("without")],
		["condition no weather provides", func(r): r[0]["conditions"][0]["condition"] = "snow"],
		["partner without requirement", func(r): r[2]["partner"].erase("requirement")],
		["partner requirement on the wrong role", func(r): r[2]["partner"]["requirement"]["role"] = "subject"],
		["requirement on the wrong role", func(r): r[3]["requirement"]["role"] = "target"],
		["requirement on an undeclared property", func(r): r[3]["requirement"]["property"] = "nowhere"],
		["requirement value of the wrong type", func(r): r[3]["requirement"]["value"] = 3],
		["relation requirement with one role", func(r): r[3]["requirement"] = {"kind": "has_relation", "subject_role": "subject", "relation": "inside", "object_role": "other"}],
		["requirement with an unknown capability", func(r): r[2]["partner"]["requirement"]["capability"] = "soggy"],
		["duplicate id", func(r): r[1]["id"] = "rain_refill"],
	]
	for case in cases:
		var pack := _pack()
		case[1].call(pack["renewals"])
		_expect_true(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects: %s" % case[0])
	var no_weather := _pack()
	no_weather.erase("weather")
	no_weather.erase("weather_transitions")
	_expect_true(not ContentPackLoader.new().load_dictionary(no_weather).ok, "loader rejects conditions without any weather")


# --- helpers ------------------------------------------------------------------

func _pack() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(PACK_PATH))


## rows: [entity, type, quantity]; relations: [subject, object]
func _boot(rows: Array, relations: Array = [], overrides: Dictionary = {}):
	var content = ContentPackLoader.new().load_json(FileAccess.get_file_as_string(PACK_PATH))
	_expect_true(content.ok, "renewal pack loads: %s" % str(content.diagnostics))
	if not content.ok:
		return null
	var place = DomainId.place(&"island")
	var entity_seeds: Array = []
	for row in rows:
		var state := {}
		var authored: Dictionary = overrides.get(row[0], {})
		for property_name in authored:
			state[DomainId.property(StringName(property_name)).key()] = authored[property_name]
		entity_seeds.append(EntityBootstrapSeed.new(DomainId.entity(StringName(row[0])), DomainId.entity_type(StringName(row[1])), place, 0, state, row[2]))
	var relation_seeds: Array = []
	for pair in relations:
		relation_seeds.append(RelationBootstrapSeed.new(DomainId.relation_type(&"attached_to"), RuntimeWorldRef.entity(DomainId.entity(StringName(pair[0]))), RuntimeWorldRef.entity(DomainId.entity(StringName(pair[1])))))
	var simulation = SimulationBootstrapDefinition.new(place, entity_seeds, relation_seeds)
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(DeterministicScenarioDefinition.new(&"renewal_island", SEED, simulation), content.value)
	_expect_true(boot.ok, "scenario bootstraps: %s" % str(boot.diagnostics if not boot.ok else []))
	return boot if boot.ok else null


func _advance(boot, seconds: float) -> void:
	var result = boot.runtime.world_advance.advance(seconds, SimulationStepContext.new(&"step", seconds, seconds, null, []))
	_expect_equal(result.diagnostics.size(), 0, "no renewal diagnostics: %s" % str(result.diagnostics))


func _quantity(boot, label: String) -> int:
	return int(boot.owners.entities.get_quantity(DomainId.entity(StringName(label))))


func _progress(boot, label: String) -> float:
	return float(boot.runtime.world_query.get_instance_property(RuntimeWorldRef.entity(DomainId.entity(StringName(label))), DomainId.property(&"renewal_progress")))


func _expect_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _expect_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _expect_float(actual: float, expected: float, message: String) -> void:
	if not is_equal_approx(actual, expected):
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
