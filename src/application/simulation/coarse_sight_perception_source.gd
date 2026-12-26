class_name CoarseSightPerceptionSource
extends RefCounted

## Passive perception for the coarse spatial model: what Wilson sees around him
## (WorldQuery.sight; of a landmark far off only what it is) and what he handles. It yields the kind of each thing and its declared
## perceivable tags, only when he does not already hold that belief. Things inside
## something are not in view, so closed contents stay unknown. When a thing now looks
## like another kind, what he believed it could do or was like and no longer sees
## is withdrawn.
## A thing that was destroyed is seen to be gone, by the same withdrawal.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldQueryImpl = preload("res://src/domain/world/default_world_query.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")

## A belief this strong needs no new look.
const SETTLED_CONFIDENCE := 0.9

var _world
var _entities
var _claims
var _beliefs
## subject key -> the state under which looking at it yielded nothing. While that
## state stands, looking again yields nothing. Never saved.
var _nothing_new: Dictionary = {}


func _init(world_query, entities, tag_claims, beliefs) -> void:
	assert(world_query != null and entities != null, "CoarseSightPerceptionSource requires World reads")
	assert(tag_claims != null and beliefs != null, "CoarseSightPerceptionSource requires tag claims and BeliefStore")
	_world = world_query
	_entities = entities
	_claims = tag_claims
	_beliefs = beliefs


func collect(step) -> PerceptionResult:
	var wilson = RuntimeWorldRef.wilson()
	var evidence: Array = []
	var believed = null
	for entity in _entities.entities():
		var subject = RuntimeWorldRef.entity(entity.id)
		var sight: int = _world.sight(wilson, subject)
		if sight == WorldQueryImpl.Sight.NONE or (sight == WorldQueryImpl.Sight.AFAR and entity.lifecycle != EntityInstance.Lifecycle.ACTIVE):
			continue
		var state = _state_of(entity, subject, sight)
		if state != null and _nothing_new.get(subject.key()) == state:
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		var found: Array = _look(entity, subject, sight, believed, step)
		if found.is_empty() and state != null:
			_nothing_new[subject.key()] = state
		evidence.append_array(found)
	return PerceptionResult.new([], evidence, [])


## Everything a look at this entity depends on: how it shows, itself, what kinds
## of things there are, the relations and what he holds about it. Null when that
## is not all: a whole also shows what its parts have.
func _state_of(entity, subject, sight: int):
	if not RecomputeShortcuts.enabled or _world.shows_through_parts(subject):
		return null
	return [
		sight, _entities.revision_of(entity.id), _entities.kind_revision(),
		_world.relations_revision(), _beliefs.revision_of(subject.key()),
	]


## The evidence this look at one entity gives.
func _look(entity, subject, sight: int, believed, step) -> Array:
	var wilson = RuntimeWorldRef.wilson()
	WorkMeter.add(&"sight_things")
	if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
		if believed.kind_of(subject) == &"":
			return []
		var absent: Array = [EpistemicClaim.property_claim(subject, DomainId.property(BelievedWorld.KIND_PROPERTY), "")]
		absent.append_array(_withdrawn(believed, subject, absent))
		return _unsettled(absent, step)
	if _related(RelationType.CONCEALS, subject):
		return []
	# A part is seen as the thing it belongs to.
	if _claims.is_part(subject):
		# Of a part it still shows that it is in place, to one who knew it.
		if believed.kind_of(subject) != &"":
			return _unsettled([EpistemicClaim.property_claim(subject, BelievedWorld.bound_property(), true)], step)
		return []
	var kind = EpistemicClaim.property_claim(subject, DomainId.property(BelievedWorld.KIND_PROPERTY), String(entity.type_id.value))
	if sight == WorldQueryImpl.Sight.AFAR:
		return _unsettled([kind], step)
	var routes: Array = [&"look"]
	if _related(RelationType.IN_HAND, subject, wilson):
		routes.append(&"handle")
	var claims: Array = [kind]
	claims.append_array(_claims.collect([subject], routes))
	var held_kind: StringName = believed.kind_of(subject)
	if held_kind != &"" and held_kind != entity.type_id.value:
		claims.append_array(_withdrawn(believed, subject, claims))
	elif _claims.is_whole(subject):
		# A whole that lost a part no longer does what that part gave it.
		claims.append_array(_withdrawn(believed, subject, claims).filter(func(claim):
			return not _still_has(subject, claim.semantic_id.value)))
	else:
		claims.append_array(_gone_with_its_state(believed, subject, routes))
	if believed.is_bound(subject):
		claims.append(EpistemicClaim.property_claim(subject, BelievedWorld.bound_property(), false))
	return _unsettled(claims, step)


## What he took it for and a look now shows it is not, though it is the same thing:
## a soaked cloth that takes up nothing, a wet one that has dried.
func _gone_with_its_state(believed, subject, routes: Array) -> Array:
	var result: Array = []
	for tag in _claims.hidden_now(subject, routes):
		var name: StringName = tag.claim_property_id().value
		var held = believed.property_value(subject, name)
		if held != null and (not tag.is_capability() or held == true):
			result.append(EpistemicClaim.property_claim(subject, tag.claim_property_id(), false if tag.is_capability() else ""))
			result.back().exclusive = not tag.is_capability()
	return result


## Whether the subject holds a relation with this trait, to `object` when given.
func _related(trait_name: StringName, subject, object = null) -> bool:
	return RelationTypes.with_trait(trait_name).any(func(name):
		return not _world.find_relations(DomainId.relation_type(name), subject, object).is_empty())


func _unsettled(claims: Array, step) -> Array:
	var evidence: Array = []
	for claim in claims:
		var held = _beliefs.get_entry(BeliefProposition.new(claim))
		if held == null or held.confidence < SETTLED_CONFIDENCE:
			evidence.append(PerceptualEvidence.new(claim, 1.0, StringName("sight_%s" % step.step_id), &"vision"))
	return evidence


## Out of view is not lost: a part's gift that another part still gives stays.
func _still_has(subject, name: StringName) -> bool:
	if _world.knows_capability(name):
		return _world.has_authored_capability(subject, DomainId.capability(name))
	return _world.get_instance_property(subject, DomainId.property(name)) != null


## Reads only his beliefs and what this look shows. A capability is withdrawn as
## false; any other feature as the empty symbol, which BelievedWorld reads as
## unknown.
func _withdrawn(believed, subject, seen: Array) -> Array:
	var shown: Dictionary = {}
	for claim in seen:
		shown[claim.semantic_id.value] = true
	var result: Array = []
	for capability_name in _world.capability_names():
		if not shown.has(capability_name) and believed.property_value(subject, capability_name) == true:
			result.append(EpistemicClaim.property_claim(subject, DomainId.property(capability_name), false))
	var features: Array = believed.features_of(subject).keys()
	features.sort_custom(func(a, b): return String(a) < String(b))
	for name in features:
		if not shown.has(name) and not _world.knows_capability(name):
			result.append(EpistemicClaim.property_claim(subject, DomainId.property(name), ""))
	return result
