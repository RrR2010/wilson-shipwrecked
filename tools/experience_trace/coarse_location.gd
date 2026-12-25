extends RefCounted

## Headless stand-in for what presentation gives location perception: the things in
## view are those WorldQuery sees that are not inside anything, and nothing occludes
## them.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const DefaultWorldQuery = preload("res://src/domain/world/default_world_query.gd")


## What is in view; also the spatial answers location perception asks for.
class View:
	extends RefCounted
	var _world
	var _entities

	func _init(world_query, entities) -> void:
		_world = world_query
		_entities = entities

	func accessible_subjects() -> Array:
		var result: Array = []
		for entity in _entities.entities():
			var subject = RuntimeWorldRef.entity(entity.id)
			if entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and _world.sight(RuntimeWorldRef.wilson(), subject) != DefaultWorldQuery.Sight.NONE \
					and _world.find_relations(DomainId.relation_type(&"inside"), subject).is_empty():
				result.append(subject)
		return result

	func metric_distance(_from, _to) -> float:
		return 0.0

	func has_line_of_sight(_from, _to) -> bool:
		return true
