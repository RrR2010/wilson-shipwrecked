class_name OwnInstallEvidenceSource
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const SiteInstalls = preload("res://src/domain/projects/site_installs.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")

## Read-only World -> perception boundary for Wilson's own install: once it commits,
## he knows the site exists and that the slot he filled is full, without looking.
## Another actor's act tells him nothing here.

var _world
var _entities
var _content
var _actor_role: StringName


func _init(world_query, entities, content, actor_role: StringName = &"actor") -> void:
	assert(world_query != null and entities != null and content != null, "OwnInstallEvidenceSource requires World reads")
	_world = world_query
	_entities = entities
	_content = content
	_actor_role = actor_role


func collect(outcome, commit_result):
	var evidence: Array = []
	for install in SiteInstalls.of(outcome, commit_result, _world, _entities, _content, _actor_role):
		for claim in [
			EpistemicClaim.property_claim(install.host, DomainId.property(BelievedWorld.KIND_PROPERTY), String(install.kind)),
			EpistemicClaim.property_claim(install.host, BelievedWorld.slot_property(install.slot_id), true),
			EpistemicClaim.property_claim(install.part, BelievedWorld.bound_property(), true),
		]:
			evidence.append(PerceptualEvidence.new(claim, 1.0, outcome.execution_id, &"own_act"))
	return PerceptionResult.new([], evidence)
