class_name SiteInstalls
extends RefCounted

## What Wilson's own committed act put into a site: [{part, host, kind, assembly_id,
## slot_id, founded}]. Another actor's act yields nothing here.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")


static func of(outcome, commit_result, world_query, entities, content, actor_role: StringName = &"actor") -> Array:
	var result: Array = []
	if outcome == null or commit_result == null or not commit_result.ok \
			or not outcome.bindings.has(actor_role) \
			or not outcome.bindings.get_subject(actor_role).equals(RuntimeWorldRef.wilson()):
		return result
	for effect in outcome.effects:
		var founded: bool = effect.kind == ActionEffect.Kind.ASSEMBLE
		if not founded and not (effect.kind == ActionEffect.Kind.CREATE_RELATION
				and effect.semantic_id.value == AssemblyDefinition.BINDING_RELATION):
			continue
		var part = outcome.bindings.get_subject(effect.subject_role)
		for relation in world_query.find_relations(DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), part):
			var host = entities.get_entity(relation.object.id)
			var assembly = null if host == null else content.hosted_assembly(host.type_id)
			if assembly != null and assembly.keeps_host:
				result.append({"part": part, "host": relation.object, "kind": host.type_id.value,
					"assembly_id": assembly.id, "slot_id": relation.qualifier.value, "founded": founded})
	return result
