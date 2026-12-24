extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const PerceivableTagClaimSource = preload("res://src/application/simulation/perceivable_tag_claim_source.gd")

const ISLAND_PATH := "res://tests/headless/fixtures/content_island.json"
const ALL_PLACEMENTS := ["spring_1", "log_1", "coconut_1", "stone_1", "handle_1", "fibre_1", "bush_1"]

var _failures: Array[String] = []
var _completed := false
var _island_content = null

func _init() -> void:
	_run_tests()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS content_island_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL content_island_test: %d failure(s)" % _failures.size())
	quit(1)

func _run_tests() -> void:
	_test_island_content_loads_from_data()
	_test_island_scenario_bootstraps_through_common_boundary()
	_test_look_reveals_only_declared_look_tags()
	_test_handle_tags_require_handle_access()
	_test_closed_contents_yield_no_claim()
	_test_second_object_uses_the_same_rule_without_code()
	_test_loader_rejects_invalid_perceivable_declarations()
	_test_loader_rejects_invalid_layouts()
	_completed = true

func _test_island_content_loads_from_data() -> void:
	var content = _load_island_content()
	_expect_true(content.ok, "island content pack loads from data")
	if not content.ok:
		return
	var registry = content.value
	_expect_true(registry.is_sealed(), "island registry is sealed after load")
	for type_name in ["spring", "fallen_log", "coconut", "stone", "handle", "fibre", "berry_bush"]:
		_expect_true(registry.has_entity_definition(DomainId.entity_type(StringName(type_name))), "island declares %s" % type_name)
	var coconut = registry.get_entity_definition(DomainId.entity_type(&"coconut"))
	_expect_true(coconut.has_capability(DomainId.capability(&"container")), "coconut is a container by declaration")
	_expect_equal(coconut.get_base_property(DomainId.property(&"sealed")), true, "coconut is sealed by declaration")

func _test_island_scenario_bootstraps_through_common_boundary() -> void:
	var boot = _bootstrap_island()
	if boot == null:
		return
	var coconut = _ref("coconut_1")
	_expect_equal(boot.owners.entities.entities().size(), ALL_PLACEMENTS.size(), "island placements become authoritative entities")
	_expect_true(boot.runtime.world_query.has_authored_capability(coconut, DomainId.capability(&"container")), "bootstrapped coconut carries declared capability")
	_expect_equal(boot.runtime.world_query.get_quantity(coconut), 1.0, "bootstrapped coconut carries its stock as quantity")
	_expect_equal(boot.runtime.world_query.get_instance_property(coconut, DomainId.property(&"sealed")), true, "bootstrapped coconut is sealed")

func _test_look_reveals_only_declared_look_tags() -> void:
	var boot = _bootstrap_island()
	if boot == null:
		return
	var claims = _collect(boot, ["look"])
	_expect_equal(_describe(claims), _sorted([
		_property_line("spring_1", "container", true),
		_property_line("log_1", "absorbent", true),
		_property_line("log_1", "moisture", 0.0),
		_property_line("coconut_1", "container", true),
		_property_line("coconut_1", "sealed", true),
		_property_line("stone_1", "impact_surface", true),
		_property_line("bush_1", "edible", true),
	]), "look reveals only the look-declared capabilities and properties")

func _test_handle_tags_require_handle_access() -> void:
	var boot = _bootstrap_island()
	if boot == null:
		return
	var handled = _sorted([
		_property_line("coconut_1", "impact_surface", true),
		_property_line("stone_1", "graspable", true),
		_property_line("handle_1", "graspable", true),
		_property_line("fibre_1", "binding_component", true),
	])
	_expect_equal(_describe(_collect(boot, ["handle"])), handled, "handle reveals only handle-declared tags")
	_expect_true(_collect(boot, []).is_empty(), "no access route yields no claim")
	var looked = _describe(_collect(boot, ["look"]))
	var both = _describe(_collect(boot, ["look", "handle"]))
	_expect_equal(both, _sorted(looked + handled), "look and handle together reveal the union of their declarations")

func _test_closed_contents_yield_no_claim() -> void:
	var boot = _bootstrap_island()
	if boot == null:
		return
	# Every access route Wilson could have, including open: the coconut's water stock
	# (quantity 1.0) is never claimed, because contents are not a perceivable tag.
	var claims = _collect(boot, ["look", "handle", "open"])
	var only_property_claims := true
	var coconut_key = _ref("coconut_1").key()
	var coconut_claims := 0
	for claim in claims:
		if claim.kind != EpistemicClaim.Kind.PROPERTY:
			only_property_claims = false
		if claim.subject.key() == coconut_key:
			coconut_claims += 1
	_expect_true(only_property_claims, "island yields no quantity or relation claims, closed contents included")
	_expect_equal(coconut_claims, 3, "closed coconut yields exactly its three declared claims")
	_expect_equal(_ref("bush_1").key() in _subject_keys(claims), true, "declared bush tag still yields its claim")

func _test_second_object_uses_the_same_rule_without_code() -> void:
	var content = ContentPackLoader.new().load_dictionary({
		"schema_version": 1,
		"properties": [{"id": "sealed", "family": "boolean"}],
		"entities": [{
			"id": "cistern",
			"capabilities": ["container"],
			"base_properties": {"sealed": true},
			"perceivable": [
				{"capability": "container", "how": "look"},
				{"property": "sealed", "how": "look"},
			],
		}],
	})
	_expect_true(content.ok, "second object content loads")
	if not content.ok:
		return
	var layout = ScenarioLayoutLoader.new().load_dictionary({
		"schema_version": 1,
		"scenario": {
			"name": "second_object",
			"gameplay_seed": 1,
			"wilson_place": "beach",
			"placements": [{"id": "cistern_1", "type": "cistern", "place": "beach", "quantity": 2.0}],
		},
	})
	_expect_true(layout.ok, "second object layout loads")
	if not layout.ok:
		return
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value)
	_expect_true(boot.ok, "second object bootstraps through the common boundary")
	if not boot.ok:
		return
	var claims = PerceivableTagClaimSource.new(boot.runtime.world_query, boot.owners.entities, content.value).collect([_ref("cistern_1")], ["look"])
	_expect_equal(_describe(claims), _sorted([
		_property_line("cistern_1", "container", true),
		_property_line("cistern_1", "sealed", true),
	]), "a second container with the same tags is claimed with no code change")

func _test_loader_rejects_invalid_perceivable_declarations() -> void:
	_expect_false(_pack_with_entity({"capabilities": ["teleporter"]}).ok, "unknown capability is rejected at load")
	_expect_false(_pack_with_entity({"capabilities": ["container"], "perceivable": [{"capability": "container", "how": "taste"}]}).ok, "unknown perception route is rejected at load")
	_expect_false(_pack_with_entity({"capabilities": ["container"], "perceivable": [{"how": "look"}]}).ok, "perceivable tag needs a capability or property")
	_expect_false(_pack_with_entity({"capabilities": [], "perceivable": [{"capability": "container", "how": "look"}]}).ok, "perceivable capability must be held by the definition")
	_expect_false(_pack_with_entity({"capabilities": [], "perceivable": [{"property": "moisture", "how": "look"}]}).ok, "perceivable property must be defined")
	var open_route = _pack_with_entity({"capabilities": ["container"], "perceivable": [{"capability": "container", "how": "open"}]})
	_expect_true(open_route.ok, "open is an admitted perception route")

func _test_loader_rejects_invalid_layouts() -> void:
	var base_pack = _load_island_text_dict()
	base_pack.scenario.placements = [{"id": "spring_1", "type": "spring"}]
	_expect_false(ScenarioLayoutLoader.new().load_dictionary(base_pack).ok, "placement without place is rejected")
	var no_scenario = _load_island_text_dict()
	no_scenario.erase("scenario")
	_expect_false(ScenarioLayoutLoader.new().load_dictionary(no_scenario).ok, "layout without scenario is rejected")
	var future_schema = _load_island_text_dict()
	future_schema.schema_version = 2
	_expect_false(ScenarioLayoutLoader.new().load_dictionary(future_schema).ok, "unsupported layout schema is rejected")

func _pack_with_entity(entity: Dictionary):
	var record := {"id": "probe"}
	record.merge(entity)
	return ContentPackLoader.new().load_dictionary({
		"schema_version": 1,
		"properties": [],
		"entities": [record],
	})

func _load_island_text() -> String:
	return FileAccess.get_file_as_string(ISLAND_PATH)

func _load_island_text_dict() -> Dictionary:
	return JSON.parse_string(_load_island_text())

func _load_island_content():
	return ContentPackLoader.new().load_json(_load_island_text())

func _bootstrap_island():
	var content = _load_island_content()
	_expect_true(content.ok, "island content loads before bootstrap")
	if not content.ok:
		return null
	var layout = ScenarioLayoutLoader.new().load_json(_load_island_text())
	_expect_true(layout.ok, "island scenario layout loads from data")
	if not layout.ok:
		return null
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value)
	_expect_true(boot.ok, "island bootstraps through the common scenario boundary")
	if not boot.ok:
		return null
	_island_content = content.value
	return boot

func _collect(boot, modes: Array) -> Array:
	var subjects: Array = []
	for name in ALL_PLACEMENTS:
		subjects.append(_ref(name))
	return PerceivableTagClaimSource.new(boot.runtime.world_query, boot.owners.entities, _island_content).collect(subjects, modes)

func _ref(placement_id: String):
	return RuntimeWorldRef.new(RuntimeWorldRef.Kind.ENTITY, DomainId.entity(StringName(placement_id)))

func _subject_keys(claims: Array) -> Array:
	var keys: Array = []
	for claim in claims:
		keys.append(claim.subject.key())
	return keys

func _property_line(placement_id: String, property_name: String, value: Variant) -> String:
	return "%s|%d|%s|%s" % [_ref(placement_id).key(), EpistemicClaim.Kind.PROPERTY, property_name, str(value)]

func _describe(claims: Array) -> Array:
	var lines: Array = []
	for claim in claims:
		var semantic = "" if claim.semantic_id == null else String(claim.semantic_id.value)
		lines.append("%s|%d|%s|%s" % [claim.subject.key(), claim.kind, semantic, str(claim.value)])
	lines.sort()
	return lines

func _sorted(lines: Array) -> Array:
	var result := lines.duplicate()
	result.sort()
	return result

func _expect_true(actual: bool, label: String) -> void:
	if not actual:
		_failures.append("Expected true: %s" % label)

func _expect_false(actual: bool, label: String) -> void:
	if actual:
		_failures.append("Expected false: %s" % label)

func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
