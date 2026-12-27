class_name RareLuck
extends RefCounted

## How likely a rare result is now, and whether it may come at all (DOMAIN_OPERATIONS.md
## §15): each kind once a day, one that costs something once a day in all, and none that
## costs while his body is in need or when nothing like the thing is left around. When
## each came is World state, kept beside the stimuli and saved with them.

const RareChance = preload("res://src/domain/composition/rare_chance.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

const TARGET: StringName = &"target"
const TOOL: StringName = &"tool"
const ACTOR: StringName = &"actor"
## A day, in content that has none.
const DAY_SECONDS := 960.0
## Above this no result may cost him anything (GUARDS_AND_CALIBRATION.md §11.20).
const NEED_LIMIT := 0.75
## A blow is heavy at this many times what the thing bears.
const HEAVY_BLOW := 2.0
const AROUND_METRES := 25.0
const LADEN_FROM := 3
const BEHIND_METRES := 3.0
const BEHIND_COSINE := 0.8
## What weighs this much does not budge.
const HEAVY := 1.6

## Returns the most pressing need that wears his body down, 0..1; set by whoever has them.
var worst_need: Callable = func(): return 0.0

var _query
var _entities
var _store
var _environment
var _down
var _day: float


func _init(query, entities, store, environment, coming_down, content) -> void:
	_query = query
	_entities = entities
	_store = store
	_environment = environment
	_down = coming_down
	_day = DAY_SECONDS if content.day == null else content.day.seconds


## 0 when it may not happen now. `lost` is what a costly one takes away.
func chance(id: StringName, rare: RareChance, bindings, lost) -> float:
	if _store == null or _environment == null or _since(_store.came.get(id)) < _day:
		return 0.0
	if rare.costs and (_since(_store.costly_at) < _day or worst_need.call() > NEED_LIMIT or not _another_around(lost)):
		return 0.0
	if rare.cause == RareChance.LADEN and _down.loose_on(lost).is_empty():
		return 0.0
	return rare.raised if _has_cause(rare, bindings, lost) else rare.base


func came_about(id: StringName, rare: RareChance) -> void:
	_store.came[id] = _environment.day_elapsed
	if rare.costs:
		_store.costly_at = _environment.day_elapsed


func _since(when) -> float:
	return INF if when == null else _environment.day_elapsed - when


func _another_around(lost) -> bool:
	var entity = _entity(lost)
	if entity == null:
		return false
	if entity.quantity != null and entity.quantity > 1:
		return true
	var at = _query.get_runtime_point(lost)
	return _entities.entities().any(func(other):
		if other.lifecycle != other.Lifecycle.ACTIVE or other.id.equals(entity.id) or not other.type_id.equals(entity.type_id):
			return false
		var there = _query.get_runtime_point(RuntimeWorldRef.entity(other.id))
		return at != null and there != null and at.distance_to(there) <= AROUND_METRES)


func _has_cause(rare: RareChance, bindings, thing) -> bool:
	if rare.cause == &"":
		return rare.state.keys().all(func(axis_id): return rare.state[axis_id].has(_query.state_band(thing, axis_id)))
	match rare.cause:
		RareChance.HEAVY_BLOW:
			var tool = _made(bindings, TOOL)
			var struck = _made(bindings, TARGET)
			return tool != null and struck != null and \
					tool.weight * tool.main_part().material.traits[&"hardness"] >= HEAVY_BLOW * struck.main_part().material.traits[&"toughness"]
		RareChance.WEAKER_TOOL:
			var tool = _made(bindings, TOOL)
			var struck = _made(bindings, TARGET)
			return tool != null and struck != null and \
					tool.main_part().material.traits[&"toughness"] < struck.main_part().material.traits[&"toughness"]
		RareChance.LADEN:
			return _down.loose_on(thing).size() >= LADEN_FROM
		RareChance.SOMETHING_BEHIND:
			return bindings.has(ACTOR) and _stands_behind(thing, bindings.get_subject(ACTOR))
	return false


func _stands_behind(thing, doer) -> bool:
	var at = _query.get_runtime_point(thing)
	var from = _query.get_runtime_point(doer)
	if at == null or from == null or at.distance_to(from) < 0.05:
		return false
	var way: Vector2 = (at - from).normalized()
	return _entities.entities().any(func(other):
		if other.lifecycle != other.Lifecycle.ACTIVE or other.id.equals(thing.id):
			return false
		var subject = RuntimeWorldRef.entity(other.id)
		var made = _query.composition_of(subject)
		if made == null or made.weight < HEAVY:
			return false
		var point = _query.get_runtime_point(subject)
		return point != null and point.distance_to(at) > 0.05 and point.distance_to(at) <= BEHIND_METRES \
				and way.dot((point - at).normalized()) >= BEHIND_COSINE)


func _made(bindings, role: StringName):
	var composition = _query.composition_of(bindings.get_subject(role)) if bindings.has(role) else null
	return null if composition == null or composition.main_part() == null else composition


func _entity(subject):
	return null if subject == null or subject.kind != RuntimeWorldRef.Kind.ENTITY else _entities.get_entity(subject.id)
