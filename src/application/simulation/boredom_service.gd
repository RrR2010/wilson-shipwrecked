class_name BoredomService
extends RefCounted

## Boredom between the two ends: staying on one spot or one kind of thing makes it rise
## faster, and what he discovers relieves it (a place, a kind of thing, a result, a
## first try). The numbers are the content's (BoredomDefinition); how fast repeating
## stops paying is Novelty's.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const Novelty = preload("res://src/domain/cognition/novelty.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")

var _definition
var _attention
var _drives
var _beliefs
var _world
var _needs: Array
## His other rates (weather, shelter), wrapped by `rates`; null without any.
var _exposure


func _init(definition, attention, drives, beliefs, world_query, boredom_needs: Array, exposure = null) -> void:
	assert(definition != null and attention != null and drives != null and beliefs != null and world_query != null,
		"BoredomService requires its content, attention, needs, beliefs and World reads")
	_definition = definition
	_attention = attention
	_drives = drives
	_beliefs = beliefs
	_world = world_query
	_needs = boredom_needs.filter(func(need_id): return drives.has_need(need_id))
	_exposure = exposure


## How much of the pull of one spot or one thing is on him, 0 to 1: the time he has
## kept to the spot, or the share of his latest activities that had one kind in them.
func sameness() -> float:
	var trail: Array = _attention.trail()
	var turns := {}
	for done in trail:
		var once := {}
		for kind in done.kinds:
			once[kind] = true
		for kind in once:
			turns[kind] = int(turns.get(kind, 0)) + 1
	var most := 0
	for kind in turns:
		most = maxi(most, turns[kind])
	var thing: float = maxf(0.0, float(most - 1) / float(AttentionStore.TRAIL - 1))
	return maxf(minf(1.0, _attention.stay_seconds / _definition.stay_seconds), thing)


## The DriveProgressionService exposure: boredom rises faster the longer it is all the same.
func rates(base: Dictionary) -> Dictionary:
	var result: Dictionary = base.duplicate() if _exposure == null else _exposure.rates(base)
	var faster: float = 1.0 + _definition.stay_gain * sameness()
	for need_id in _needs:
		if float(result.get(need_id, 0.0)) > 0.0:
			result[need_id] = float(result[need_id]) * faster
	return result


## After learning: where he is, then what this step showed him for the first time.
## `recorded` are the step's ExperienceRecorder entries. Returns the relief given.
func step(elapsed: float, perception_result, recorded: Array) -> float:
	_attention.stay(_world.get_runtime_point(RuntimeWorldRef.wilson()), elapsed, _definition.stay_metres)
	var relief := _places(perception_result) + _things(perception_result) + _results(recorded)
	if relief > 0.0:
		for need_id in _needs:
			_drives.set_value(need_id, maxf(0.0, _drives.value(need_id) - relief))
	return relief


## Coming to another place: the first time in full, each return less.
func _places(perception_result) -> float:
	var result := 0.0
	for evidence in perception_result.evidence:
		var claim = evidence.claim
		if claim.subject.kind != RuntimeWorldRef.Kind.PLACE or claim.semantic_id.value != BeliefStore.VISITED_PROPERTY:
			continue
		var place := String(claim.subject.key())
		if place == _attention.place:
			continue
		_attention.place = place
		result += _definition.new_place * Novelty.worth_left(_attention.meet("place|" + place))
	return result


## A kind of thing he has never met before. Each thing is looked up once.
func _things(perception_result) -> float:
	var result := 0.0
	var believed = null
	for evidence in perception_result.evidence:
		var subject = evidence.claim.subject
		if subject.kind != RuntimeWorldRef.Kind.ENTITY or _attention.has_met("entity|%s" % subject.key()):
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		var kind: StringName = believed.kind_of(subject)
		if kind == &"":
			continue
		_attention.meet("entity|%s" % subject.key())
		if _attention.meet("thing|%s" % kind) == 0:
			result += _definition.new_thing
	return result


## A try of his own that showed something: the first of its kind, or a new outcome.
func _results(recorded: Array) -> float:
	var result := 0.0
	for entry in recorded:
		var lesson = entry["lesson"]
		if lesson.origin == Lesson.SUFFERED or not lesson.tried or not entry["new"]:
			continue
		var first: bool = entry["times"] == 1 and entry["failures"] == 0
		result += _definition.first_try if first else _definition.new_result
	return result
