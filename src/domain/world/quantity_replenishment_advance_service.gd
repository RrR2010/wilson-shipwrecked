class_name QuantityReplenishmentAdvanceService
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")

## Advances slow regrowth of finite quantities. Progress is linear inside each
## segment of constant rate; the segment ends exactly when the next whole unit is
## gained, so one long advance equals the same time split into many short ones.
## The scarcity multiplier depends only on total stock / total capacity of the
## regrowing patches, never on Wilson's state or perception.

const EPSILON := 1.0e-9

var _entities
var _query
var _definition


func _init(entity_store, world_query, definition) -> void:
	assert(entity_store != null, "QuantityReplenishmentAdvanceService requires EntityStore")
	assert(world_query != null, "QuantityReplenishmentAdvanceService requires WorldQuery")
	assert(definition != null, "QuantityReplenishmentAdvanceService requires definition")
	_entities = entity_store
	_query = world_query
	_definition = definition


func advance(elapsed: float) -> Dictionary:
	assert(is_finite(elapsed) and elapsed >= 0.0, "Replenishment elapsed must be finite and non-negative")
	var change_set = SemanticChangeSet.new()
	var diagnostics: Array[String] = []
	var regrown_units := 0
	var patches: Array = _patches(diagnostics)
	if elapsed <= 0.0 or patches.is_empty():
		return _result(change_set, regrown_units, diagnostics)

	var remaining := elapsed
	while remaining > EPSILON:
		var multiplier := _scarcity_multiplier(patches)
		var next_gain_time := INF
		for patch in patches:
			if patch.quantity < patch.capacity:
				patch.rate = multiplier * patch.capacity / _definition.seconds_empty_to_full
				next_gain_time = minf(next_gain_time, (1.0 - patch.progress) / patch.rate)
		if next_gain_time == INF:
			break
		var segment := minf(remaining, next_gain_time)
		for patch in patches:
			if patch.quantity < patch.capacity:
				patch.progress += patch.rate * segment
				if patch.progress >= 1.0 - EPSILON:
					patch.progress = 0.0
					_gain_unit(patch, change_set)
					regrown_units += 1
		remaining -= segment

	for patch in patches:
		if patch.quantity >= patch.capacity:
			patch.progress = 0.0
		_write_progress(patch, diagnostics)
	return _result(change_set, regrown_units, diagnostics)


func _patches(diagnostics: Array[String]) -> Array:
	var result: Array = []
	for entity in _entities.entities():
		if not entity.has_property_override(_definition.capacity_property):
			continue
		var subject = RuntimeWorldRef.entity(entity.id)
		var capacity = _definition.capacity_property
		var raw_capacity: Variant = entity.get_property_override(capacity)
		var quantity: Variant = entity.quantity
		if not (raw_capacity is int or raw_capacity is float) or not (quantity is int or quantity is float):
			diagnostics.append("Replenishment patch lacks numeric capacity or quantity: %s" % entity.id.sort_key())
			continue
		var capacity_value := float(raw_capacity)
		if not is_finite(capacity_value) or capacity_value <= 0.0 or not is_equal_approx(capacity_value, roundf(capacity_value)):
			diagnostics.append("Replenishment capacity must be a positive whole number: %s" % entity.id.sort_key())
			continue
		var progress_value: Variant = entity.get_property_override(_definition.progress_property) if entity.has_property_override(_definition.progress_property) else 0.0
		if not (progress_value is int or progress_value is float) or not _query.validate_property_value(_definition.progress_property, progress_value) or float(progress_value) >= 1.0:
			diagnostics.append("Replenishment progress is invalid: %s" % entity.id.sort_key())
			continue
		result.append({
			"entity_id": entity.id,
			"subject": subject,
			"capacity": capacity_value,
			"quantity": float(quantity),
			"quantity_value": quantity,
			"progress": float(progress_value),
			"rate": 0.0,
			"progress_written": false,
		})
	return result


func _scarcity_multiplier(patches: Array) -> float:
	var stock := 0.0
	var total := 0.0
	for patch in patches:
		stock += patch.quantity
		total += patch.capacity
	var ratio := stock / total
	var scarcity := clampf((_definition.scarcity_threshold - ratio) / _definition.scarcity_threshold, 0.0, 1.0)
	return 1.0 + (_definition.max_multiplier - 1.0) * scarcity


func _gain_unit(patch, change_set) -> void:
	var result = _entities.change_quantity(patch.entity_id, 1)
	if not result.ok:
		return
	patch.quantity = float(patch.quantity) + 1.0
	change_set.add(SemanticChange.quantity_change(patch.subject))


func _write_progress(patch, diagnostics: Array[String]) -> void:
	var current: Variant = _query.get_instance_property(patch.subject, _definition.progress_property)
	if current != null and is_equal_approx(float(current), patch.progress):
		return
	var mutation = _entities.set_property_override(patch.entity_id, _definition.progress_property, patch.progress)
	if not mutation.ok:
		diagnostics.append("Replenishment progress mutation failed: %s" % String(mutation.code))


func _result(change_set, regrown_units: int, diagnostics: Array[String]) -> Dictionary:
	return {
		"change_set": change_set,
		"regrown_units": regrown_units,
		"diagnostics": diagnostics,
	}
