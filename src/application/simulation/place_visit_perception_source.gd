class_name PlaceVisitPerceptionSource
extends RefCounted

## He knows where he has been: standing near a place's point, he believes he
## visited it. Said again only after a while, so that standing there costs nothing.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const Explore = preload("res://src/domain/cognition/explore_candidate_source.gd")

## A visit this fresh needs no new word of it (GUARDS_AND_CALIBRATION.md §11.14).
const REFRESH_SECONDS := 20.0

var _world
var _beliefs


func _init(world_query, beliefs) -> void:
	assert(world_query != null and beliefs != null, "PlaceVisitPerceptionSource requires World reads and BeliefStore")
	_world = world_query
	_beliefs = beliefs


func collect(step) -> PerceptionResult:
	var evidence: Array = []
	var at = _world.get_runtime_point(RuntimeWorldRef.wilson())
	if at != null:
		for definition in _world.place_definitions():
			if at.distance_to(definition.point) > Explore.VISIT_RADIUS:
				continue
			var claim = EpistemicClaim.property_claim(
				RuntimeWorldRef.place(definition.id), DomainId.property(BeliefStore.VISITED_PROPERTY), true
			)
			var held = _beliefs.get_entry(BeliefProposition.new(claim))
			if held == null or held.observed_age >= REFRESH_SECONDS:
				evidence.append(PerceptualEvidence.new(claim, 1.0, StringName("visit_%s" % step.step_id), &"vision"))
	return PerceptionResult.new([], evidence, [])
