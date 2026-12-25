class_name TransformationCoverage
extends RefCounted

const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
const TargetSelector = preload("res://src/domain/world/environmental_response_target_selector.gd")

## What content can write on an instance of one definition, so that load can demand a
## transfer policy for each. A writer is left out only when a capability or category it
## requires is one the definition lacks; anything else is assumed possible.

const ACTOR_ROLE: StringName = &"actor"

enum Truth { FALSE, UNKNOWN, TRUE }


## {"properties": {key: writer}, "relations": {key: writer}}
static func written_on(definition, registry) -> Dictionary:
	var properties: Dictionary = {}
	var relations: Dictionary = {}
	for resolution in registry.action_resolution_definitions():
		var action = registry.get_action_definition(resolution.action_id)
		var writer := "resolution %s" % String(resolution.definition_id)
		for outcome in resolution.outcomes:
			for effect in outcome.effects:
				if effect.kind == ActionEffect.Kind.ASSEMBLE:
					for slot_name in effect.value:
						for role in effect.value[slot_name]:
							if _may_fill(action.requirements, role, definition) and _may_fill(outcome.condition, role, definition):
								relations[DomainId.relation_type(AssemblyDefinition.BINDING_RELATION).key()] = writer
					continue
				if effect.kind == ActionEffect.Kind.SET_PROPERTY or effect.kind == ActionEffect.Kind.CHANGE_PROPERTY:
					# A write on a whole can land on the part that lends the property.
					if _may_receive(registry, effect, definition):
						properties[effect.semantic_id.key()] = writer
					if effect.part_slot != null:
						continue
				var roles: Array = []
				var target: Dictionary = relations
				match effect.kind:
					ActionEffect.Kind.SET_PROPERTY, ActionEffect.Kind.CHANGE_PROPERTY:
						target = properties
						roles = [effect.subject_role]
					ActionEffect.Kind.CREATE_RELATION:
						roles = [effect.subject_role, effect.object_role]
					ActionEffect.Kind.RECORD_EXECUTION_RECEIPT:
						roles = [effect.subject_role]
				for role in roles:
					if role != ACTOR_ROLE and _may_fill(action.requirements, role, definition) and _may_fill(outcome.condition, role, definition):
						target[effect.semantic_id.key()] = writer
	for renewal in registry.quantity_replenishment_definitions():
		if renewal.required_capability != null and not definition.has_capability(renewal.required_capability):
			continue
		if not _may_fill(renewal.requirement, &"subject", definition):
			continue
		var writer := "renewal %s" % String(renewal.id)
		properties[renewal.progress_property.key()] = writer
		if renewal.chance < 1.0:
			properties[renewal.cycle_property.key()] = writer
	for growth in registry.growth_definitions():
		var writer := "growth %s" % String(growth.id)
		# The product is related to its host.
		if definition.id.equals(growth.product_type):
			relations[growth.relation_type.key()] = writer
		if not definition.has_capability(growth.required_capability) or not _may_fill(growth.requirement, &"subject", definition):
			continue
		relations[growth.relation_type.key()] = writer
		properties[growth.progress_property.key()] = writer
		if growth.chance < 1.0:
			properties[growth.cycle_property.key()] = writer
	for response in registry.environmental_response_definitions():
		# A slot target writes on a component, which the required capability does not describe.
		if response.target_selector.kind == TargetSelector.Kind.SELF \
				and response.required_capability != null and not definition.has_capability(response.required_capability):
			continue
		properties[response.target_property.key()] = "environmental response %s" % String(response.id)
	for process in registry.dynamic_process_definitions():
		properties[process.target_property.key()] = "dynamic process %s" % String(process.id)
	for derivation in registry.property_derivation_definitions():
		properties[derivation.output_property.key()] = "derivation %s" % String(derivation.id)
	return {"properties": properties, "relations": relations}


## Whether a write on an assembled whole may reach a part of this definition.
static func _may_receive(registry, effect, definition) -> bool:
	for assembly in registry.assembly_definitions():
		if assembly.host == null:
			continue
		for slot in assembly.slots:
			var aimed: bool = effect.part_slot != null and slot.id.equals(effect.part_slot)
			var lent: bool = slot.provided_properties.any(func(id): return id.equals(effect.semantic_id))
			if (aimed or lent) and _may_fill(slot.accepted_component_predicate, &"component", definition):
				return true
	return false


static func _may_fill(predicate, role: StringName, definition) -> bool:
	return predicate == null or _evaluate(predicate, role, definition) != Truth.FALSE


static func _evaluate(node, role: StringName, definition) -> int:
	match node.kind:
		RequirementPredicate.Kind.ALL_OF:
			var all := Truth.TRUE as int
			for child in node.children:
				all = mini(all, _evaluate(child, role, definition))
			return all
		RequirementPredicate.Kind.ANY_OF:
			var any := Truth.FALSE as int
			for child in node.children:
				any = maxi(any, _evaluate(child, role, definition))
			return any
		RequirementPredicate.Kind.NOT:
			return Truth.TRUE - _evaluate(node.children[0], role, definition)
		RequirementPredicate.Kind.HAS_CAPABILITY:
			if node.role_name == role:
				return Truth.TRUE if definition.has_capability(node.semantic_id) else Truth.FALSE
		RequirementPredicate.Kind.HAS_CATEGORY:
			if node.role_name == role:
				return Truth.TRUE if definition.has_category(node.semantic_id) else Truth.FALSE
	return Truth.UNKNOWN
