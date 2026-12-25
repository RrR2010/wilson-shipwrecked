class_name SuspicionService
extends RefCounted

## Forms and revises Wilson's hunches about who did something, from what he
## perceives and remembers only (DOMAIN_EPISTEMIC_INVESTIGATION.md §12). "Don't
## know" always competes, and there is no candidate for a player: only the unseen
## presence he may or may not believe in.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const Store = preload("res://src/domain/cognition/suspicion_store.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const PresenceEvidence = preload("res://src/domain/cognition/presence_evidence.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")

## GUARDS_AND_CALIBRATION.md §11: calibration starts.
const UNKNOWN_WEIGHT := 1.0
const SELF_WEIGHT := 0.1
const SELF_HANDLED_WEIGHT := 0.6
const NATURE_WEIGHT := 0.3
const NATURE_WINDFALL_WEIGHT := 0.5
## A part of a work may simply give way.
const NATURE_LOSS_WEIGHT := 0.5
const TAKER_WEIGHT := 0.8
const ACTOR_WEIGHT := 0.2
const SAME_PLACE_WEIGHT := 0.4
## Below this belief the presence is no candidate at all.
const PRESENCE_FROM := 0.25
const PRESENCE_WEIGHT := 1.5
const PRESENCE_CREDIT := 0.1
const PRESENCE_TRUST := 0.05
const PRESENCE_RETRACTION := 0.5
## Role under which a taking names the work the thing was taken off.
const SOURCE_ROLE: StringName = &"source"

var _store
var _beliefs
var _presence
var _content
var _random
var _growth: float
var _actor_role: StringName
## Hunches that came to blame someone he did not see do it, in this step.
var _blamed: Array = []


func _init(store, beliefs, presence, content, run_random, presence_growth: float, actor_role: StringName = &"actor") -> void:
	assert(store != null and beliefs != null and presence != null, "SuspicionService requires its owner, beliefs and presence")
	assert(content != null and run_random != null, "SuspicionService requires content and run random")
	_store = store
	_beliefs = beliefs
	_presence = presence
	_content = content
	_random = run_random
	_growth = presence_growth
	_actor_role = actor_role


## `learning_result` is this step's BeliefLearningCoordinator result and `records`
## the ExperienceRecorder entries of his own acts, `losses` the works he saw lose a
## part. Returns the hunches that newly blame someone, or the weather, without his
## having seen the act.
func process(perception_result, learning_result: Dictionary, records: Array, losses: Array = []) -> Array:
	_blamed = []
	for observed in perception_result.observed_events:
		_witness(observed)
	for evidence in perception_result.evidence:
		if evidence.claim.is_location():
			_located(evidence.claim)
	# Luck: something he did paid off when he did not expect it to.
	for record in records:
		if record["lesson"].unexpected_relief() and record["bindings"].has(&"target"):
			_wonder(record["bindings"].get_subject(&"target"), Store.WINDFALL, true)
	for subject in learning_result.get("expectation_mismatches", []):
		_wonder(subject, Store.MISSING, false)
	for work in losses:
		var seen = _store.get_entry(work)
		if seen != null and seen.anomaly == Store.LOSS and seen.confirmed:
			# He watched it being taken: nothing to wonder about.
			_store.remove(work)
		else:
			_draw(work, Store.LOSS, false)
	return _blamed


## Seeing the act settles who.
func _witness(observed) -> void:
	var event = _content.get_event_definition(observed.event_type)
	var actor = observed.perceived_bindings.get(_actor_role)
	var target = observed.perceived_bindings.get(&"target")
	if actor == null:
		if event != null and event.unexplained_gain and target != null:
			_wonder(target, Store.WINDFALL, false)
		return
	if actor.equals(RuntimeWorldRef.wilson()):
		return
	var takes: bool = event != null and event.takes_target and target != null
	_store.remember_actor(actor, 1 if takes else 0)
	if takes:
		_store.put(Store.Entry.new(target, Store.MISSING, Store.KNOWN_ACTOR, actor, 1.0, true))
		var work = observed.perceived_bindings.get(SOURCE_ROLE)
		if work != null:
			_store.put(Store.Entry.new(work, Store.LOSS, Store.KNOWN_ACTOR, actor, 1.0, true))


## Seeing where the thing is now confirms or undoes the hunch.
func _located(claim) -> void:
	var entry = _store.get_entry(claim.subject)
	if entry == null or entry.anomaly != Store.MISSING:
		return
	# Whoever holds it, other than him, is an actor.
	if RelationTypes.has_trait(claim.semantic_id.value, RelationType.POSSESSION) and claim.object.kind == RuntimeWorldRef.Kind.ENTITY:
		_store.remember_actor(claim.object)
		var found = Store.Entry.new(claim.subject, Store.MISSING, Store.KNOWN_ACTOR, claim.object, 1.0, true)
		_store.put(found)
		if entry.actor == null or not entry.actor.equals(claim.object):
			_blamed.append(found)
		return
	_store.remove(claim.subject)
	if entry.cause == Store.UNSEEN_PRESENCE:
		_credit(-PRESENCE_CREDIT * PRESENCE_RETRACTION, 0.0)


## Only about things he knows a use for, never about another actor gone.
func _wonder(subject, anomaly: StringName, own_act: bool) -> void:
	if subject.kind != RuntimeWorldRef.Kind.ENTITY or _store.get_entry(subject) != null or _store.knows_actor(subject):
		return
	var believed = BelievedWorld.new(_beliefs)
	var useful: bool = (CapabilityCatalog.ADMITTED + CapabilityCatalog.RESERVED).any(
		func(tag): return believed.property_value(subject, tag) == true)
	if not useful:
		return
	_draw(subject, anomaly, own_act)


func _draw(subject, anomaly: StringName, own_act: bool) -> void:
	var candidates := _candidates(subject, anomaly, own_act)
	var total := 0.0
	for candidate in candidates:
		total += candidate[2]
	_store.formed += 1
	var remaining := RunRandomState.keyed_unit(_random.run_seed, 0, "suspicion|%s|%d" % [subject.sort_key(), _store.formed]) * total
	var drawn: Array = candidates.back()
	for candidate in candidates:
		remaining -= candidate[2]
		if remaining < 0.0:
			drawn = candidate
			break
	var entry = Store.Entry.new(subject, anomaly, drawn[0], drawn[1], drawn[2] / total)
	_store.put(entry)
	if (anomaly == Store.MISSING and (entry.cause == Store.KNOWN_ACTOR or entry.cause == Store.UNSEEN_PRESENCE)) \
			or (anomaly == Store.LOSS and [Store.KNOWN_ACTOR, Store.UNSEEN_PRESENCE, Store.NATURE].has(entry.cause)):
		_blamed.append(entry)
	if drawn[0] == Store.UNSEEN_PRESENCE:
		_credit(PRESENCE_CREDIT, PRESENCE_TRUST if anomaly == Store.WINDFALL else -PRESENCE_TRUST)


## [cause, actor or null, weight] in stable order; "don't know" is always there.
func _candidates(subject, anomaly: StringName, own_act: bool) -> Array:
	var result: Array = [[Store.UNKNOWN, null, UNKNOWN_WEIGHT]]
	var last = _beliefs.location_entry(subject)
	var origin = null if last == null else last.proposition.claim.object
	if anomaly == Store.MISSING or anomaly == Store.LOSS:
		var handled: bool = origin != null and origin.equals(RuntimeWorldRef.wilson())
		result.append([Store.SELF, null, SELF_HANDLED_WEIGHT if handled else SELF_WEIGHT])
		result.append([Store.NATURE, null, NATURE_WEIGHT if anomaly == Store.MISSING else NATURE_LOSS_WEIGHT])
		var actors: Array = _store.actors().map(func(record): return record)
		actors.sort_custom(func(a, b): return a["actor"].sort_key() < b["actor"].sort_key())
		for record in actors:
			var weight: float = TAKER_WEIGHT if record["takes"] > 0 else ACTOR_WEIGHT
			var seen = _beliefs.location_entry(record["actor"])
			if origin != null and seen != null and seen.proposition.claim.object.equals(origin):
				weight += SAME_PLACE_WEIGHT
			result.append([Store.KNOWN_ACTOR, record["actor"], weight])
	else:
		if own_act:
			result.append([Store.SELF, null, SELF_HANDLED_WEIGHT])
		result.append([Store.NATURE, null, NATURE_WINDFALL_WEIGHT])
	if _presence.presence_belief >= PRESENCE_FROM:
		result.append([Store.UNSEEN_PRESENCE, null, _presence.presence_belief * PRESENCE_WEIGHT])
	return result


func _credit(belief_delta: float, trust_delta: float) -> void:
	_presence.apply_evidence(PresenceEvidence.new(
		clampf(belief_delta * _growth, -1.0, 1.0), trust_delta, 0.0, 1.0, StringName("suspicion_%d" % _store.formed)
	))
