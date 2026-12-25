class_name ActionEffect
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const SemanticValueKey = preload("res://src/domain/core/semantic_value_key.gd")

## Declarative authoritative mutation requested by an ActionOutcome.
## Action execution emits effects; only the owning World command port applies them.

enum Kind {
	SET_PROPERTY,
	CREATE_RELATION,
	REMOVE_RELATION,
	CHANGE_QUANTITY,
	RECORD_EXECUTION_RECEIPT,
	TRANSFORM,
	CHANGE_PROPERTY,
	DETACH,
	DESTROY,
	ASSEMBLE,
	RELEASE_HELD,
}

var kind: int
var subject_role: StringName
var object_role: StringName
var semantic_id
var value: Variant
## When set, the effect lands on the part filling this slot of the subject, not on the subject.
var part_slot = null


func _init(
	p_kind: int,
	p_subject_role: StringName,
	p_semantic_id = null,
	p_value: Variant = null,
	p_object_role: StringName = &""
) -> void:
	assert(p_kind >= 0 and p_kind < Kind.size(), "Invalid ActionEffect kind")
	assert(p_subject_role != &"", "ActionEffect requires subject role")
	kind = p_kind
	subject_role = p_subject_role
	object_role = p_object_role
	semantic_id = p_semantic_id
	value = p_value
	match kind:
		Kind.SET_PROPERTY:
			assert(semantic_id != null, "SET_PROPERTY requires semantic id")
			semantic_id.assert_kind(DomainId.Kind.PROPERTY)
		Kind.CREATE_RELATION, Kind.REMOVE_RELATION:
			assert(semantic_id != null, "Relation effect requires semantic id")
			semantic_id.assert_kind(DomainId.Kind.RELATION_TYPE)
			assert(object_role != &"", "Relation effect requires object role")
			assert(SemanticValueKey.supports(value), "Relation effect qualifier must be a bounded semantic value")
		Kind.RECORD_EXECUTION_RECEIPT:
			assert(semantic_id != null, "Receipt requires a relation type")
			semantic_id.assert_kind(DomainId.Kind.RELATION_TYPE)
			assert(object_role == &"", "Receipt is anchored on a single subject")
			assert(value == null, "Receipt qualifier comes from committed execution id")
		Kind.CHANGE_QUANTITY:
			assert(semantic_id == null, "CHANGE_QUANTITY does not use semantic id")
			assert(object_role == &"", "CHANGE_QUANTITY does not use object role")
			assert(value is int or value is float, "CHANGE_QUANTITY requires numeric delta")
			assert(is_finite(float(value)), "CHANGE_QUANTITY requires finite delta")
		Kind.TRANSFORM:
			assert(semantic_id == null and object_role == &"", "TRANSFORM names only its subject and trigger")
			assert(value is StringName and value != &"", "TRANSFORM requires a trigger")
		Kind.CHANGE_PROPERTY:
			assert(semantic_id != null, "CHANGE_PROPERTY requires semantic id")
			semantic_id.assert_kind(DomainId.Kind.PROPERTY)
			assert(object_role == &"", "CHANGE_PROPERTY does not use object role")
			assert((value is int or value is float) and is_finite(float(value)), "CHANGE_PROPERTY requires a finite delta")
		Kind.DETACH:
			assert(semantic_id != null, "DETACH requires a relation type")
			semantic_id.assert_kind(DomainId.Kind.RELATION_TYPE)
			assert(object_role == &"" and value == null, "DETACH names only its subject and relation type")
		Kind.DESTROY:
			assert(semantic_id == null and object_role == &"" and value == null, "DESTROY names only its subject")
		Kind.RELEASE_HELD:
			assert(semantic_id == null and object_role == &"" and value == null, "RELEASE_HELD names only the holder")
		Kind.ASSEMBLE:
			assert(semantic_id != null, "ASSEMBLE requires an assembly")
			semantic_id.assert_kind(DomainId.Kind.ASSEMBLY_DEFINITION)
			assert(object_role == &"" and value is Dictionary and not value.is_empty(), "ASSEMBLE requires parts by slot")


## Asks the World to make one object of the bound parts. `parts` maps slot id to the
## roles filling it; the subject is the first of them.
static func assemble(assembly_id, first_role: StringName, parts: Dictionary):
	return new(Kind.ASSEMBLE, first_role, assembly_id, parts)


## Aims the effect at the part of the subject in `slot_id`.
func on_part(slot_id):
	assert(slot_id != null, "on_part requires AssemblySlotId")
	slot_id.assert_kind(DomainId.Kind.ASSEMBLY_SLOT)
	part_slot = slot_id
	return self


## Asks the World to turn the subject into whatever content declares for `trigger`.
static func transform(p_subject_role: StringName, trigger: StringName):
	return new(Kind.TRANSFORM, p_subject_role, null, trigger)


## Adds `delta` to a numeric property. The World refuses a result outside its bounds,
## so a property with a minimum is a finite stock.
static func change_property(p_subject_role: StringName, property_id, delta: float):
	return new(Kind.CHANGE_PROPERTY, p_subject_role, property_id, delta)


static func change_quantity(p_subject_role: StringName, delta: Variant):
	return new(Kind.CHANGE_QUANTITY, p_subject_role, null, delta)


static func record_execution_receipt(p_subject_role: StringName, relation_type):
	return new(Kind.RECORD_EXECUTION_RECEIPT, p_subject_role, relation_type)
