class_name Possession
extends RefCounted

## What another actor has in hand. Pure reads over `relations`, which answers
## `find_relations(relation_type, subject, object)` (WorldQuery or the store).

const DomainId = preload("res://src/domain/core/domain_id.gd")

const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

static var RELATIONS: Array[StringName] = RelationTypes.with_trait(RelationType.POSSESSION)


static func held_by_other(relations, subject, actor) -> bool:
	return RELATIONS.any(func(name): return relations.find_relations(DomainId.relation_type(name), subject, null).any(
		func(relation): return not relation.object.equals(actor)))
