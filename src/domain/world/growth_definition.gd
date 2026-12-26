class_name GrowthDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Authored seeded growth (#151): while a host qualifies, progress accumulates; each
## completed attempt may create one `product` in the host's place, related to it.
## Progress and attempt count are host properties, so they are saved with the host.

## Largest population cap content may ask for.
const MAX_CAP := 64

var id: StringName
var product_type: DomainId
var required_capability: DomainId
var progress_property: DomainId
var seconds_per_attempt: float
## Product --relation--> host.
var relation_type: DomainId
var max_per_host: int
var max_per_place: int
## RenewalCondition factors on the rate.
var conditions: Array
## Optional predicate about the single role &"subject", the host.
var requirement
var chance: float
var cycle_property
## Where given, what grew comes down: {event, within, hangs}, metres from the host it may
## land and how many hang there first. A new one then takes the place of the one that has
## hung longest; with none hanging it comes down as soon as it has grown.
var falls = null


func _init(
	p_id: StringName,
	p_product_type: DomainId,
	p_required_capability: DomainId,
	p_progress_property: DomainId,
	p_seconds_per_attempt: float,
	p_relation_type: DomainId,
	p_max_per_host: int,
	p_max_per_place: int,
	p_conditions: Array = [],
	p_requirement = null,
	p_chance: float = 1.0,
	p_cycle_property = null
) -> void:
	assert(p_id != &"", "GrowthDefinition requires id")
	p_product_type.assert_kind(DomainId.Kind.ENTITY_TYPE)
	p_required_capability.assert_kind(DomainId.Kind.CAPABILITY)
	p_progress_property.assert_kind(DomainId.Kind.PROPERTY)
	p_relation_type.assert_kind(DomainId.Kind.RELATION_TYPE)
	assert(is_finite(p_seconds_per_attempt) and p_seconds_per_attempt > 0.0, "attempt period must be positive")
	assert(p_max_per_host > 0 and p_max_per_host <= MAX_CAP, "per-host cap required")
	assert(p_max_per_place > 0 and p_max_per_place <= MAX_CAP, "per-place cap required")
	assert(p_chance > 0.0 and p_chance <= 1.0, "chance must be within (0,1]")
	assert(p_chance >= 1.0 or p_cycle_property != null, "chance requires a cycle property")
	id = p_id
	product_type = p_product_type
	required_capability = p_required_capability
	progress_property = p_progress_property
	seconds_per_attempt = p_seconds_per_attempt
	relation_type = p_relation_type
	max_per_host = p_max_per_host
	max_per_place = p_max_per_place
	conditions = p_conditions.duplicate()
	requirement = p_requirement
	chance = p_chance
	cycle_property = p_cycle_property


func stable_key() -> String:
	return String(id)
