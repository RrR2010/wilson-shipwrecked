class_name PerceivableTagClaimSource
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")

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
				if _world.has_authored_capability(subject, tag.target):
					claims.append(EpistemicClaim.property_claim(subject, tag.claim_property_id(), true))
				continue
			var value = _world.get_instance_property(subject, tag.target)
			if value != null:
				claims.append(EpistemicClaim.property_claim(subject, tag.target, value))
	return claims
