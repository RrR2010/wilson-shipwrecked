class_name DefaultWorldQuery
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")

## Default read-only composition over authoritative World stores + sealed content.
## Spatial reads are deliberately coarse and engine-agnostic: PlaceId is the
## authoritative location; content that gives points adds distance and sight.

## How a subject shows to an observer: not at all, what it is only, or fully.
enum Sight { NONE, AFAR, NEAR }
## Metres within which things show fully (island review §2; a starting guess).
const SIGHT_RADIUS := 15.0

var _entities
var _relations
var _content
var _wilson_world_state
## Hosts being read through their parts, so a cycle of bindings cannot recurse.
var _reading: Dictionary = {}
## property or capability key -> {entity type key -> whether that kind can show it}.
var _shown_by_kind: Dictionary = {}


func _init(entities, relations, content, wilson_world_state = null) -> void:
	assert(entities != null, "DefaultWorldQuery requires EntityStore")
	assert(relations != null, "DefaultWorldQuery requires WorldRelationStore")
	assert(content != null, "DefaultWorldQuery requires ContentRegistry")
	_entities = entities
	_relations = relations
	_content = content
	_wilson_world_state = wilson_world_state


func get_instance_property(subject, property_id) -> Variant:
	assert(subject != null, "get_instance_property requires subject")
	assert(property_id != null, "get_instance_property requires PropertyId")
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return null
	var entity = _entities.get_entity(subject.id)
	if entity == null:
		return null
	if entity.has_property_override(property_id):
		return entity.get_property_override(property_id)
	var definition = _content.get_entity_definition(entity.type_id)
	var own: Variant = null if definition == null else definition.get_base_property(property_id)
	if own == null and definition != null and definition.composition != null:
		own = definition.composition.number(property_id.value)
	if own != null:
		return own
	var lender = lending_part(subject, property_id)
	return null if lender == null else get_instance_property(lender, property_id)


## Whether things of the entity's kind can ever show this: by themselves, whatever
## state they are in, or through a part. False settles it without looking further.
func may_show_capability(entity, capability_id) -> bool:
	return _kind_shows(entity.type_id, capability_id,
		func(definition): return definition.has_capability(capability_id),
		func(slot): return slot.provided_capabilities)


func may_show_property(entity, property_id) -> bool:
	return entity.has_property_override(property_id) or _kind_shows(entity.type_id, property_id,
		func(definition): return definition.get_base_property(property_id) != null,
		func(slot): return slot.provided_properties)


func _kind_shows(type_id, asked, by_itself: Callable, lent: Callable) -> bool:
	var known: Dictionary = _shown_by_kind.get_or_add(asked.key(), {})
	var key: StringName = type_id.key()
	if not known.has(key):
		var definition = _content.get_entity_definition(type_id)
		var assembly = _content.hosted_assembly(type_id)
		known[key] = definition != null and by_itself.call(definition) or assembly != null and assembly.slots.any(
			func(slot): return lent.call(slot).any(func(id): return id.equals(asked)))
	return known[key]


## Changes to the relations so far, for a cache of what was read through them.
func relations_revision() -> int:
	return _relations.revision()


## Changes to one entity so far, for a cache of what was read from it.
func entity_revision(entity_id) -> int:
	return _entities.revision_of(entity_id)


## Whether the subject may show what its parts give it, so that what it shows
## changes with them and not only with itself.
func shows_through_parts(subject) -> bool:
	return _hosted_assembly(subject) != null


func get_quantity(subject) -> Variant:
	assert(subject != null, "get_quantity requires RuntimeWorldRef")
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return null
	return _entities.get_quantity(subject.id)


func has_available_quantity(subject, amount: float = 1.0) -> bool:
	assert(is_finite(amount) and amount >= 0.0, "amount must be finite and non-negative")
	var quantity = get_quantity(subject)
	if quantity == null:
		return false
	if not (quantity is int or quantity is float):
		return false
	return float(quantity) >= amount


func get_property_definition(property_id):
	assert(property_id != null, "get_property_definition requires PropertyId")
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	return _content.get_property_definition(property_id)


func validate_property_value(property_id, value: Variant) -> bool:
	return _content.validate_property_value(property_id, value)


func capability_names() -> Array:
	return _content.capability_names()


func knows_capability(capability_name: StringName) -> bool:
	return _content.knows_capability(capability_name)


func get_event_definition(event_id):
	assert(event_id != null, "get_event_definition requires EventDefinitionId")
	event_id.assert_kind(DomainId.Kind.EVENT_DEFINITION)
	return _content.get_event_definition(event_id)


func has_authored_capability(subject, capability_id) -> bool:
	assert(subject != null, "has_authored_capability requires subject")
	assert(capability_id != null, "has_authored_capability requires CapabilityId")
	capability_id.assert_kind(DomainId.Kind.CAPABILITY)
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return false
	var entity = _entities.get_entity(subject.id)
	if entity == null:
		return false
	var definition = _content.get_entity_definition(entity.type_id)
	if _has_own(entity, definition, capability_id):
		return true
	return _capability_lender(subject, capability_id) != null


## A state may take a capability away for as long as its band lasts.
func _has_own(entity, definition, capability_id) -> bool:
	return definition != null and definition.has_capability(capability_id) \
			and (definition.composition == null or not definition.composition.blocks(capability_id.value, entity))


func _capability_lender(subject, capability_id):
	return _lender(subject, func(slot): return slot.provided_capabilities.any(func(id): return id.equals(capability_id)),
		func(part): return has_authored_capability(part, capability_id))


## How well the subject has a capability now: 0 without it, 1 at best. Content that
## does not derive it says only that it is there.
func capability_quality(subject, capability_id) -> float:
	if not has_authored_capability(subject, capability_id):
		return 0.0
	var entity = _entities.get_entity(subject.id)
	var definition = _content.get_entity_definition(entity.type_id)
	if not _has_own(entity, definition, capability_id):
		return capability_quality(_capability_lender(subject, capability_id), capability_id)
	var derived: float = 0.0 if definition.composition == null else definition.composition.quality_of(capability_id.value)
	return derived if derived > 0.0 else 1.0


## The band a composed thing is in on one state, or &"" when it cannot have that state.
func state_band(subject, axis_id: StringName) -> StringName:
	var entity = _entities.get_entity(subject.id) if subject.kind == RuntimeWorldRef.Kind.ENTITY else null
	var definition = null if entity == null else _content.get_entity_definition(entity.type_id)
	if definition == null or definition.composition == null:
		return &""
	var axis = _content.composition.axis(axis_id)
	return axis.band_in(entity) if axis != null and definition.composition.has_axis(axis) else &""


## How much a composed thing holds of a state when it is full.
func state_capacity(subject, axis) -> float:
	return _content.get_entity_definition(_entities.get_entity(subject.id).type_id).composition.capacity_of(axis)


## The parts of an assembled whole in stable order, each with the slot and socket it
## attaches at: [{slot_id, role, socket, part, type_id, material_id}]. Empty otherwise.
func assembly_parts(host) -> Array:
	var parts: Array = []
	var assembly = _hosted_assembly(host)
	if assembly == null:
		return parts
	for relation in _relations.get_incoming(host, DomainId.relation_type(AssemblyDefinition.BINDING_RELATION)):
		if not (relation.qualifier is DomainId) or relation.qualifier.kind != DomainId.Kind.ASSEMBLY_SLOT:
			continue
		var slot = assembly.get_slot(relation.qualifier)
		if slot == null or not is_live_subject(relation.subject):
			continue
		var entity = _entities.get_entity(relation.subject.id)
		parts.append({
			"slot_id": slot.id, "role": slot.semantic_role, "socket": slot.socket, "part": relation.subject,
			"type_id": entity.type_id, "material_id": _content.get_entity_definition(entity.type_id).material_id,
		})
	parts.sort_custom(func(a, b): return [a.slot_id.sort_key(), a.part.sort_key()] < [b.slot_id.sort_key(), b.part.sort_key()])
	return parts


## The part whose value an assembled whole shows for this property, or null when the
## whole has its own value or is not one.
func lending_part(host, property_id):
	var assembly = _hosted_assembly(host)
	if assembly == null:
		return null
	var entity = _entities.get_entity(host.id)
	var definition = _content.get_entity_definition(entity.type_id)
	if entity.has_property_override(property_id) or (definition != null and definition.has_base_property(property_id)):
		return null
	var found = _lender(host, func(slot): return slot.provided_properties.any(func(id): return id.equals(property_id)),
		func(part): return get_instance_property(part, property_id) != null)
	# A part may itself be a whole: the value belongs to the innermost one.
	var deeper = null if found == null else lending_part(found, property_id)
	return found if deeper == null else deeper


func _hosted_assembly(host):
	if host.kind != RuntimeWorldRef.Kind.ENTITY:
		return null
	var entity = _entities.get_entity(host.id)
	return null if entity == null else _content.hosted_assembly(entity.type_id)


## Only a complete whole borrows from its parts: every essential slot is filled.
func _lender(host, slot_lends: Callable, part_has: Callable):
	var assembly = _hosted_assembly(host)
	if assembly == null or _reading.has(host.key()):
		return null
	var parts := assembly_parts(host)
	for slot in assembly.slots:
		if parts.filter(func(held): return held.slot_id.equals(slot.id)).size() < slot.min_count:
			return null
	_reading[host.key()] = true
	var found = null
	for held in parts:
		if slot_lends.call(assembly.get_slot(held.slot_id)) and part_has.call(held.part):
			found = held.part
			break
	_reading.erase(host.key())
	return found


func has_category(subject, category_id) -> bool:
	assert(subject != null, "has_category requires subject")
	assert(category_id != null, "has_category requires CategoryId")
	category_id.assert_kind(DomainId.Kind.CATEGORY)
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return false
	var entity = _entities.get_entity(subject.id)
	if entity == null:
		return false
	var definition = _content.get_entity_definition(entity.type_id)
	return definition != null and definition.has_category(category_id)


func is_live_subject(subject) -> bool:
	assert(subject != null, "is_live_subject requires subject")
	if subject.kind == RuntimeWorldRef.Kind.WILSON:
		return true
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return true
	var entity = _entities.get_entity(subject.id)
	return entity != null and entity.lifecycle == EntityInstance.Lifecycle.ACTIVE


## True only for a thing that has a record and is no longer there to act on.
func has_ended(subject) -> bool:
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return false
	var entity = _entities.get_entity(subject.id)
	return entity != null and entity.lifecycle != EntityInstance.Lifecycle.ACTIVE


func get_runtime_place(subject):
	assert(subject != null, "get_runtime_place requires RuntimeWorldRef")
	match subject.kind:
		RuntimeWorldRef.Kind.WILSON:
			return null if _wilson_world_state == null else _wilson_world_state.place_id
		RuntimeWorldRef.Kind.ENTITY:
			var entity = _entities.get_entity(subject.id)
			return null if entity == null else entity.place_id
		RuntimeWorldRef.Kind.PLACE:
			return subject.id
		_:
			return null


## How much the place a subject is in keeps off of what falls, by the name of the
## weather condition or of the protection; 0 in the open.
func roof_share(subject, kind: StringName) -> float:
	var place_id = get_runtime_place(subject)
	var place = null if place_id == null else _content.get_place_definition(place_id)
	return 0.0 if place == null else place.shelters.get(kind, 0.0)


## What follows from a thing's parts, or null for one not described by them.
func composition_of(subject):
	var entity = _entities.get_entity(subject.id) if subject.kind == RuntimeWorldRef.Kind.ENTITY else null
	var definition = null if entity == null else _content.get_entity_definition(entity.type_id)
	return null if definition == null else definition.composition


## How many hands content gives him; 0 for no limit.
func hand_count() -> int:
	return _content.hands


func get_runtime_point(subject):
	assert(subject != null, "get_runtime_point requires RuntimeWorldRef")
	match subject.kind:
		RuntimeWorldRef.Kind.WILSON:
			return null if _wilson_world_state == null else _wilson_world_state.point
		RuntimeWorldRef.Kind.ENTITY:
			var entity = _entities.get_entity(subject.id)
			return null if entity == null else entity.point
		RuntimeWorldRef.Kind.PLACE:
			var place = _content.get_place_definition(subject.id)
			return null if place == null else place.point
		_:
			return null


## Without points, the place is all there is to see by.
func sight(observer, subject) -> int:
	var from = get_runtime_point(observer)
	var to = get_runtime_point(subject)
	if from == null or to == null:
		return Sight.NEAR if are_co_located(observer, subject) else Sight.NONE
	if from.distance_to(to) <= SIGHT_RADIUS:
		return Sight.NEAR
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return Sight.NONE
	var entity = _entities.get_entity(subject.id)
	var definition = _content.get_entity_definition(entity.type_id)
	if definition == null or not definition.landmark or not _borders(get_runtime_place(observer), entity.place_id):
		return Sight.NONE
	return Sight.AFAR


func place_definitions() -> Array:
	return _content.place_definitions()


## The region of a point: the one whose point is nearest, or null when none has one.
func place_nearest(point: Vector2):
	var best = null
	for place in _content.place_definitions():
		if best == null or point.distance_squared_to(place.point) < point.distance_squared_to(best.point):
			best = place
	return null if best == null else best.id


func _borders(place_a, place_b) -> bool:
	if place_a == null or place_b == null:
		return false
	if place_a.equals(place_b):
		return true
	var a = _content.get_place_definition(place_a)
	var b = _content.get_place_definition(place_b)
	return (a != null and a.neighbours.has(place_b.value)) or (b != null and b.neighbours.has(place_a.value))


## A thing in another region than the actor's, where regions have points.
func elsewhere(subject, actor) -> bool:
	return get_runtime_point(actor) != null and subject.kind == RuntimeWorldRef.Kind.ENTITY \
			and not are_co_located(actor, subject)


## A thing that hangs too high to be touched.
func out_of_reach(subject) -> bool:
	return RelationTypes.ids_with_trait(RelationType.OUT_OF_REACH).any(func(type_id):
		return not _relations.get_outgoing(subject, type_id).is_empty())


func are_co_located(a, b) -> bool:
	var place_a = get_runtime_place(a)
	var place_b = get_runtime_place(b)
	return place_a != null and place_b != null and place_a.equals(place_b)


func find_relations(relation_type = null, subject = null, object = null) -> Array:
	return _relations.find_relations(relation_type, subject, object)


func get_outgoing_relations(subject, relation_type = null) -> Array:
	return _relations.get_outgoing(subject, relation_type)


func get_incoming_relations(object, relation_type = null) -> Array:
	return _relations.get_incoming(object, relation_type)


func get_container_contents(container, inside_relation_type) -> Array:
	assert(container != null, "get_container_contents requires container")
	assert(inside_relation_type != null, "get_container_contents requires inside relation type")
	inside_relation_type.assert_kind(DomainId.Kind.RELATION_TYPE)
	var result: Array = []
	for relation in _relations.find_relations(inside_relation_type, null, container):
		if is_live_subject(relation.subject):
			result.append(relation.subject)
	result.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	return result


func get_held_items(holder, held_by_relation_type) -> Array:
	assert(holder != null, "get_held_items requires holder")
	assert(held_by_relation_type != null, "get_held_items requires held_by relation type")
	held_by_relation_type.assert_kind(DomainId.Kind.RELATION_TYPE)
	var result: Array = []
	for relation in _relations.find_relations(held_by_relation_type, null, holder):
		if is_live_subject(relation.subject):
			result.append(relation.subject)
	result.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	return result


func traverse_relations(
	start,
	allowed_relation_types: Array,
	max_depth: int,
	result_limit: int,
	direction: int = WorldRelationStore.Direction.OUTGOING
):
	return _relations.traverse_relations(start, allowed_relation_types, max_depth, result_limit, direction)


func query_nearby(subject_or_place, constraints: Dictionary = {}) -> Array:
	assert(subject_or_place != null, "query_nearby requires RuntimeWorldRef")
	var place_id = get_runtime_place(subject_or_place)
	if place_id == null:
		return []
	var result: Array = []
	var limit := int(constraints.get("limit", 64))
	assert(limit > 0, "query_nearby limit must be > 0")
	var include_subject := bool(constraints.get("include_subject", false))
	var include_inactive := bool(constraints.get("include_inactive", false))
	var category_id = constraints.get("category_id")
	var capability_id = constraints.get("capability_id")
	if category_id != null:
		category_id.assert_kind(DomainId.Kind.CATEGORY)
	if capability_id != null:
		capability_id.assert_kind(DomainId.Kind.CAPABILITY)
	for entity in _entities.entities():
		if not include_inactive and entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
			continue
		if not entity.place_id.equals(place_id):
			continue
		var candidate = RuntimeWorldRef.entity(entity.id)
		if not include_subject and candidate.equals(subject_or_place):
			continue
		if category_id != null and not has_category(candidate, category_id):
			continue
		if capability_id != null and not has_authored_capability(candidate, capability_id):
			continue
		result.append(candidate)
		if result.size() >= limit:
			break
	result.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	return result
