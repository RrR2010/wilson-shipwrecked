class_name RefusedAttemptEvidenceSource
extends RefCounted

## Read-only World -> perception boundary for the states his own hands find. An attempt
## of his that came to nothing shows him the state of the things when handling or
## opening one would, such as a lid that will not lift. An act he did carry out with
## his hands on them tells him whether a state he already believes still holds. It
## says nothing of why an act was refused.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

const ROUTES: Array[StringName] = [&"handle", &"open"]

var _claims
var _content
var _beliefs
var _actor_role: StringName


func _init(tag_claims, content, beliefs, actor_role: StringName = &"actor") -> void:
	assert(tag_claims != null and content != null and beliefs != null, "RefusedAttemptEvidenceSource requires tag claims, content and beliefs")
	_claims = tag_claims
	_content = content
	_beliefs = beliefs
	_actor_role = actor_role


func collect(perception_result):
	var evidence: Array = []
	if _content.composition == null:
		return PerceptionResult.new([], evidence)
	for observed in perception_result.observed_events:
		var actor = observed.perceived_bindings.get(_actor_role)
		if actor == null or not actor.equals(RuntimeWorldRef.wilson()):
			continue
		var refused: bool = observed.event_type.value == ContentRegistry.ATTEMPT_REJECTED_EVENT
		if not refused and not _hands_on(observed.action_id):
			continue
		var roles: Array = observed.perceived_bindings.keys()
		roles.sort_custom(func(a, b): return String(a) < String(b))
		for role in roles:
			if role != _actor_role:
				for claim in _states_of(observed.perceived_bindings[role], refused):
					evidence.append(PerceptualEvidence.new(claim, 1.0, observed.execution_id, &"touch"))
	return PerceptionResult.new([], evidence)


func _hands_on(action_id) -> bool:
	var action = null if action_id == null else _content.get_action_definition(action_id)
	return action != null and not action.at_range


## The states of the thing now: all of them, or only those he holds a belief of. One
## he believes and that is over is withdrawn.
func _states_of(subject, all: bool) -> Array:
	var result: Array = []
	var believed = BelievedWorld.of(_beliefs)
	for claim in _claims.collect([subject], ROUTES):
		if _content.composition.axis_of_property(claim.semantic_id) != null \
				and (all or believed.property_value(subject, claim.semantic_id.value) != null):
			result.append(claim)
	for tag in _claims.hidden_now(subject, ROUTES):
		if not tag.is_capability() and _content.composition.axis_of_property(tag.target) != null \
				and believed.property_value(subject, tag.claim_property_id().value) != null:
			result.append(EpistemicClaim.property_claim(subject, tag.claim_property_id(), ""))
			result.back().exclusive = true
	return result
