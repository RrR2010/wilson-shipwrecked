class_name HappeningService
extends RefCounted

## Sets going, in HappeningStore, what the events of a step say takes time, and lets
## that time pass. An event that also names a source has its target come from there.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

const TARGET: StringName = &"target"
const SOURCE: StringName = &"source"

var _store
var _content
var _entities


func _init(store, content, entities) -> void:
	assert(store != null and content != null and entities != null, "HappeningService requires its store, content and entities")
	_store = store
	_content = content
	_entities = entities


func advance(elapsed: float) -> void:
	_store.advance(elapsed)


func begin_all(events: Array) -> void:
	for event in events:
		var definition = _content.get_event_definition(event.event_type)
		if definition == null or definition.unfolds <= 0.0 or not event.bindings.has(TARGET):
			continue
		var from = null
		if event.bindings.has(SOURCE) and event.bindings.get_subject(SOURCE).kind == RuntimeWorldRef.Kind.ENTITY:
			var source = _entities.get_entity(event.bindings.get_subject(SOURCE).id)
			from = null if source == null else source.point
		_store.begin(event.event_type.value, event.bindings.get_subject(TARGET), definition.unfolds, from)
