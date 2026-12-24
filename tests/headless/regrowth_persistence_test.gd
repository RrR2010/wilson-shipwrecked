extends SceneTree

## Save/restore of regrowth capacity and progress through the real snapshot service,
## with future-equivalence: a restored run must match an uninterrupted run.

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
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const WilsonBodyState = preload("res://src/domain/world/wilson_body_state.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

var _failures: Array[String] = []
var _completed := false
var _patch_type = DomainId.entity_type(&"food_patch")
var _capacity = DomainId.property(&"regrowth_capacity")
var _progress = DomainId.property(&"regrowth_progress")
var _content
var _definition


func _init() -> void:
	_run_slice()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS regrowth_persistence_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL regrowth_persistence_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_slice() -> void:
	_content = ContentRegistry.new()
	_expect_true(_content.register_property_definition(PropertyDefinition.new(_capacity, PropertyDefinition.ValueFamily.NUMBER, 0.0)).ok, "capacity property registers")
	_expect_true(_content.register_property_definition(PropertyDefinition.new(_progress, PropertyDefinition.ValueFamily.NUMBER, 0.0, 1.0)).ok, "progress property registers")
	_expect_true(_content.register_entity_definition(EntityDefinition.new(_patch_type, [], {}, [])).ok, "food patch definition registers")
	_expect_true(_content.seal().ok, "content seals")
	_definition = QuantityReplenishmentDefinition.new(&"food_patch_regrowth", _capacity, _progress)

	# Uninterrupted reference: 500 s in one advance.
	var reference = _world([["near", 0, 3], ["far", 5, 8]])
	_service(reference).advance(500.0)

	# Interrupted: 250 s, real snapshot save/restore through JSON, then 250 s.
	var first = _world([["near", 0, 3], ["far", 5, 8]])
	_service(first).advance(250.0)
	var persistence = SimulationSnapshotService.new()
	var snapshot = persistence.capture(
		first.entities,
		first.relations,
		first.wilson,
		first.beliefs,
		first.intention
	)
	_expect_true(snapshot.get("schema_version", -1) == SimulationSnapshotService.SCHEMA_VERSION, "snapshot uses the current schema")
	var near_record = _record(snapshot, "near")
	_expect_true(near_record != null, "snapshot contains the near patch")
	if near_record == null:
		_completed = true
		return
	_expect_true(_has_override(near_record, _capacity), "regrowth capacity is captured as a World property override")
	_expect_true(_has_override(near_record, _progress), "regrowth progress is captured as a World property override")

	var parsed = JSON.parse_string(JSON.stringify(snapshot))
	_expect_true(parsed is Dictionary, "snapshot survives JSON round trip")
	var restored = persistence.restore(parsed)
	_expect_true(restored != null, "snapshot restores")
	if restored == null:
		_completed = true
		return
	var restored_world = {
		"entities": restored.entities,
		"relations": restored.relations,
		"wilson": restored.wilson_world_state,
		"beliefs": restored.beliefs,
		"intention": restored.current_intention,
		"ids": first.ids,
		"query": null,
	}
	restored_world.query = DefaultWorldQuery.new(restored.entities, restored.relations, _content, restored.wilson_world_state)
	restored_world["service"] = _service(restored_world)

	_expect_float(_progress_of(restored_world, "near"), _progress_of(first, "near"), "restored near progress matches pre-save progress")
	_expect_equal(_quantity_of(restored_world, "far"), _quantity_of(first, "far"), "restored far quantity matches pre-save stock")

	# Future equivalence: the restored run continues exactly like the uninterrupted one.
	restored_world.service.advance(250.0)
	_expect_equal(_quantity_of(restored_world, "near"), _quantity_of(reference, "near"), "restored near stock matches uninterrupted run")
	_expect_equal(_quantity_of(restored_world, "far"), _quantity_of(reference, "far"), "restored far stock matches uninterrupted run")
	_expect_float(_progress_of(restored_world, "near"), _progress_of(reference, "near"), "restored near progress matches uninterrupted run")
	_expect_float(_progress_of(restored_world, "far"), _progress_of(reference, "far"), "restored far progress matches uninterrupted run")

	_completed = true


## rows: [label, quantity, capacity]
func _world(rows: Array) -> Dictionary:
	var entities = EntityStore.new()
	var ids := {}
	for row in rows:
		var entity_id = DomainId.entity(StringName("patch_%s" % row[0]))
		ids[row[0]] = {"id": entity_id, "ref": RuntimeWorldRef.entity(entity_id)}
		var overrides := {_capacity.key(): row[2], _progress.key(): 0.0}
		_expect_true(entities.add_entity(EntityInstance.new(entity_id, _patch_type, DomainId.place(&"island"), overrides, row[1])).ok, "patch added")
	var relations = WorldRelationStore.new()
	var wilson = WilsonWorldState.new(DomainId.place(&"island"))
	var query = DefaultWorldQuery.new(entities, relations, _content, wilson)
	return {
		"entities": entities,
		"relations": relations,
		"wilson": wilson,
		"beliefs": BeliefStore.new(),
		"intention": CurrentIntentionStore.new(),
		"query": query,
		"ids": ids,
		"service": _service_from(entities, query),
	}


func _service(world: Dictionary):
	return _service_from(world.entities, world.query)


func _service_from(entities, query):
	return QuantityReplenishmentAdvanceService.new(entities, query, _definition)


func _record(snapshot: Dictionary, label: String):
	for record in snapshot.get("entities", []):
		if JSON.stringify(record.get("id")).contains("patch_%s" % label):
			return record
	return null


func _has_override(record: Dictionary, property_id) -> bool:
	# Codec wraps dictionaries as {"$type": "dictionary", "entries": [{key, value}]}.
	var encoded = record.get("state_overrides", {})
	if not (encoded is Dictionary and encoded.get("$type") == "dictionary"):
		return false
	for entry in encoded.get("entries", []):
		if JSON.stringify(entry.get("key")).contains(str(property_id.key())):
			return true
	return false


func _quantity_of(world: Dictionary, label: String) -> float:
	return float(world.entities.get_quantity(world.ids[label].id))


func _progress_of(world: Dictionary, label: String) -> float:
	return float(world.query.get_instance_property(world.ids[label].ref, _progress))


func _expect_true(value: bool, message: String) -> void:
	if not value:
		_failures.append(message)


func _expect_equal(actual, expected, message: String) -> void:
	if not is_equal_approx(float(actual), float(expected)):
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])


func _expect_float(actual: float, expected: float, message: String) -> void:
	if not is_equal_approx(actual, expected):
		_failures.append("%s: expected %s, got %s" % [message, str(expected), str(actual)])
