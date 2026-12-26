class_name RefusedAttemptEvidenceSource
extends RefCounted

## Read-only World -> perception boundary for an attempt of his that came to nothing:
## with his hands on the things, he finds the state they are in when handling or
## opening one shows it, such as a lid that will not lift. It says nothing of why the
## act was refused.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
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
		if observed.event_type.value != ContentRegistry.ATTEMPT_REJECTED_EVENT or actor == null or not actor.equals(RuntimeWorldRef.wilson()):
			continue
		var roles: Array = observed.perceived_bindings.keys()
		roles.sort_custom(func(a, b): return String(a) < String(b))
		var touched: Array = roles.filter(func(role): return role != _actor_role).map(func(role): return observed.perceived_bindings[role])
		for claim in _claims.collect(touched, ROUTES):
			if _content.composition.axis_of_property(claim.semantic_id) != null and _beliefs.get_entry(BeliefProposition.new(claim)) == null:
				evidence.append(PerceptualEvidence.new(claim, 1.0, observed.execution_id, &"touch"))
	return PerceptionResult.new([], evidence)
