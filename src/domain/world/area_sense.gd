class_name AreaSense
extends RefCounted

## World read: what reaches a being of the lasting stimuli that things around it give
## off, such as a smell, by distance and by what they are shut in. It changes nothing
## and keeps no truth; who can take in what is for the caller to know.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")

## Fainter than this is not noticed.
const FAINTEST := 0.05

var _entities
var _world
var _content
## Things of a kind that can give something off: [{entity, subject, axes}]. Derived;
## worked out again when what exists changes.
var _givers: Array = []
var _known_kinds := -1


func _init(entities, world_query, content) -> void:
	assert(entities != null and world_query != null and content != null, "AreaSense requires World reads and content")
	_entities = entities
	_world = world_query
	_content = content


## Whether any content of this run gives something off.
static func is_used_by(content) -> bool:
	return content.composition != null and content.composition.axes().any(func(axis): return axis.gives_something_off())


## [{subject, qualities: {quality id: strength}}] for one stimulus, in subject order.
func reaching(observer, stimulus_id: StringName) -> Array:
	var stimulus = null if _content.composition == null else _content.composition.stimulus(stimulus_id)
	var result: Array = []
	if stimulus == null:
		return result
	_refresh()
	for giver in _givers:
		WorkMeter.add(&"smell_checks")
		if giver.subject.equals(observer):
			continue
		var qualities := {}
		for axis in giver.axes:
			for given in axis.given_off(axis.band_in(giver.entity)):
				if given.stimulus == stimulus_id:
					for quality in given.qualities:
						qualities[quality] = maxf(given.strength, qualities.get(quality, 0.0))
		if qualities.is_empty():
			continue
		var share := _share(observer, giver.subject, stimulus)
		for quality in qualities.keys():
			qualities[quality] *= share
			if qualities[quality] < FAINTEST:
				qualities.erase(quality)
		if not qualities.is_empty():
			result.append({"subject": giver.subject, "qualities": qualities})
	return result


## How much of it is left where the observer is. Without points, the place is all
## there is to go by.
func _share(observer, subject, stimulus) -> float:
	var from = _world.get_runtime_point(observer)
	var to = _world.get_runtime_point(subject)
	var share := 1.0
	if from == null or to == null:
		share = 1.0 if _world.are_co_located(observer, subject) else 0.0
	else:
		share = maxf(0.0, 1.0 - from.distance_to(to) / stimulus.reach)
	var passed := {}
	while share > 0.0 and subject != null and not passed.has(subject.key()):
		passed[subject.key()] = true
		var holder = null
		for name in RelationTypes.with_trait(RelationType.CONCEALS):
			for relation in _world.get_outgoing_relations(subject, DomainId.relation_type(name)):
				holder = relation.object
		if holder != null and _is_shut(holder):
			share *= stimulus.into_closed
		subject = holder
	return share


## What is not described by parts counts as closed (InteractionReactor).
func _is_shut(holder) -> bool:
	var entity = _entities.get_entity(holder.id) if holder.kind == RuntimeWorldRef.Kind.ENTITY else null
	var definition = null if entity == null else _content.get_entity_definition(entity.type_id)
	return definition == null or definition.composition == null or definition.composition.is_closed()


func _refresh() -> void:
	if _entities.kind_revision() == _known_kinds:
		return
	_known_kinds = _entities.kind_revision()
	_givers = []
	for entity in _entities.entities():
		var definition = _content.get_entity_definition(entity.type_id)
		if entity.lifecycle != entity.Lifecycle.ACTIVE or definition == null or definition.composition == null:
			continue
		var axes: Array = definition.composition.axes.filter(func(axis): return axis.gives_something_off())
		if not axes.is_empty():
			_givers.append({"entity": entity, "subject": RuntimeWorldRef.entity(entity.id), "axes": axes})
