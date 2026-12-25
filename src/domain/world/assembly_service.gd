class_name AssemblyService
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Putting hosted assemblies together and taking them apart. Parts stay the same
## entities throughout, so their material and state are never copied. The host is an
## ordinary entity and the bindings are ordinary relations: there is no assembly store.

var _entities
var _relations
var _content
var _world
var _evaluator


func _init(entities, relations, content, world_query, predicate_evaluator) -> void:
	assert(entities != null and relations != null and content != null, "AssemblyService requires World stores and content")
	assert(world_query != null and predicate_evaluator != null, "AssemblyService requires World reads")
	_entities = entities
	_relations = relations
	_content = content
	_world = world_query
	_evaluator = predicate_evaluator


# --- reads --------------------------------------------------------------------

## The hosted assembly the subject is the whole of, or null.
func assembly_of(subject):
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return null
	var entity = _entities.get_entity(subject.id)
	return null if entity == null else _content.hosted_assembly(entity.type_id)


## [{host, slot_id}] for every slot of a hosted assembly the subject fills.
func slots_held(part) -> Array:
	var held: Array = []
	for relation in _relations.get_outgoing(part, DomainId.relation_type(AssemblyDefinition.BINDING_RELATION)):
		var assembly = assembly_of(relation.object)
		if assembly != null and _is_slot(relation.qualifier) and assembly.get_slot(relation.qualifier) != null:
			held.append({"host": relation.object, "slot_id": relation.qualifier})
	return held


func is_bound(part) -> bool:
	return not slots_held(part).is_empty()


## What an effect lands on: its subject, or the part in the slot it aims at. Null when
## the subject or that part is not there.
func subject_of(effect, bindings):
	if not bindings.has(effect.subject_role):
		return null
	var subject = bindings.get_subject(effect.subject_role)
	if effect.part_slot != null:
		for part in _world.assembly_parts(subject):
			if part.slot_id.equals(effect.part_slot):
				return part.part
		return null
	if effect.kind != ActionEffect.Kind.SET_PROPERTY and effect.kind != ActionEffect.Kind.CHANGE_PROPERTY:
		return subject
	# Wear on the whole belongs to the part that lends the property.
	var lender = _world.lending_part(subject, effect.semantic_id)
	return subject if lender == null else lender


## Why the World would refuse this effect now for reasons of assembly, or "".
## `detached` holds the keys of parts the same batch has already taken off.
func refusal(effect, bindings, detached: Dictionary = {}) -> String:
	if effect.part_slot != null and subject_of(effect, bindings) == null:
		return "No part in slot %s" % String(effect.part_slot.value)
	if effect.kind == ActionEffect.Kind.ASSEMBLE:
		return _assemble_refusal(effect, bindings)
	if effect.kind != ActionEffect.Kind.CREATE_RELATION or not bindings.has(effect.subject_role) or not bindings.has(effect.object_role):
		return ""
	var subject = bindings.get_subject(effect.subject_role)
	if RelationTypes.has_trait(effect.semantic_id.value, RelationType.EXCLUSIVE_INVENTORY):
		return "%s is part of something" % subject.sort_key() if is_bound(subject) and not detached.has(subject.key()) else ""
	if effect.semantic_id.value != AssemblyDefinition.BINDING_RELATION or not _is_slot(effect.value):
		return ""
	return _attach_refusal(subject, bindings.get_subject(effect.object_role), effect.value)


func _assemble_refusal(effect, bindings) -> String:
	var assembly = _content.get_assembly_definition(effect.semantic_id)
	if assembly == null or assembly.host == null:
		return "No hosted assembly %s" % String(effect.semantic_id.value)
	var used: Dictionary = {}
	var place = null
	for slot in assembly.slots:
		for role in effect.value.get(slot.id.value, []):
			if not bindings.has(role):
				return "Missing part role %s" % String(role)
			var part = bindings.get_subject(role)
			var refused := _part_refusal(part, slot)
			if refused != "":
				return refused
			# A held part is where its carrier is.
			var part_place = whereabouts(part)
			if used.has(part.key()) or (place != null and not place.equals(part_place)):
				return "Parts must be different things in one place"
			used[part.key()] = true
			place = part_place
	return ""


## A slot qualifier that belongs to hosted assemblies only binds to such a whole.
func _attach_refusal(part, host, slot_id) -> String:
	var assembly = assembly_of(host)
	if assembly == null:
		var hosted_only := false
		for definition in _content.assembly_definitions():
			if definition.get_slot(slot_id) != null:
				if definition.host == null:
					return ""
				hosted_only = true
		return "%s takes no part in slot %s" % [host.sort_key(), String(slot_id.value)] if hosted_only else ""
	var slot = assembly.get_slot(slot_id)
	if slot == null or not _world.is_live_subject(host):
		return "%s has no slot %s" % [host.sort_key(), String(slot_id.value)]
	var filled: int = _world.assembly_parts(host).filter(func(held): return held.slot_id.equals(slot_id)).size()
	if filled >= slot.max_count:
		return "Slot %s is full" % String(slot_id.value)
	if part.equals(host) or _is_within(host, part):
		return "A thing cannot be part of itself"
	var at = whereabouts(part)
	if at == null or not at.equals(whereabouts(host)):
		return "%s is not where %s is" % [part.sort_key(), host.sort_key()]
	return _part_refusal(part, slot)


func _part_refusal(part, slot) -> String:
	if part.kind != RuntimeWorldRef.Kind.ENTITY:
		return "A part must be a thing"
	var entity = _entities.get_entity(part.id)
	if entity == null or entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
		return "%s is not there" % part.sort_key()
	if not _relations.get_outgoing(part, DomainId.relation_type(AssemblyDefinition.BINDING_RELATION)).is_empty():
		return "%s is already attached" % part.sort_key()
	var bindings = RoleBinding.new()
	bindings.bind(&"component", part)
	if not _evaluator.evaluate(slot.accepted_component_predicate, bindings).passed:
		return "Slot %s rejects %s" % [String(slot.id.value), part.sort_key()]
	return ""


func _is_within(part, whole) -> bool:
	var pending: Array = [part]
	var seen: Dictionary = {}
	while not pending.is_empty():
		var current = pending.pop_back()
		for relation in _relations.get_outgoing(current, DomainId.relation_type(AssemblyDefinition.BINDING_RELATION)):
			if relation.object.equals(whole):
				return true
			if not seen.has(relation.object.key()):
				seen[relation.object.key()] = true
				pending.append(relation.object)
	return false


func _is_slot(qualifier) -> bool:
	return qualifier is DomainId and qualifier.kind == DomainId.Kind.ASSEMBLY_SLOT


# --- mutations ----------------------------------------------------------------

## Makes the host where the parts are and binds them to it. The value lists where each
## part attached.
func assemble(effect, bindings, change_set) -> MutationResult:
	var assembly = _content.get_assembly_definition(effect.semantic_id)
	# The first essential part names the host; a site may be founded by any part.
	var first = null
	var essential = null
	for slot in assembly.slots:
		for role in effect.value.get(slot.id.value, []):
			if first == null:
				first = bindings.get_subject(role)
			if essential == null and slot.min_count > 0:
				essential = bindings.get_subject(role)
	if essential != null:
		first = essential
	var place = whereabouts(first)
	var point = whereabouts_point(first)
	var born = EntityInstance.new(_entities.next_derived_id(first.id, assembly.id.value), assembly.host, place)
	born.point = point
	var added = _entities.add_entity(born)
	if not added.ok:
		return added
	var host = RuntimeWorldRef.entity(born.id)
	change_set.add(SemanticChange.lifecycle_change(host))
	for slot in assembly.slots:
		for role in effect.value.get(slot.id.value, []):
			var part = bindings.get_subject(role)
			release(part, change_set)
			put_at(part, place, point)
			var bound = _relations.add_relation(WorldRelation.new(
				DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), part, host, slot.id
			))
			if not bound.ok:
				return bound
			change_set.add(SemanticChange.relation_change(part, DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), host))
	return MutationResult.success(&"assembled", _world.assembly_parts(host))


## A thing that becomes a part stops being held or stored on its own.
func release(part, change_set) -> void:
	for relation in _relations.get_outgoing(part):
		if RelationTypes.has_trait(relation.relation_type.value, RelationType.EXCLUSIVE_INVENTORY) and _relations.remove_relation(relation).ok:
			change_set.add(SemanticChange.relation_change(part, relation.relation_type, relation.object))


## Where a thing is in fact: with whoever holds it, else in its own place.
func whereabouts(subject):
	for relation_name in RelationTypes.with_trait(RelationType.IN_HAND):
		for relation in _relations.get_outgoing(subject, DomainId.relation_type(relation_name)):
			var place = _world.get_runtime_place(relation.object)
			if place != null:
				return place
	return _world.get_runtime_place(subject)


## The point of the same, null where there are none.
func whereabouts_point(subject):
	for relation_name in RelationTypes.with_trait(RelationType.IN_HAND):
		for relation in _relations.get_outgoing(subject, DomainId.relation_type(relation_name)):
			var point = _world.get_runtime_point(relation.object)
			if point != null:
				return point
	return _world.get_runtime_point(subject)


func put_at(part, place, point = null) -> void:
	if place != null and part.kind == RuntimeWorldRef.Kind.ENTITY:
		_entities.set_place(part.id, place, point)


## A slot was lost. A whole short of an essential part comes apart into the parts it
## still has, unless it keeps its host; any other loss leaves it whole. Returns the apart records, or null.
func settle(lost: Dictionary, change_set):
	var host = lost.host
	var assembly = assembly_of(host)
	if assembly == null or assembly.keeps_host or not _world.is_live_subject(host):
		return null
	var slot = assembly.get_slot(lost.slot_id)
	var parts: Array = _world.assembly_parts(host)
	if parts.filter(func(held): return held.slot_id.equals(lost.slot_id)).size() >= slot.min_count:
		return null
	var outer: Array = slots_held(host)
	var place = whereabouts(host)
	var point = whereabouts_point(host)
	for relation in _relations.get_outgoing(host) + _relations.get_incoming(host):
		if _relations.remove_relation(relation).ok:
			change_set.add(SemanticChange.relation_change(relation.subject, relation.relation_type, relation.object))
	for held in parts:
		put_at(held.part, place, point)
	var destroyed = _entities.destroy(host.id)
	assert(destroyed.ok, "A live host must be destroyable")
	change_set.add(SemanticChange.lifecycle_change(host))
	for held in outer:
		settle(held, change_set)
	return parts
