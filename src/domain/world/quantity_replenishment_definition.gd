class_name QuantityReplenishmentDefinition
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Authored rule for slow replenishment of a finite quantity toward a per-entity
## capacity. Stock stays in EntityInstance.quantity; capacity and partial progress
## are World property overrides, so they persist as ordinary World state.

var id: StringName
var capacity_property
var progress_property
var seconds_empty_to_full: float
var scarcity_threshold: float
var max_multiplier: float


func _init(
	p_id: StringName,
	p_capacity_property,
	p_progress_property,
	p_seconds_empty_to_full: float = 600.0,
	p_scarcity_threshold: float = 0.25,
	p_max_multiplier: float = 1.5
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
