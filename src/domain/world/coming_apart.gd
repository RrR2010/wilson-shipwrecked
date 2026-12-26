class_name ComingApart
extends RefCounted

## World mutation for a thing that breaks into pieces, comes apart into its parts or
## becomes another kind of thing, as worked out at load (PieceBook). The thing itself
## becomes the first of them, so nothing is made that need not be; past MOST_PIECES of
## one kind in a place the rest join one heap with a count.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

## Separate pieces of one kind that may lie in one place.
const MOST_PIECES := 12
const GRASPABLE: StringName = &"graspable"

var _entities
var _relations
var _content
var _transformations


func _init(entities, relations, transformations) -> void:
	assert(entities != null and relations != null and transformations != null, "ComingApart requires World stores and transformations")
	_entities = entities
	_relations = relations
	_content = transformations.content()
	_transformations = transformations


## `results` is [{type, count, heap}]; `where` is {place, point}. False when the thing
## turns into nothing else.
func split(subject, results: Array, releases_contents: bool, rule_id: StringName, where: Dictionary, change_set) -> bool:
	if results.is_empty():
		return false
	var entity = _entities.get_entity(subject.id)
	var around := _holding(subject)
	_let_go(subject, releases_contents, around, where, change_set)
	var pieces := _pieces(results, where)
	var shares: Dictionary = _transformations.shares_of(entity, pieces.map(func(piece): return piece.type))
	var held: Dictionary = entity.state_overrides()
	# Once a piece is the thing itself, or it is known that none can be.
	var settled := false
	for piece in pieces:
		var state: Dictionary = _transformations.state_for(held, {}, piece.type, shares)
		var heap = _heap_at(piece, where, around, subject)
		if heap != null:
			_entities.change_quantity(heap.id, piece.quantity)
			_pour_in(heap, piece.type, shares)
			change_set.add(SemanticChange.quantity_change(RuntimeWorldRef.entity(heap.id)))
			continue
		if not settled:
			settled = true
			_entities.transform(subject.id, piece.type, state, piece.quantity)
			if where.place != null:
				_entities.set_place(subject.id, where.place, where.point)
			change_set.add(SemanticChange.type_change(subject))
			_drop_if_too_big_or_loose(subject, change_set)
			continue
		var born = EntityInstance.new(_entities.next_derived_id(subject.id, rule_id), piece.type, entity.place_id if where.place == null else where.place, state, piece.quantity)
		born.point = where.point
		_entities.add_entity(born)
		var ref = RuntimeWorldRef.entity(born.id)
		change_set.add(SemanticChange.lifecycle_change(ref))
		_put(ref, around, change_set)
	if not settled:
		_entities.destroy(subject.id)
		for relation in _relations.get_outgoing(subject) + _relations.get_incoming(subject):
			_unrelate(relation, change_set)
		change_set.add(SemanticChange.lifecycle_change(subject))
	return true


## What bits bring with them of a state that is shared out joins what the heap has, as
## far as it has room.
func _pour_in(heap, type_id, shares: Dictionary) -> void:
	for axis in shares:
		if _content.get_entity_definition(type_id).composition.has_axis(axis):
			_entities.set_state(heap.id, axis, axis.number_in(heap) + shares[axis].number - axis.min_value)


## The same thing in another form or material: it keeps its states, its count, where it
## is and what it is related to, and any property the new kind has as well.
func become(subject, results: Array, change_set) -> bool:
	var entity = _entities.get_entity(subject.id)
	if results.is_empty() or results[0].type.equals(entity.type_id):
		return false
	var type_id = results[0].type
	var definition = _content.get_entity_definition(type_id)
	var state: Dictionary = _transformations.state_for(entity.state_overrides(), {}, type_id, _transformations.shares_of(entity, [type_id]))
	var own := {}
	for axis in _content.composition.axes():
		own[axis.property_id.key()] = true
		own[axis.band_property_id.key()] = true
	var held: Dictionary = entity.state_overrides()
	for key in held:
		if not own.has(key) and definition.base_property_keys().has(key):
			state[key] = held[key]
	_entities.transform(subject.id, type_id, state, entity.quantity)
	change_set.add(SemanticChange.type_change(subject))
	return true


## [{type, quantity, heap}], one for each thing to be; `quantity` is a count or null.
func _pieces(results: Array, where: Dictionary) -> Array:
	var pieces: Array = []
	for result in results:
		if result.heap != null and result.heap.equals(result.type):
			pieces.append({"type": result.type, "quantity": float(result.count), "heap": result.heap})
			continue
		var room: int = result.count if result.heap == null else clampi(MOST_PIECES - _count_at(result.type, where), 0, result.count)
		for index in room:
			pieces.append({"type": result.type, "quantity": null, "heap": null})
		if room < result.count:
			pieces.append({"type": result.heap, "quantity": float(result.count - room), "heap": result.heap})
	return pieces


func _count_at(type_id, where: Dictionary) -> int:
	var count := 0
	for entity in _entities.entities():
		if _is_at(entity, type_id, where):
			count += 1
	return count


func _is_at(entity, type_id, where: Dictionary) -> bool:
	return entity.type_id.value == type_id.value and entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and entity.place_id.equals(where.place)


## The heap these bits join, or null: one that lies in and on the same things, or as
## loose, in the place; the nearest, where there are points.
func _heap_at(piece: Dictionary, where: Dictionary, around: Array, but):
	if piece.heap == null:
		return null
	var best = null
	var wanted := _ends(around)
	for entity in _entities.entities():
		if not _is_at(entity, piece.heap, where) or entity.id.equals(but.id) or entity.quantity == null \
				or _ends(_relations.get_outgoing(RuntimeWorldRef.entity(entity.id))) != wanted:
			continue
		if best == null or (where.point != null and entity.point != null and best.point != null \
				and entity.point.distance_squared_to(where.point) < best.point.distance_squared_to(where.point)):
			best = entity
	return best


## Whether things of the kind have an inside.
func holds_things(type_id) -> bool:
	return _content.get_entity_definition(type_id).composition.parts.any(func(part): return part.form.is_hollow())


func _ends(relations: Array) -> Array:
	var ends: Array = relations.map(func(relation): return "%s %s" % [relation.relation_type.key(), relation.object.key()])
	ends.sort()
	return ends


## What the thing lies in or on, apart from whoever carries it and what it is a part of.
func _holding(subject) -> Array:
	return _relations.get_outgoing(subject).filter(func(relation):
		return _has(relation, RelationType.STORED) and not _has(relation, RelationType.POSSESSION) and not _has(relation, RelationType.BINDS_PART))


## What lay in or on the thing, or was fixed to it, goes where the thing itself is.
func _let_go(subject, releases_contents: bool, around: Array, where: Dictionary, change_set) -> void:
	for relation in _relations.get_outgoing(subject).filter(func(held): return _has(held, RelationType.BINDS_PART)):
		_unrelate(relation, change_set)
	for relation in _relations.get_incoming(subject):
		if not _has(relation, RelationType.STORED) or (_has(relation, RelationType.CONCEALS) and not releases_contents):
			continue
		_unrelate(relation, change_set)
		if relation.subject.kind == RuntimeWorldRef.Kind.ENTITY and where.place != null:
			_entities.set_place(relation.subject.id, where.place, where.point)
		_put(relation.subject, around, change_set)


func _put(thing, around: Array, change_set) -> void:
	for relation in around:
		if _relations.add_relation(WorldRelation.new(relation.relation_type, thing, relation.object, relation.qualifier)).ok:
			change_set.add(SemanticChange.relation_change(thing, relation.relation_type, relation.object))


## What cannot be held in a hand does not stay in one.
func _drop_if_too_big_or_loose(subject, change_set) -> void:
	if _content.get_entity_definition(_entities.get_entity(subject.id).type_id).has_capability(DomainId.capability(GRASPABLE)):
		return
	for relation in _relations.get_outgoing(subject):
		if _has(relation, RelationType.POSSESSION):
			_unrelate(relation, change_set)


func _unrelate(relation, change_set) -> void:
	if _relations.remove_relation(relation).ok:
		change_set.add(SemanticChange.relation_change(relation.subject, relation.relation_type, relation.object))


func _has(relation, trait_name: StringName) -> bool:
	return RelationTypes.has_trait(relation.relation_type.value, trait_name)
