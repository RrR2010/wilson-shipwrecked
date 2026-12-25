class_name TransformationDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Authored change of one definition into another (#150; DOMAIN_MODEL.md §12). The
## entity keeps its id and place. An interaction outcome asks for `trigger`; it names
## neither the source nor the result. Everything the instance carries over is declared
## here, so nothing is copied wholesale.

## REMAINDER is for a by-product's stock: what the changed thing did not keep.
enum Policy { COPY, SCALE, RESET, DROP, REMAINDER }
enum RelationPolicy { KEEP, REMOVE }

var id: StringName
var source_type: DomainId
var trigger: StringName
var result_type: DomainId
## Optional predicate about the single role &"subject".
var requirement
## New things born with the change: {"result_type": DomainId, "property_policies": {},
## "quantity_policy": {}}. They get the source's place and no relations.
var by_products: Array
## property key -> {"policy": Policy, "factor": float}
var property_policies: Dictionary
## {"policy": Policy, "factor": float}
var quantity_policy: Dictionary
## relation type key -> RelationPolicy
var relation_policies: Dictionary


func _init(
	p_id: StringName,
	p_source_type: DomainId,
	p_trigger: StringName,
	p_result_type: DomainId,
	p_property_policies: Dictionary,
	p_quantity_policy: Dictionary,
	p_relation_policies: Dictionary,
	p_requirement = null,
	p_by_products: Array = []
) -> void:
	assert(p_id != &"" and p_trigger != &"", "TransformationDefinition requires id and trigger")
	p_source_type.assert_kind(DomainId.Kind.ENTITY_TYPE)
	p_result_type.assert_kind(DomainId.Kind.ENTITY_TYPE)
	id = p_id
	source_type = p_source_type
	trigger = p_trigger
	result_type = p_result_type
	property_policies = p_property_policies.duplicate(true)
	quantity_policy = p_quantity_policy.duplicate()
	relation_policies = p_relation_policies.duplicate()
	requirement = p_requirement
	by_products = p_by_products.duplicate(true)


func stable_key() -> String:
	return String(id)
