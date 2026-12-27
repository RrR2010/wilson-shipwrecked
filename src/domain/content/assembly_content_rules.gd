class_name AssemblyContentRules
extends RefCounted

const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const SiteFunctions = preload("res://src/domain/world/site_functions.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Load-time rules for hosted assemblies and the effects that build or use them.


static func validate(registry) -> MutationResult:
	var slots: Dictionary = {}
	for assembly in registry.assembly_definitions():
		if assembly.host == null:
			continue
		var checked := _validate_host(registry, assembly)
		if not checked.ok:
			return checked
		for slot in assembly.slots:
			slots[slot.id.key()] = true
	for definition in registry.transformation_definitions():
		var types: Array = [definition.source_type, definition.result_type]
		types.append_array(definition.by_products.map(func(by_product): return by_product["result_type"]))
		if types.any(func(type_id): return registry.hosted_assembly(type_id) != null):
			return _failure("Transformation %s turns into or out of an assembled thing" % String(definition.id))
	for resolution in registry.action_resolution_definitions():
		var roles: Array[StringName] = registry.get_action_definition(resolution.action_id).roles
		for index in range(resolution.outcomes.size()):
			for effect in resolution.outcomes[index].effects:
				if effect.part_slot != null and (not slots.has(effect.part_slot.key()) or not roles.has(effect.subject_role)):
					return _failure("%s aims at a part no assembly has" % String(resolution.definition_id))
				if effect.kind != ActionEffect.Kind.ASSEMBLE:
					continue
				# The last outcome always applies, and putting parts together can be impossible.
				if index == resolution.outcomes.size() - 1:
					return _failure("%s needs an outcome to fall back to when it cannot assemble" % String(resolution.definition_id))
				var checked := _validate_assemble(registry, effect, roles, String(resolution.definition_id))
				if not checked.ok:
					return checked
	return MutationResult.success(&"assemblies_valid")


static func _validate_host(registry, assembly) -> MutationResult:
	var label := String(assembly.id.value)
	if not registry.has_entity_definition(assembly.host):
		return _failure("Assembly %s has an unknown host" % label)
	var host = registry.get_entity_definition(assembly.host)
	if host.material_id != null or not host.describe()["capabilities"].is_empty():
		return _failure("Assembly %s: a host takes material and capabilities from its parts only" % label)
	if not assembly.slots.any(func(slot): return slot.min_count > 0):
		return _failure("Assembly %s needs an essential slot" % label)
	for effect_id in assembly.functions.get(SiteFunctions.DRIES, {}):
		if registry.composition == null or registry.composition.effect(effect_id) == null:
			return _failure("Assembly %s changes an unknown effect %s" % [label, effect_id])
	var sockets: Dictionary = {}
	for slot in assembly.slots:
		if slot.socket != &"":
			if sockets.has(slot.socket):
				return _failure("Assembly %s uses %s twice" % [label, String(slot.socket)])
			sockets[slot.socket] = true
		for property_id in slot.provided_properties:
			if registry.get_property_definition(property_id) == null:
				return _failure("Assembly %s provides an unknown property %s" % [label, String(property_id.value)])
	return MutationResult.success(&"assembly_host_valid")


static func _validate_assemble(registry, effect, roles: Array[StringName], label: String) -> MutationResult:
	var assembly = registry.get_assembly_definition(effect.semantic_id)
	if assembly == null or assembly.host == null:
		return _failure("%s assembles an assembly without a host" % label)
	var used: Dictionary = {}
	for slot_name in effect.value:
		if not assembly.slots.any(func(slot): return slot.id.value == slot_name):
			return _failure("%s fills an unknown slot %s" % [label, String(slot_name)])
		for role in effect.value[slot_name]:
			if not roles.has(role) or used.has(role):
				return _failure("%s needs one role of the action per part: %s" % [label, String(role)])
			used[role] = true
	if assembly.keeps_host and used.size() != 1:
		return _failure("%s founds a site with exactly one part" % label)
	for slot in assembly.slots:
		var filled: int = effect.value.get(slot.id.value, []).size()
		if (filled < slot.min_count and not assembly.keeps_host) or filled > slot.max_count:
			return _failure("%s fills slot %s with %d parts" % [label, String(slot.id.value), filled])
	return MutationResult.success(&"assemble_valid")


static func _failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_assembly_content", [message])
