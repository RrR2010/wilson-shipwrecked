class_name QuantityReplenishmentDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RenewalCondition = preload("res://src/domain/world/renewal_condition.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")

## Authored renewal rule: a finite quantity recovers toward a per-entity capacity.
## Stock stays in EntityInstance.quantity; capacity, partial progress and the attempt
## counter are World properties, so they persist as ordinary World state.
##
## Each definition is its own scarcity pool. Its members are the active entities that
## have the capacity property and, when authored, `required_capability`. The rate is
## further scaled by `conditions` and is zero while `requirement` (role "subject") or
## the partner (a `partner_relation_type` object meeting `partner_requirement`, role
## "partner") is not satisfied. With `chance` below 1, each completed unit of progress
## is one keyed attempt.

var id: StringName
var capacity_property
var progress_property
var seconds_empty_to_full: float
var scarcity_threshold: float
var max_multiplier: float
var required_capability
var conditions: Array
var requirement
var partner_relation_type
var partner_requirement
var chance: float
var cycle_property


func _init(
	p_id: StringName,
	p_capacity_property,
	p_progress_property,
	p_seconds_empty_to_full: float = 600.0,
	p_scarcity_threshold: float = 0.25,
	p_max_multiplier: float = 1.5,
	p_required_capability = null,
	p_conditions: Array = [],
	p_requirement = null,
	p_partner_relation_type = null,
	p_partner_requirement = null,
	p_chance: float = 1.0,
	p_cycle_property = null
) -> void:
	assert(p_id != &"", "QuantityReplenishmentDefinition requires id")
	assert(p_capacity_property != null, "QuantityReplenishmentDefinition requires capacity property")
	assert(p_progress_property != null, "QuantityReplenishmentDefinition requires progress property")
	p_capacity_property.assert_kind(DomainId.Kind.PROPERTY)
	p_progress_property.assert_kind(DomainId.Kind.PROPERTY)
	assert(is_finite(p_seconds_empty_to_full) and p_seconds_empty_to_full > 0.0, "Replenishment time must be finite and positive")
	assert(is_finite(p_scarcity_threshold) and p_scarcity_threshold > 0.0 and p_scarcity_threshold <= 1.0, "Scarcity threshold must be in (0, 1]")
	assert(is_finite(p_max_multiplier) and p_max_multiplier >= 1.0, "Maximum scarcity multiplier must be finite and at least 1")
	id = p_id
	capacity_property = p_capacity_property
	progress_property = p_progress_property
	seconds_empty_to_full = p_seconds_empty_to_full
	scarcity_threshold = p_scarcity_threshold
	max_multiplier = p_max_multiplier
	if p_required_capability != null:
		p_required_capability.assert_kind(DomainId.Kind.CAPABILITY)
	for condition in p_conditions:
		assert(condition is RenewalCondition, "Renewal conditions must contain RenewalCondition")
	assert(p_requirement == null or p_requirement is RequirementPredicate, "Renewal requirement must be a RequirementPredicate")
	assert((p_partner_relation_type == null) == (p_partner_requirement == null), "Renewal partner needs both a relation type and a requirement")
	if p_partner_relation_type != null:
		p_partner_relation_type.assert_kind(DomainId.Kind.RELATION_TYPE)
		assert(p_partner_requirement is RequirementPredicate, "Renewal partner requirement must be a RequirementPredicate")
	assert(is_finite(p_chance) and p_chance > 0.0 and p_chance <= 1.0, "Renewal chance must be in (0, 1]")
	assert(p_chance >= 1.0 or p_cycle_property != null, "Renewal with chance requires an attempt counter property")
	if p_cycle_property != null:
		p_cycle_property.assert_kind(DomainId.Kind.PROPERTY)
	required_capability = p_required_capability
	conditions = p_conditions.duplicate()
	requirement = p_requirement
	partner_relation_type = p_partner_relation_type
	partner_requirement = p_partner_requirement
	chance = p_chance
	cycle_property = p_cycle_property


func stable_key() -> String:
	return String(id)
