extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const EntityDefinition = preload("res://src/domain/content/entity_definition.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const DefaultWorldQuery = preload("res://src/domain/world/default_world_query.gd")
const QuantityReplenishmentDefinition = preload("res://src/domain/world/quantity_replenishment_definition.gd")
const QuantityReplenishmentAdvanceService = preload("res://src/domain/world/quantity_replenishment_advance_service.gd")

var _failures: Array[String] = []
var _completed := false
var _patch_type = DomainId.entity_type(&"food_patch")
var _capacity_property = DomainId.property(&"regrowth_capacity")
var _progress_property = DomainId.property(&"regrowth_progress")


func _init() -> void:
	_run_slice()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS quantity_replenishment_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL quantity_replenishment_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_slice() -> void:
	_test_bounded_regrowth_stops_at_capacity()
	_test_regrowth_rate_without_scarcity_boost()
	_test_partition_invariance()
	_test_regrows_after_consumption()
	_test_change_set_only_on_whole_units()
	_test_scarcity_boost_is_bounded()
	_test_never_reduces_or_overfills_stock()
	_test_restore_equals_uninterrupted_run()
	_test_totals_across_patches_drive_scarcity()
	_test_invalid_progress_is_rejected()
	_completed = true


func _test_bounded_regrowth_stops_at_capacity() -> void:
	var setup = _setup([["near", 0, 3]])
	var result: Dictionary = setup.service.advance(10000.0)
	_expect_equal(_quantity(setup, "near"), 3, "regrowth stops at capacity after long advance")
	_expect_float(_progress(setup, "near"), 0.0, "full patch carries no partial progress")
	_expect_equal(result["regrown_units"], 3, "three whole units are reported as regrown")


func _test_regrowth_rate_without_scarcity_boost() -> void:
	# Ratio 2/3 is above the 0.25 scarcity threshold, so the multiplier is exactly 1.
	var setup = _setup([["near", 2, 3]])
	setup.service.advance(199.0)
	_expect_equal(_quantity(setup, "near"), 2, "one unit is not gained before 200 s at base rate")
	_expect_float(_progress(setup, "near"), 0.995, "progress accumulates linearly at capacity / 600 per second")
	setup.service.advance(1.0)
	_expect_equal(_quantity(setup, "near"), 3, "one unit is gained at 200 s at base rate")


func _test_partition_invariance() -> void:
	var one_step = _setup([["near", 0, 3]])
	one_step.service.advance(600.0)
	var one_second = _setup([["near", 0, 3]])
	for i in range(600):
		one_second.service.advance(1.0)
	var tenth_second = _setup([["near", 0, 3]])
	for i in range(6000):
		tenth_second.service.advance(0.1)
	_expect_equal(_quantity(one_second, "near"), _quantity(one_step, "near"), "600 x 1 s matches 1 x 600 s quantity")
	_expect_equal(_quantity(tenth_second, "near"), _quantity(one_step, "near"), "6000 x 0.1 s matches 1 x 600 s quantity")
	_expect_float(_progress(one_second, "near"), _progress(one_step, "near"), "600 x 1 s matches 1 x 600 s progress")
	_expect_float(_progress(tenth_second, "near"), _progress(one_step, "near"), "6000 x 0.1 s matches 1 x 600 s progress")


func _test_regrows_after_consumption() -> void:
	var setup = _setup([["near", 3, 3]])
	setup.entities.change_quantity(setup.ids["near"].id, -1)
	_expect_equal(_quantity(setup, "near"), 2, "consumption lowers stock")
	setup.service.advance(200.0)
	_expect_equal(_quantity(setup, "near"), 3, "eaten patch regrows toward capacity")


func _test_change_set_only_on_whole_units() -> void:
	var setup = _setup([["near", 2, 3]])
	var partial: Dictionary = setup.service.advance(100.0)
	_expect_true(partial["change_set"].is_empty(), "partial progress emits no quantity change")
	_expect_equal(partial["regrown_units"], 0, "partial progress reports no whole unit")
	var whole: Dictionary = setup.service.advance(100.0)
	_expect_false(whole["change_set"].is_empty(), "a whole unit emits a quantity change")
	_expect_equal(whole["regrown_units"], 1, "one whole unit is reported")


func _test_scarcity_boost_is_bounded() -> void:
	# Empty single patch: ratio 0 gives the maximum multiplier 1.5, so 10 s gives 10 * 1.5 * 3 / 600.
	var setup = _setup([["near", 0, 3]])
	setup.service.advance(10.0)
	_expect_float(_progress(setup, "near"), 10.0 * 1.5 * 3.0 / 600.0, "empty patch uses the bounded maximum multiplier")
	_expect_equal(_quantity(setup, "near"), 0, "boost does not overfill before a whole unit")


func _test_never_reduces_or_overfills_stock() -> void:
	var setup = _setup([["near", 3, 3], ["far", 8, 8]])
	setup.service.advance(1000.0)
	_expect_equal(_quantity(setup, "near"), 3, "full near patch is not overfilled")
	_expect_equal(_quantity(setup, "far"), 8, "full far patch is not overfilled")
	_expect_float(_progress(setup, "far"), 0.0, "full far patch has no progress")


func _test_restore_equals_uninterrupted_run() -> void:
	var uninterrupted = _setup([["near", 0, 3]])
	uninterrupted.service.advance(600.0)
	var first_half = _setup([["near", 0, 3]])
	first_half.service.advance(300.0)
	var entity = first_half.entities.get_entity(first_half.ids["near"].id)
	var restored_entities = EntityStore.new()
	_expect_true(restored_entities.add_entity(EntityInstance.new(
		entity.id,
		entity.type_id,
		entity.place_id,
		entity.state_overrides(),
		entity.quantity
	)).ok, "restored patch is admitted with persisted overrides and quantity")
	var restored = _wrap(restored_entities, first_half.content, first_half.ids)
	restored.service.advance(300.0)
	_expect_equal(_quantity(restored, "near"), _quantity(uninterrupted, "near"), "restored run matches uninterrupted quantity")
	_expect_float(_progress(restored, "near"), _progress(uninterrupted, "near"), "restored run matches uninterrupted progress")


func _test_totals_across_patches_drive_scarcity() -> void:
	# Near patch is empty but far patch is well stocked: ratio 8/11 is not scarce, so base rate applies.
	var setup = _setup([["near", 0, 3], ["far", 8, 8]])
	setup.service.advance(200.0)
	_expect_equal(_quantity(setup, "near"), 1, "well-stocked total uses base rate for the empty patch")
	# Both patches empty: ratio 0 boosts both regrowing patches.
	var scarce = _setup([["near", 0, 3], ["far", 0, 8]])
	scarce.service.advance(10.0)
	_expect_float(_progress(scarce, "far"), 10.0 * 1.5 * 8.0 / 600.0, "scarce totals boost every regrowing patch")


func _test_invalid_progress_is_rejected() -> void:
	var setup = _setup([["near", 0, 3]])
	setup.entities.set_property_override(setup.ids["near"].id, _progress_property, 1.0)
	var result: Dictionary = setup.service.advance(1.0)
	_expect_equal(_quantity(setup, "near"), 0, "out-of-range progress produces no unit")
	_expect_false(result["diagnostics"].is_empty(), "out-of-range progress is reported as a diagnostic")


# --- helpers -----------------------------------------------------------------

## rows: [label, quantity, capacity]
func _setup(rows: Array) -> Dictionary:
	var content = ContentRegistry.new()
	_expect_true(content.register_property_definition(PropertyDefinition.new(_capacity_property, PropertyDefinition.ValueFamily.NUMBER, 0.0)).ok, "capacity property registers")
	_expect_true(content.register_property_definition(PropertyDefinition.new(_progress_property, PropertyDefinition.ValueFamily.NUMBER, 0.0, 1.0)).ok, "progress property registers")
	_expect_true(content.register_entity_definition(EntityDefinition.new(_patch_type, [], {}, [])).ok, "food patch definition registers")
	_expect_true(content.seal().ok, "content seals")
	var entities = EntityStore.new()
	var ids := {}
	for row in rows:
		var entity_id = DomainId.entity(StringName("patch_%s" % row[0]))
		ids[row[0]] = {"id": entity_id, "ref": RuntimeWorldRef.entity(entity_id)}
		var overrides := {_capacity_property.key(): row[2], _progress_property.key(): 0.0}
		_expect_true(entities.add_entity(EntityInstance.new(entity_id, _patch_type, DomainId.place(&"island"), overrides, row[1])).ok, "patch added")
	return _wrap(entities, content, ids)


func _wrap(entities, content, ids: Dictionary) -> Dictionary:
	var query = DefaultWorldQuery.new(entities, WorldRelationStore.new(), content)
	var definition = QuantityReplenishmentDefinition.new(
		&"food_patch_regrowth",
		_capacity_property,
		_progress_property,
		600.0,
		0.25,
		1.5
	)
	var service = QuantityReplenishmentAdvanceService.new(entities, query, definition)
	var remapped := {}
	for key in ids.keys():
		var entry = ids[key]
		remapped[key] = entry
	return {"entities": entities, "content": content, "query": query, "service": service, "ids": remapped}


func _quantity(setup: Dictionary, label: String) -> Variant:
	return setup.entities.get_quantity(setup.ids[label].id)


func _progress(setup: Dictionary, label: String) -> float:
	return float(setup.query.get_instance_property(setup.ids[label].ref, _progress_property))


func _expect_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _expect_false(value: bool, message: String) -> void:
	if value:
		_failures.append(message)


func _expect_equal(actual, expected, message: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _expect_float(actual: float, expected: float, message: String) -> void:
	if not is_equal_approx(actual, expected):
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
