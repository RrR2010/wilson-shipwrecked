class_name CoarseView
extends RefCounted

## What location perception asks of a host: the things in view are those WorldQuery
## sees that are not concealed in anything, and nothing occludes them.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const DefaultWorldQuery = preload("res://src/domain/world/default_world_query.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

var _world
var _entities


func _init(world_query, entities) -> void:
	_world = world_query
	_entities = entities


func accessible_subjects() -> Array:
	var result: Array = []
	for entity in _entities.entities():
		if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
			continue
		var subject = RuntimeWorldRef.entity(entity.id)
		if _world.sight(RuntimeWorldRef.wilson(), subject) != DefaultWorldQuery.Sight.NONE \
				and RelationTypes.ids_with_trait(RelationType.CONCEALS).all(func(id): return _world.find_relations(id, subject).is_empty()):
			result.append(subject)
	return result


func metric_distance(_from, _to) -> float:
	return 0.0


func has_line_of_sight(_from, _to) -> bool:
	return true
