class_name EpistemicClaim
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const SemanticValueKey = preload("res://src/domain/core/semantic_value_key.gd")

## Closed tagged algebra for durable Wilson-relative claims.
## Claim identity is explicit and deterministic; no generic predicate/argument
## serialization participates in durable belief identity.

enum Kind {
	PROPERTY,
	RELATION,
	EVENT,
	QUANTITY,
	## General knowledge: this action relieves this need. About the action, not
	## about any thing; it applies to whatever shows the named capability.
	RELIEF,
}

## Relation types that say where a subject is. Each subject has at most one current
## belief among them (DOMAIN_EPISTEMIC_INVESTIGATION.md, last-seen location).
const LOCATION_RELATIONS: Array[StringName] = [&"at_place", &"inside", &"on_top_of", &"held_by", &"carried_by", &"attached_to"]

var kind: int
var subject
var semantic_id
var value: Variant = null
var object = null
var role_name: StringName = &""


func _init(
	p_kind: int,
	p_subject,
	p_semantic_id = null,
	p_value: Variant = null,
	p_object = null,
	p_role_name: StringName = &""
) -> void:
	assert(p_kind >= 0 and p_kind < Kind.size(), "Invalid EpistemicClaim kind")
	assert(p_subject != null, "EpistemicClaim requires subject")
	assert(p_subject is Object and p_subject.has_method("sort_key"), "EpistemicClaim subject requires stable semantic identity")
	kind = p_kind
	subject = p_subject
	semantic_id = p_semantic_id
	value = p_value
	object = p_object
	role_name = p_role_name
	match kind:
		Kind.PROPERTY:
			assert(semantic_id != null, "Property claim requires semantic id")
			semantic_id.assert_kind(DomainId.Kind.PROPERTY)
			assert(value != null, "Property claim requires value")
			assert(SemanticValueKey.supports(value), "Property claim requires bounded semantic value")
			assert(object == null and role_name == &"", "Property claim carries only subject/property/value")
		Kind.RELATION:
			assert(semantic_id != null, "Relation claim requires semantic id")
			semantic_id.assert_kind(DomainId.Kind.RELATION_TYPE)
			assert(object != null, "Relation claim requires object")
			assert(object is Object and object.has_method("sort_key"), "Relation claim object requires stable semantic identity")
			assert(value == null and role_name == &"", "Relation claim carries only subject/relation/object")
		Kind.EVENT:
			assert(semantic_id != null, "Event claim requires semantic id")
			semantic_id.assert_kind(DomainId.Kind.EVENT_DEFINITION)
			assert(role_name != &"", "Event claim requires perceived role")
			assert(value == null and object == null, "Event claim carries only subject/event/role")
		Kind.QUANTITY:
			assert(semantic_id == null, "Quantity claim has no semantic id")
			assert(value is int or value is float, "Quantity claim requires numeric value")
			assert(not (value is float) or is_finite(value), "Quantity claim requires finite value")
			assert(float(value) >= 0.0, "Quantity claim cannot be negative")
			assert(object == null and role_name == &"", "Quantity claim carries only subject/value")
		Kind.RELIEF:
			subject.assert_kind(DomainId.Kind.ACTION)
			assert(semantic_id != null, "Relief claim requires a need")
			semantic_id.assert_kind(DomainId.Kind.SEMANTIC_CONCEPT)
			assert((value is int or value is float) and float(value) > 0.0 and float(value) <= 1.0, "Expected relief must be within (0,1]")
			assert((object == null) == (role_name == &""), "Relief claim names a role and its capability together")
			if object != null:
				object.assert_kind(DomainId.Kind.CAPABILITY)


static func property_claim(p_subject, property_id, p_value: Variant):
	return new(Kind.PROPERTY, p_subject, property_id, p_value)


static func relation_claim(p_subject, relation_type, p_object):
	return new(Kind.RELATION, p_subject, relation_type, null, p_object)


static func event_claim(p_subject, event_type, p_role_name: StringName):
	return new(Kind.EVENT, p_subject, event_type, null, null, p_role_name)


static func quantity_claim(p_subject, p_quantity: Variant):
	return new(Kind.QUANTITY, p_subject, null, p_quantity)


## `p_expected_relief` is how much he expects it to help before having felt it; it
## is not part of the claim's identity. Without a capability the knowledge is about
## the action itself.
static func relief_claim(p_action_id, p_need_id, p_expected_relief: Variant, p_role_name: StringName = &"", p_capability_id = null):
	return new(Kind.RELIEF, p_action_id, p_need_id, p_expected_relief, p_capability_id, p_role_name)


func tag() -> StringName:
	match kind:
		Kind.PROPERTY: return &"property_claim"
		Kind.RELATION: return &"relation_claim"
		Kind.EVENT: return &"event_claim"
		Kind.QUANTITY: return &"quantity_claim"
		Kind.RELIEF: return &"relief_claim"
	return &"unknown_claim"


func is_location() -> bool:
	return kind == Kind.RELATION and LOCATION_RELATIONS.has(semantic_id.value)


func referenced_subjects() -> Array:
	var result: Array = [subject]
	if kind == Kind.RELATION:
		result.append(object)
	return result


func key() -> StringName:
	match kind:
		Kind.PROPERTY:
			return StringName("property|%s|%s|%s" % [subject.sort_key(), semantic_id.sort_key(), SemanticValueKey.canonical(value)])
		Kind.RELATION:
			return StringName("relation|%s|%s|%s" % [subject.sort_key(), semantic_id.sort_key(), object.sort_key()])
		Kind.EVENT:
			return StringName("event|%s|%s|role:%s" % [subject.sort_key(), semantic_id.sort_key(), String(role_name)])
		Kind.QUANTITY:
			return StringName("quantity|%s|%s" % [subject.sort_key(), SemanticValueKey.canonical(value)])
		Kind.RELIEF:
			var capability: String = "" if object == null else object.sort_key()
			return StringName("relief|%s|%s|role:%s|%s" % [subject.sort_key(), semantic_id.sort_key(), String(role_name), capability])
	assert(false, "Unsupported EpistemicClaim kind")
	return &""


func sort_key() -> String:
	return String(key())
