extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const PerceivableTagClaimSource = preload("res://src/application/simulation/perceivable_tag_claim_source.gd")

## #152: an object inherits behaviour from its single material. Composition happens at
## content load; these tests use inline authored data only, never a scene object.

var _failures: Array[String] = []
var _completed := false

func _init() -> void:
	_run_tests()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS material_composition_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL material_composition_test: %d failure(s)" % _failures.size())
	quit(1)

func _run_tests() -> void:
	_test_second_object_inherits_behaviour_from_material_alone()
	_test_inherited_behaviour_reaches_perception_through_common_bootstrap()
	_test_object_adds_numeric_values_clamped_to_bounds()
	_test_object_adds_and_removes_inherited_tags()
	_test_object_replaces_whole_tag_sets()
	_test_object_base_property_replaces_material_value()
	_test_object_without_material_is_unchanged()
	_test_material_definition_is_queryable()
	_test_loader_rejects_unknown_material()
	_test_loader_rejects_invalid_tag_composition()
	_test_loader_rejects_invalid_property_composition()
	_test_loader_rejects_invalid_material_declarations()
	_test_loader_rejects_adjustments_without_material()
	_completed = true

func _test_second_object_inherits_behaviour_from_material_alone() -> void:
	var content = _compose_pack(_pack([
		{"id": "fallen_log", "material": "soaked_timber"},
		{"id": "driftwood_plank", "material": "soaked_timber"},
	]))
	_expect_true(content.ok, "material and two material-only objects load")
	if not content.ok:
		return
	var registry = content.value
	for type_name in ["fallen_log", "driftwood_plank"]:
		var definition = registry.get_entity_definition(DomainId.entity_type(StringName(type_name)))
		_expect_equal(definition.material_id.sort_key() if definition.material_id != null else "", "MaterialId:soaked_timber", "%s records its one material" % type_name)
		_expect_true(definition.has_capability(DomainId.capability(&"absorbent")), "%s inherits absorbent" % type_name)
		_expect_true(definition.has_capability(DomainId.capability(&"structural_member")), "%s inherits structural_member" % type_name)
		_expect_true(definition.has_category(DomainId.category(&"wood")), "%s inherits wood category" % type_name)
		_expect_equal(definition.get_base_property(DomainId.property(&"moisture")), 0.5, "%s inherits moisture" % type_name)
		_expect_equal(definition.get_base_property(DomainId.property(&"hardness")), 4.0, "%s inherits hardness" % type_name)
		_expect_equal(definition.perceivable_tags().size(), 2, "%s inherits both perceivable tags" % type_name)

func _test_inherited_behaviour_reaches_perception_through_common_bootstrap() -> void:
	var content = _compose_pack(_pack([
		{"id": "fallen_log", "material": "soaked_timber"},
		{"id": "driftwood_plank", "material": "soaked_timber"},
	]))
	if not content.ok:
		_expect_true(false, "content for bootstrap loads")
		return
	var layout = ScenarioLayoutLoader.new().load_dictionary({
		"schema_version": 1,
		"scenario": {
			"name": "material_pair",
			"gameplay_seed": 152,
			"wilson_place": "beach",
			"placements": [
				{"id": "log_1", "type": "fallen_log", "place": "beach"},
				{"id": "plank_1", "type": "driftwood_plank", "place": "beach"},
			],
		},
	})
	_expect_true(layout.ok, "material pair layout loads")
	if not layout.ok:
		return
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value)
	_expect_true(boot.ok, "material pair bootstraps through the common boundary")
	if not boot.ok:
		return
	_expect_true(boot.runtime.world_query.has_authored_capability(_ref("plank_1"), DomainId.capability(&"absorbent")), "bootstrapped plank carries the material capability")
	_expect_equal(boot.runtime.world_query.get_instance_property(_ref("plank_1"), DomainId.property(&"moisture")), 0.5, "bootstrapped plank carries the material property")
	var claims = PerceivableTagClaimSource.new(boot.runtime.world_query, boot.owners.entities, content.value).collect([_ref("log_1"), _ref("plank_1")], ["look"])
	_expect_equal(_describe(claims), _sorted([
		_property_line("log_1", "absorbent", true),
		_property_line("log_1", "moisture", 0.5),
		_property_line("plank_1", "absorbent", true),
		_property_line("plank_1", "moisture", 0.5),
	]), "both material-only objects reveal the material's look tags with no object code")

func _test_object_adds_numeric_values_clamped_to_bounds() -> void:
	var content = _compose_pack(_pack([
		{"id": "puddle_log", "material": "soaked_timber", "add_properties": {"moisture": 0.8}},
		{"id": "dry_plank", "material": "soaked_timber", "subtract_properties": {"moisture": 0.7}},
		{"id": "stiff_plank", "material": "soaked_timber", "add_properties": {"hardness": 2.5}},
		{"id": "plain_log", "material": "soaked_timber"},
	]))
	_expect_true(content.ok, "numeric adjustments load")
	if not content.ok:
		return
	var registry = content.value
	_expect_equal(_prop(registry, "puddle_log", "moisture"), 1.0, "added moisture clamps to the upper bound")
	_expect_equal(_prop(registry, "dry_plank", "moisture"), 0.0, "subtracted moisture clamps to the lower bound")
	_expect_equal(_prop(registry, "stiff_plank", "hardness"), 6.5, "added hardness composes numerically")
	_expect_equal(_prop(registry, "plain_log", "moisture"), 0.5, "an unadjusted object still inherits the material value")
	_expect_equal(registry.get_material_definition(DomainId.material(&"soaked_timber")).get_base_property(DomainId.property(&"moisture")), 0.5, "the material itself is not changed by its objects")

func _test_object_adds_and_removes_inherited_tags() -> void:
	var content = _compose_pack(_pack([
		{
			"id": "tar_plank",
			"material": "soaked_timber",
			"capabilities": ["graspable"],
			"remove_capabilities": ["absorbent"],
			"categories": ["tool"],
			"remove_categories": ["wood"],
			"remove_perceivable": [{"capability": "absorbent", "how": "look"}],
		},
		{"id": "plain_log", "material": "soaked_timber"},
	]))
	_expect_true(content.ok, "tag additions and removals load")
	if not content.ok:
		return
	var tar = content.value.get_entity_definition(DomainId.entity_type(&"tar_plank"))
	_expect_true(tar.has_capability(DomainId.capability(&"graspable")), "object-added capability is held")
	_expect_false(tar.has_capability(DomainId.capability(&"absorbent")), "object-removed inherited capability is gone")
	_expect_true(tar.has_capability(DomainId.capability(&"structural_member")), "unremoved inherited capability is kept")
	_expect_true(tar.has_category(DomainId.category(&"tool")), "object-added category is held")
	_expect_false(tar.has_category(DomainId.category(&"wood")), "object-removed inherited category is gone")
	_expect_equal(tar.perceivable_tags().size(), 1, "removed inherited perceivable tag is gone")
	var plain = content.value.get_entity_definition(DomainId.entity_type(&"plain_log"))
	_expect_true(plain.has_capability(DomainId.capability(&"absorbent")), "removing a tag on one object leaves another object's inheritance intact")
	_expect_true(plain.has_category(DomainId.category(&"wood")), "removed category on one object leaves another object's inheritance intact")

func _test_object_replaces_whole_tag_sets() -> void:
	var content = _compose_pack(_pack([
		{
			"id": "millstone",
			"material": "soaked_timber",
			"replace_capabilities": true,
			"capabilities": ["impact_surface"],
			"replace_categories": true,
			"categories": ["stone"],
			"replace_perceivable": true,
			"perceivable": [{"capability": "impact_surface", "how": "look"}],
		},
	]))
	_expect_true(content.ok, "whole-set replacement loads")
	if not content.ok:
		return
	var stone = content.value.get_entity_definition(DomainId.entity_type(&"millstone"))
	_expect_equal(stone.describe()["capabilities"], ["CapabilityId:impact_surface"], "replacement keeps only the object's capabilities")
	_expect_equal(stone.describe()["categories"], ["CategoryId:stone"], "replacement keeps only the object's categories")
	_expect_equal(stone.perceivable_tags().size(), 1, "replacement keeps only the object's perceivable tags")
	_expect_equal(stone.get_base_property(DomainId.property(&"moisture")), 0.5, "properties still inherit when tag sets are replaced")

func _test_object_base_property_replaces_material_value() -> void:
	var content = _compose_pack(_pack([
		{"id": "sealed_log", "material": "soaked_timber", "base_properties": {"moisture": 0.0}},
	]))
	_expect_true(content.ok, "replacing a material value loads")
	if not content.ok:
		return
	_expect_equal(_prop(content.value, "sealed_log", "moisture"), 0.0, "an explicit object value replaces the material value")

func _test_object_without_material_is_unchanged() -> void:
	var content = _compose_pack(_pack([
		{"id": "standalone", "capabilities": ["container"], "base_properties": {"moisture": 0.2}},
	]))
	_expect_true(content.ok, "object without material still loads")
	if not content.ok:
		return
	var standalone = content.value.get_entity_definition(DomainId.entity_type(&"standalone"))
	_expect_true(standalone.material_id == null, "object without material records no material")
	_expect_true(standalone.has_capability(DomainId.capability(&"container")), "standalone capability is unchanged")
	_expect_equal(standalone.get_base_property(DomainId.property(&"moisture")), 0.2, "standalone property is unchanged")

func _test_material_definition_is_queryable() -> void:
	var content = _compose_pack(_pack([]))
	if not content.ok:
		_expect_true(false, "material pack loads")
		return
	var registry = content.value
	_expect_true(registry.has_material_definition(DomainId.material(&"soaked_timber")), "material is registered by id")
	_expect_equal(registry.material_definition_ids(), ["MaterialId:cloth", "MaterialId:soaked_timber"], "material ids are listed in sorted nominal form")

func _test_loader_rejects_unknown_material() -> void:
	_expect_false(_compose_pack(_pack([{"id": "ghost", "material": "nothing_like_this"}])).ok, "an unknown material is rejected at load")

func _test_loader_rejects_invalid_tag_composition() -> void:
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "remove_capabilities": ["graspable"]}])).ok, "removing a tag the material does not hold is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "replace_capabilities": true, "remove_capabilities": ["absorbent"]}])).ok, "replacing the set and removing from it is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "capabilities": ["graspable"], "remove_capabilities": ["graspable"]}])).ok, "adding and removing the same tag is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "remove_categories": ["tool"]}])).ok, "removing a category the material does not hold is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "remove_perceivable": [{"capability": "graspable", "how": "look"}]}])).ok, "removing a perceivable tag the material does not declare is rejected")

func _test_loader_rejects_invalid_property_composition() -> void:
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "add_properties": {"moisture": -0.1}}])).ok, "a negative add amount is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "add_properties": {"moisture": 0.1}, "base_properties": {"moisture": 0.0}}])).ok, "replacing and adjusting one property is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "add_properties": {"moisture": 0.1}, "subtract_properties": {"moisture": 0.1}}])).ok, "adding and subtracting one property is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "add_properties": {"warmth": 1.0}}])).ok, "adjusting an undefined property is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "cloth", "add_properties": {"sealed": 1.0}}])).ok, "adjusting a boolean property numerically is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "cloth", "add_properties": {"hardness": 1.0}}])).ok, "adjusting a property the material does not hold is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "material": "soaked_timber", "add_properties": {"moisture": 0.9}}, {"id": "q", "material": "soaked_timber", "base_properties": {"moisture": 5.0}}])).ok, "an out-of-bounds replacement value is rejected")

func _test_loader_rejects_invalid_material_declarations() -> void:
	var duplicate = _pack([])
	duplicate.materials.append(duplicate.materials[0].duplicate(true))
	_expect_false(_compose_pack(duplicate).ok, "duplicate material ids are rejected")
	var no_id = _pack([])
	no_id.materials = [{"categories": ["wood"]}]
	_expect_false(_compose_pack(no_id).ok, "material without id is rejected")
	var misplaced_perception = _pack([])
	misplaced_perception.materials = [{"id": "bare", "perceivable": [{"capability": "absorbent", "how": "look"}]}]
	_expect_false(_compose_pack(misplaced_perception).ok, "material perceivable capability must be held by the material")
	var undefined_property = _pack([])
	undefined_property.materials = [{"id": "bare", "base_properties": {"warmth": 1.0}}]
	_expect_false(_compose_pack(undefined_property).ok, "material property must be defined")
	var bad_bounds = _pack([])
	bad_bounds.materials = [{"id": "bare", "base_properties": {"moisture": 3.0}}]
	_expect_false(_compose_pack(bad_bounds).ok, "material property value must be within bounds")

func _test_loader_rejects_adjustments_without_material() -> void:
	_expect_false(_compose_pack(_pack([{"id": "p", "remove_capabilities": ["absorbent"]}])).ok, "tag removal without a material is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "add_properties": {"moisture": 0.1}}])).ok, "property adjustment without a material is rejected")
	_expect_false(_compose_pack(_pack([{"id": "p", "replace_capabilities": true, "capabilities": ["container"]}])).ok, "tag replacement without a material is rejected")

func _pack(entities: Array) -> Dictionary:
	return {
		"schema_version": 1,
		"properties": [
			{"id": "moisture", "family": "number", "min": 0.0, "max": 1.0},
			{"id": "hardness", "family": "number", "min": 0.0, "max": 10.0},
			{"id": "sealed", "family": "boolean"},
		],
		"materials": [
			{
				"id": "soaked_timber",
				"categories": ["wood"],
				"capabilities": ["absorbent", "structural_member"],
				"base_properties": {"moisture": 0.5, "hardness": 4.0},
				"perceivable": [
					{"capability": "absorbent", "how": "look"},
					{"property": "moisture", "how": "look"},
				],
			},
			{
				"id": "cloth",
				"capabilities": ["binding_component"],
				"base_properties": {"sealed": true},
			},
		],
		"entities": entities,
	}

func _compose_pack(pack: Dictionary):
	return ContentPackLoader.new().load_dictionary(pack)

func _prop(registry, type_name: String, property_name: String) -> Variant:
	return registry.get_entity_definition(DomainId.entity_type(StringName(type_name))).get_base_property(DomainId.property(StringName(property_name)))

func _ref(placement_id: String):
	return RuntimeWorldRef.new(RuntimeWorldRef.Kind.ENTITY, DomainId.entity(StringName(placement_id)))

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
