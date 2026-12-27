class_name SiteFunctions
extends RefCounted

## What a finished site does for as long as every part it cannot do without is there
## (DOMAIN_OPERATIONS.md §14). Derived from the parts each time; nothing is stored. The
## words are a closed list, content gives their numbers, and no rule names a site.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

## Sleep within `metres` of it relieves `factor` times as much; he walks up to `draws`
## metres to sleep there.
const RESTS: StringName = &"rests"
## What hangs from it or lies on it: composition effect id -> how much of it tells.
const DRIES: StringName = &"dries"


## Why the authored functions are wrong, or "".
static func problem(record: Variant) -> String:
	if not (record is Dictionary):
		return "site functions must be an object"
	for name in record:
		var numbers = record[name]
		if not [RESTS, DRIES].has(StringName(name)):
			return "unknown site function %s" % name
		if not (numbers is Dictionary) or numbers.is_empty() or not numbers.values().all(func(value):
				return (value is int or value is float) and is_finite(float(value)) and float(value) >= 0.0):
			return "site function %s takes numbers of 0 or more" % name
		if StringName(name) == RESTS and not (numbers.size() == 3 and numbers.has_all(["factor", "metres", "draws"])
				and float(numbers["factor"]) >= 1.0 and float(numbers["factor"]) <= 5.0):
			return "site function rests requires factor (1 to 5), metres and draws"
	return ""


## Whether any site of this content has it: a run without one pays nothing.
static func offered(content, function: StringName) -> bool:
	return content.assembly_definitions().any(func(assembly): return assembly.functions.has(function))


## The numbers of that function at `host` now, or empty.
static func at(world, content, entities, host, function: StringName) -> Dictionary:
	if host.kind != RuntimeWorldRef.Kind.ENTITY:
		return {}
	var entity = entities.get_entity(host.id)
	var assembly = null if entity == null or entity.lifecycle != entity.Lifecycle.ACTIVE else content.hosted_assembly(entity.type_id)
	if assembly == null or not assembly.functions.has(function):
		return {}
	var filled: Array = world.assembly_parts(host).map(func(part): return part.slot_id.value)
	return assembly.functions[function] if _whole(assembly, func(slot_id): return filled.has(slot_id)) else {}


## The same as he believes it.
static func believed_at(believed, content, host, function: StringName) -> Dictionary:
	var kind: StringName = believed.kind_of(host)
	var assembly = null if kind == &"" else content.hosted_assembly(DomainId.entity_type(kind))
	if assembly == null or not assembly.functions.has(function):
		return {}
	return assembly.functions[function] if _whole(assembly, func(slot_id): return believed.slot_filled(host, slot_id) == true) else {}


static func _whole(assembly, filled: Callable) -> bool:
	return assembly.slots.all(func(slot): return slot.optional or filled.call(slot.id.value))
