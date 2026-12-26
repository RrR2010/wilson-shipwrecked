class_name HandRoom
extends RefCounted

## How much he can hold: content says how many hands there are (`hands`), and a
## thing it calls `bulky` takes two. Pure reads over a WorldQuery. A run whose
## content says nothing has no such limit.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

const BULKY: StringName = &"bulky"
const BULKY_HANDS := 2


static func names() -> Array:
	return RelationTypes.with_trait(RelationType.IN_HAND)


## What the holder has in hand, in stable order.
static func held(world, holder) -> Array:
	var result: Array = []
	for name in names():
		for relation in world.find_relations(DomainId.relation_type(name), null, holder):
			result.append(relation.subject)
	result.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	return result


static func needed_for(world, subject) -> int:
	return BULKY_HANDS if world.has_authored_capability(subject, DomainId.capability(BULKY)) else 1


static func taken_by(world, subjects: Array) -> int:
	return subjects.reduce(func(total, subject): return total + needed_for(world, subject), 0)
