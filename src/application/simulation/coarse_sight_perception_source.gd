class_name CoarseSightPerceptionSource
extends RefCounted

## Passive perception for the coarse spatial model: what Wilson sees in his place
## and what he handles. It yields the kind of each thing and its declared
## perceivable tags, only when he does not already hold that belief. Things inside
## something are not in view, so closed contents stay unknown.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")

const INSIDE_RELATION: StringName = &"inside"
const HELD_BY_RELATION: StringName = &"held_by"
## A belief this strong needs no new look.
const SETTLED_CONFIDENCE := 0.9

var _world
var _entities
var _claims
var _beliefs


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
	for entity in _entities.entities():
		if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
			continue
		var subject = RuntimeWorldRef.entity(entity.id)
		if not _world.are_co_located(wilson, subject):
			continue
		if not _world.find_relations(DomainId.relation_type(INSIDE_RELATION), subject).is_empty():
			continue
		var routes: Array = [&"look"]
		if not _world.find_relations(DomainId.relation_type(HELD_BY_RELATION), subject, wilson).is_empty():
			routes.append(&"handle")
		var claims: Array = [EpistemicClaim.property_claim(subject, DomainId.property(BelievedWorld.KIND_PROPERTY), String(entity.type_id.value))]
		claims.append_array(_claims.collect([subject], routes))
		for claim in claims:
			var held = _beliefs.get_entry(BeliefProposition.new(claim))
			if held == null or held.confidence < SETTLED_CONFIDENCE:
				evidence.append(PerceptualEvidence.new(claim, 1.0, StringName("sight_%s" % step.step_id), &"vision"))
	return PerceptionResult.new([], evidence, [])
