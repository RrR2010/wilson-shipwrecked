class_name OwnInstallEvidenceSource
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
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
	if outcome == null or commit_result == null or not commit_result.ok \
			or not outcome.bindings.has(_actor_role) \
			or not outcome.bindings.get_subject(_actor_role).equals(RuntimeWorldRef.wilson()):
		return PerceptionResult.new()
	var evidence: Array = []
	for effect in outcome.effects:
		var installs: bool = effect.kind == ActionEffect.Kind.ASSEMBLE \
				or (effect.kind == ActionEffect.Kind.CREATE_RELATION and effect.semantic_id.value == AssemblyDefinition.BINDING_RELATION)
		if not installs:
			continue
		var part = outcome.bindings.get_subject(effect.subject_role)
		for relation in _world.find_relations(DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), part):
			var host = _entities.get_entity(relation.object.id)
			var assembly = null if host == null else _content.hosted_assembly(host.type_id)
			if assembly == null or not assembly.keeps_host:
				continue
			for claim in [
				EpistemicClaim.property_claim(relation.object, DomainId.property(BelievedWorld.KIND_PROPERTY), String(host.type_id.value)),
				EpistemicClaim.property_claim(relation.object, BelievedWorld.slot_property(relation.qualifier.value), true),
			]:
				evidence.append(PerceptualEvidence.new(claim, 1.0, outcome.execution_id, &"own_act"))
	return PerceptionResult.new([], evidence)
