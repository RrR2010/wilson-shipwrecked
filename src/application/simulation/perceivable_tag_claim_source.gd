class_name PerceivableTagClaimSource
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")

## Read-only World -> perception boundary for authored perceivable tags.
## A declaration yields a claim only when the caller holds its access route.
## It never reads quantities, relations or container contents: closed contents stay
## unknown until a committed inspection provides them through its own evidence path.

var _world
var _entities
var _content


func _init(world_query, entities, content) -> void:
	assert(world_query != null, "PerceivableTagClaimSource requires WorldQuery")
	assert(entities != null, "PerceivableTagClaimSource requires EntityStore")
	assert(content != null, "PerceivableTagClaimSource requires sealed ContentRegistry")
	_world = world_query
	_entities = entities
	_content = content


## Whether the subject is bound into an assembled whole.
func is_part(subject) -> bool:
	return _world.find_relations(DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), subject).any(
		func(relation): return is_whole(relation.object))


func is_whole(subject) -> bool:
	var entity = _entities.get_entity(subject.id) if subject.kind == RuntimeWorldRef.Kind.ENTITY else null
	return entity != null and _content.hosted_assembly(entity.type_id) != null


func collect(subjects: Array, accessible_routes: Array) -> Array:
	var claims: Array = []
	for subject in subjects:
		if subject.kind != RuntimeWorldRef.Kind.ENTITY:
			continue
		var entity = _entities.get_entity(subject.id)
		if entity == null:
			continue
		var definition = _content.get_entity_definition(entity.type_id)
		if definition == null:
			continue
		for tag in definition.perceivable_tags():
			if not accessible_routes.has(tag.route):
				continue
			if tag.is_capability():
				if _shows(entity, definition, subject, tag, accessible_routes):
					claims.append(EpistemicClaim.property_claim(subject, tag.claim_property_id(), true))
				continue
			var value = _world.get_instance_property(subject, tag.target) if definition.composition == null \
				else _composed_value(entity, definition, subject, tag.target)
			if value != null:
				claims.append(_property_claim(subject, tag.target, value))
		claims.append_array(_lent_claims(subject, accessible_routes))
		if accessible_routes.has(&"look"):
			claims.append_array(_slot_claims(subject))
	return claims


## What of the subject, by these routes, would show and does not now: a capability
## its state takes away, or a state back at rest.
func hidden_now(subject, accessible_routes: Array) -> Array:
	var hidden: Array = []
	var entity = _entities.get_entity(subject.id) if subject.kind == RuntimeWorldRef.Kind.ENTITY else null
	if entity == null:
		return hidden
	var definition = _content.get_entity_definition(entity.type_id)
	if definition.composition == null:
		return hidden
	for tag in definition.perceivable_tags():
		if accessible_routes.has(tag.route) and (not _shows(entity, definition, subject, tag, accessible_routes) if tag.is_capability() \
				else _composed_value(entity, definition, subject, tag.target) == null):
			hidden.append(tag)
	return hidden


## A capability shows while the thing has it, and also when what takes it away is out
## of sight: a locked thing looks like any other.
func _shows(entity, definition, subject, tag, routes: Array) -> bool:
	return _world.has_authored_capability(subject, tag.target) \
			or (definition.composition != null and definition.composition.seems_able(tag.target.value, entity, routes))


## A state shows as the band it is in, and at rest it is nothing to notice.
func _composed_value(entity, definition, subject, property_id) -> Variant:
	for axis in definition.composition.axes:
		if axis.property_id.equals(property_id):
			var band: StringName = axis.band_in(entity)
			return null if band == axis.resting_band() else axis.seen_value(band)
	return _world.get_instance_property(subject, property_id)


## A site shows which of its slots are filled; a tool shows none.
func _slot_claims(subject) -> Array:
	if not is_whole(subject):
		return []
	var assembly = _content.hosted_assembly(_entities.get_entity(subject.id).type_id)
	if not assembly.keeps_host:
		return []
	var parts: Array = _world.assembly_parts(subject)
	return assembly.slots.map(func(slot): return EpistemicClaim.property_claim(
		subject, BelievedWorld.slot_property(slot.id.value), parts.any(func(held): return held.slot_id.equals(slot.id))))


## A whole shows what its parts give it, by the route each part shows it.
func _lent_claims(subject, accessible_routes: Array) -> Array:
	var claims: Array = []
	if not is_whole(subject):
		return claims
	var assembly = _content.hosted_assembly(_entities.get_entity(subject.id).type_id)
	var claimed: Dictionary = {}
	for held in _world.assembly_parts(subject):
		var slot = assembly.get_slot(held.slot_id)
		for tag in _content.get_entity_definition(held.type_id).perceivable_tags():
			if not accessible_routes.has(tag.route) or claimed.has(tag.claim_property_id().value):
				continue
			var lent: Array = slot.provided_capabilities if tag.is_capability() else slot.provided_properties
			if not lent.any(func(id): return id.equals(tag.target)):
				continue
			var value: Variant = null
			if tag.is_capability():
				value = true if _world.has_authored_capability(subject, tag.target) else null
			else:
				value = _world.get_instance_property(subject, tag.target)
			if value != null:
				claimed[tag.claim_property_id().value] = true
				claims.append(_property_claim(subject, tag.claim_property_id(), value))
	return claims


## A number is seen in its band and is the one value the thing has now.
func _property_claim(subject, property_id, value: Variant):
	var definition = _content.get_property_definition(property_id)
	var claim = EpistemicClaim.property_claim(subject, property_id, value if definition == null else definition.seen_value(value))
	claim.exclusive = value is int or value is float
	return claim
