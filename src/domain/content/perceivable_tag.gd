class_name PerceivableTag
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Authored declaration that perception can reveal one capability or property of an
## entity, by one access route. A capability is revealed as a boolean property claim.
## Contents of a container are never declared here: they stay unknown unless a
## separate, committed inspection provides them.

const ROUTES: Array[StringName] = [&"look", &"handle", &"open"]

var target: DomainId
var route: StringName


func _init(p_target: DomainId, p_route: StringName) -> void:
	assert(p_target != null, "PerceivableTag requires a capability or property id")
	assert(p_target.kind == DomainId.Kind.CAPABILITY or p_target.kind == DomainId.Kind.PROPERTY, "PerceivableTag targets a capability or property")
	assert(ROUTES.has(p_route), "PerceivableTag route must be look, handle or open")
	target = p_target
	route = p_route


func is_capability() -> bool:
	return target.kind == DomainId.Kind.CAPABILITY


func claim_property_id() -> DomainId:
	# A capability is claimed as a boolean property with the capability's name.
	return target if not is_capability() else DomainId.property(target.value)


func sort_key() -> String:
	return "%s|%s" % [target.sort_key(), route]
