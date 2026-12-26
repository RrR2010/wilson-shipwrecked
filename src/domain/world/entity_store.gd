class_name EntityStore
extends "res://src/domain/core/state_owner.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const ChangeLog = preload("res://src/domain/core/change_log.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Authoritative runtime entity storage. Callers outside World should read through
## WorldQuery rather than receiving this store directly.

var _entities: Dictionary = {}
## entities() order, derived from _entities. Records are never removed, so it is
## stale exactly when the sizes differ.
var _ordered: Array = []
## Counts of the changes made through this store, per entity key and of which
## things exist as what. Not saved: they only tell a cache of this run that it is
## stale, so every change to a stored entity must go through this store.
var _revisions: Dictionary = {}
var _kind_revision := 0
var _overrides_revision := 0
var _kind_log := ChangeLog.new()


func add_entity(entity: EntityInstance) -> MutationResult:
	assert(entity != null, "add_entity requires EntityInstance")
	var entity_key := entity.id.key()
	if _entities.has(entity_key):
		return MutationResult.failure(
			&"duplicate_entity",
			["Entity already exists: %s" % entity.id.sort_key()]
		)
	# One more thing goes in its place; sorting them all again is for a fresh start.
	if _ordered.size() == _entities.size():
		_ordered.insert(_ordered.bsearch_custom(entity, _comes_before), entity)
	_entities[entity_key] = entity
	_kind_changed(entity)
	return MutationResult.success(&"entity_added", entity)


func get_entity(entity_id: DomainId) -> EntityInstance:
	entity_id.assert_kind(DomainId.Kind.ENTITY)
	return _entities.get(entity_id.key())


func has_entity(entity_id: DomainId) -> bool:
	entity_id.assert_kind(DomainId.Kind.ENTITY)
	return _entities.has(entity_id.key())


## Id of the next thing `rule_id` makes from `source_id`. Records are never removed,
## so the store itself is the per-source counter and a replay gets the same ids.
func next_derived_id(source_id: DomainId, rule_id: StringName) -> DomainId:
	var index := 1
	while true:
		var candidate = DomainId.entity(StringName("%s~%s~%d" % [String(source_id.value), String(rule_id), index]))
		if not has_entity(candidate):
			return candidate
		index += 1
	return null


## Ends a thing. Its record stays: beliefs, history and derived ids refer to it.
func destroy(entity_id: DomainId) -> MutationResult:
	var entity := get_entity(entity_id)
	if entity == null or entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
		return MutationResult.failure(&"entity_not_active", [entity_id.sort_key()])
	entity.lifecycle = EntityInstance.Lifecycle.DESTROYED
	_kind_changed(entity)
	return MutationResult.success(&"entity_destroyed", entity)


func get_quantity(entity_id: DomainId) -> Variant:
	var entity := get_entity(entity_id)
	return null if entity == null else entity.quantity


func change_quantity(entity_id: DomainId, delta: Variant) -> MutationResult:
	var entity := get_entity(entity_id)
	if entity == null:
		return MutationResult.failure(&"entity_not_found", [entity_id.sort_key()])
	if not _is_finite_number(entity.quantity):
		return MutationResult.failure(
			&"quantity_not_tracked",
			["Entity does not track numeric quantity: %s" % entity_id.sort_key()]
		)
	if not _is_finite_number(delta):
		return MutationResult.failure(&"invalid_quantity_delta", ["Quantity delta must be finite and numeric"])
	var next_quantity: Variant = entity.quantity + delta
	if float(next_quantity) < 0.0:
		return MutationResult.failure(
			&"insufficient_quantity",
			["Quantity cannot become negative for %s" % entity_id.sort_key()]
		)
	entity.quantity = next_quantity
	_changed(entity)
	return MutationResult.success(&"entity_quantity_changed", entity)


func set_place(entity_id: DomainId, place_id: DomainId, point = null) -> MutationResult:
	place_id.assert_kind(DomainId.Kind.PLACE)
	var entity := get_entity(entity_id)
	if entity == null:
		return MutationResult.failure(&"entity_not_found", [entity_id.sort_key()])
	entity.place_id = place_id
	if point != null:
		entity.point = point
	_changed(entity)
	return MutationResult.success(&"entity_place_set", entity)


## Turns an entity into another definition in place: id and place stay.
## `overrides` (property key -> value) replaces the instance state.
func transform(entity_id: DomainId, type_id: DomainId, overrides: Dictionary, quantity: Variant) -> MutationResult:
	type_id.assert_kind(DomainId.Kind.ENTITY_TYPE)
	var entity := get_entity(entity_id)
	if entity == null:
		return MutationResult.failure(&"entity_not_found", [entity_id.sort_key()])
	entity.type_id = type_id
	entity.quantity = quantity
	entity.replace_state_overrides(overrides)
	_kind_changed(entity)
	return MutationResult.success(&"entity_transformed", entity)


func set_property_override(entity_id: DomainId, property_id: DomainId, value: Variant) -> MutationResult:
	var entity := get_entity(entity_id)
	if entity == null:
		return MutationResult.failure(&"entity_not_found", [entity_id.sort_key()])
	if not entity.has_property_override(property_id):
		_overrides_revision += 1
	entity.set_property_override(property_id, value)
	_changed(entity)
	return MutationResult.success(&"entity_property_override_set", entity)


## Moves a thing's state on one axis (StateAxisDefinition). The number is the World's
## alone: only a new band counts as a change of the thing. The result's value is the
## band entered, or &"".
func set_state(entity_id: DomainId, axis, value: float) -> MutationResult:
	var entity := get_entity(entity_id)
	if entity == null:
		return MutationResult.failure(&"entity_not_found", [entity_id.sort_key()])
	if not is_finite(value):
		return MutationResult.failure(&"invalid_state", ["State %s must be finite" % axis.id])
	var kept: float = axis.kept(value)
	if kept == axis.initial:
		entity.clear_property_override(axis.property_id)
	else:
		entity.set_property_override(axis.property_id, kept)
	var before: StringName = axis.band_in(entity)
	var after: StringName = axis.band_after(before, kept)
	if after == before:
		return MutationResult.success(&"entity_state_set", &"")
	if after == axis.resting_band():
		entity.clear_property_override(axis.band_property_id)
	else:
		entity.set_property_override(axis.band_property_id, String(after))
	_changed(entity)
	return MutationResult.success(&"entity_state_set", after)


func clear_property_override(entity_id: DomainId, property_id: DomainId) -> MutationResult:
	var entity := get_entity(entity_id)
	if entity == null:
		return MutationResult.failure(&"entity_not_found", [entity_id.sort_key()])
	if entity.has_property_override(property_id):
		_overrides_revision += 1
	entity.clear_property_override(property_id)
	_changed(entity)
	return MutationResult.success(&"entity_property_override_cleared", entity)


## Changes made to this entity since the store was built; 0 for none or unknown.
func revision_of(entity_id: DomainId) -> int:
	return _revisions.get(entity_id.key(), 0)


## Changes to which things exist and what kind each is.
func kind_revision() -> int:
	return _kind_revision


## Changes to which things have a property of their own set, whatever its value;
## states (set_state) aside.
func overrides_revision() -> int:
	return _overrides_revision


## The things that came to be, ended or became another kind.
func kind_log() -> ChangeLog:
	return _kind_log


func _kind_changed(entity: EntityInstance) -> void:
	_kind_revision += 1
	_kind_log.note(RuntimeWorldRef.entity(entity.id))
	_changed(entity)


func _changed(entity: EntityInstance) -> void:
	_revisions[entity.id.key()] = int(_revisions.get(entity.id.key(), 0)) + 1


func entities() -> Array:
	if _ordered.size() != _entities.size():
		_ordered = _entities.values()
		_ordered.sort_custom(_comes_before)
	return _ordered.duplicate()


func _comes_before(entity: EntityInstance, other: EntityInstance) -> bool:
	return entity.id.sort_key() < other.id.sort_key()


func entity_ids() -> Array[String]:
	var result: Array[String] = []
	for entity in entities():
		result.append(entity.id.sort_key())
	return result


func _is_finite_number(value: Variant) -> bool:
	if value is int:
		return true
	return value is float and is_finite(value)


func snapshot_entries() -> Array:
	return entities()
