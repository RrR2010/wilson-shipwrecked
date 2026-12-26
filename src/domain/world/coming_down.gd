class_name ComingDown
extends RefCounted

## Things that come down, are sent rolling or hit somebody (DOMAIN_OPERATIONS.md §15).
## Nothing is simulated: where a thing ends and whom it hits are drawn from the run's
## seed, and form, weight and hardness say how far it goes and how much it hurts.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

const TARGET: StringName = &"target"
const SOURCE: StringName = &"source"
## Metres past the reach of what comes down where one is still under it.
const UNDER := 0.5
## Metres from whom it hit that a thing comes to rest.
const BOUNCE := 0.8
## A thing this far from the middle of its region is not sent further out.
const FAR_OUT := 6.0

var _entities
var _relations
var _query
var _content
var _run_seed: int


func _init(entities, relations, query, content, run_seed: int) -> void:
	assert(entities != null and relations != null and query != null and content != null, "ComingDown requires World stores, query and content")
	_entities = entities
	_relations = relations
	_query = query
	_content = content
	_run_seed = run_seed


## What would come down from the thing, in stable order.
func loose_on(host) -> Array:
	var found := {}
	for type_id in RelationTypes.ids_with_trait(RelationType.LOOSE):
		for relation in _relations.get_incoming(host, type_id):
			if relation.subject.kind == RuntimeWorldRef.Kind.ENTITY and _query.is_live_subject(relation.subject):
				found[relation.subject.key()] = relation.subject
	var result: Array = found.values()
	result.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	return result


## Lets the subject down within `reach` metres of its host. Returns the events: that it
## came down, and that it hit whoever was under it.
func let_down(subject, host, reach: float, event: StringName, turn: int, change_set) -> Array:
	_loosen(subject, change_set)
	var from = _query.get_runtime_point(host)
	var place = _query.get_runtime_place(host)
	var hit = null
	if from != null:
		hit = _under(subject, from, place, reach, turn)
		var way := Vector2.from_angle(_draw(subject, turn, "way") * TAU)
		var point: Vector2
		if hit == null:
			# What rolls ends further off.
			point = from + way * reach * lerpf(0.5, 1.0, _draw(subject, turn, "far")) * (0.6 + 0.4 * _roll(subject))
		else:
			point = _query.get_runtime_point(hit) + way * BOUNCE
		_entities.set_place(subject.id, place, point)
	var events: Array = [_event(event, subject, host, subject, turn)]
	var struck = null if hit == null else blow(hit, subject, 1.0, turn)
	if struck != null:
		events.append(struck)
	return events


## Sends the subject away from `from_point`, or any way without one. A round thing goes
## the whole distance and a heavy one hardly moves.
func send(subject, from_point, distance: float, event: StringName, turn: int, change_set) -> Array:
	var at = _query.get_runtime_point(subject)
	if at == null or _is_kept(subject):
		return []
	_loosen(subject, change_set)
	var way: Vector2 = Vector2.ZERO if from_point == null else at - from_point
	way = Vector2.from_angle(_draw(subject, turn, "way") * TAU) if way.length() < 0.05 \
			else way.normalized().rotated((_draw(subject, turn, "way") - 0.5) * PI * 0.5)
	var far := distance * (0.3 + 0.7 * _roll(subject)) / (1.0 + _weight(subject))
	var place = _query.get_runtime_place(subject)
	var middle = null if place == null else _query.get_runtime_point(RuntimeWorldRef.place(place))
	if middle != null and at.distance_to(middle) > FAR_OUT and (at + way * far).distance_to(middle) > at.distance_to(middle):
		# The ground rises toward the shore and the thicket: it comes rolling back.
		way = (middle - at).normalized()
	var point: Vector2 = at + way * far
	var region = _query.place_nearest(point)
	_entities.set_place(subject.id, place if region == null else region, point)
	return [_event(event, subject, null, subject, turn)]


## The thing hits a being. Null when that is too soft to feel, or in content where
## nothing hits anybody.
func blow(being, thing, strength: float, turn: int):
	var force := force_of(thing) * strength
	if _content.knocks == null or force < _content.knocks.light:
		return null
	var event = _event(_content.knocks.event, being, thing, thing, turn)
	event.details["force"] = force
	event.details["onto"] = "being"
	return event


func point_of(subject):
	return _query.get_runtime_point(subject)


## Weight past the first unit adds nothing: a palm hurts a toe no more than a stone.
func force_of(thing) -> float:
	var composition = _query.composition_of(thing)
	var main = null if composition == null else composition.main_part()
	return 0.0 if main == null else minf(1.0, composition.weight) * main.material.traits[&"hardness"]


## How readily it lets go of what it hangs from: more the heavier it is.
func looseness(subject) -> float:
	return 0.5 + minf(0.5, _weight(subject))


func _under(subject, from: Vector2, place, reach: float, turn: int):
	if _content.knocks == null or _draw(subject, turn, "hit") >= _content.knocks.chance:
		return null
	var wilson = RuntimeWorldRef.wilson()
	var his_place = _query.get_runtime_place(wilson)
	var at = _query.get_runtime_point(wilson)
	return wilson if at != null and place != null and his_place != null and his_place.equals(place) \
			and at.distance_to(from) <= reach + UNDER else null


## Held, shut in something or a part of it: it does not go by itself.
func _is_kept(subject) -> bool:
	return RelationTypes.with_trait(RelationType.BOUND).any(func(name):
		return not _relations.get_outgoing(subject, DomainId.relation_type(name)).is_empty())


func _loosen(subject, change_set) -> void:
	for type_id in RelationTypes.ids_with_trait(RelationType.LOOSE):
		for relation in _relations.get_outgoing(subject, type_id):
			if _relations.remove_relation(relation).ok:
				change_set.add(SemanticChange.relation_change(subject, relation.relation_type, relation.object))


func _weight(subject) -> float:
	var composition = _query.composition_of(subject)
	return 0.0 if composition == null else composition.weight


func _roll(subject) -> float:
	var composition = _query.composition_of(subject)
	var main = null if composition == null else composition.main_part()
	return 0.5 if main == null else main.form.traits[&"roll"]


func _draw(subject, turn: int, what: String) -> float:
	return RunRandomState.keyed_unit(_run_seed, turn, "down/%s/%s" % [subject.sort_key(), what])


func _event(event: StringName, target, source, thing, turn: int):
	var bindings = RoleBinding.new()
	bindings.bind(TARGET, target)
	if source != null:
		bindings.bind(SOURCE, source)
	var result = WorldEvent.new(DomainId.event_definition(event), null, bindings,
			StringName("%s:%s:%d" % [event, thing.sort_key(), turn]))
	var composition = _query.composition_of(thing)
	var main = null if composition == null else composition.main_part()
	if main != null:
		result.details = {"material": String(main.material.id.value), "form": String(main.form.id), "size": String(main.size), "onto": "ground"}
	return result
