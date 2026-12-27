class_name ActionOutcomeDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

## One authored entry of an ordered outcome list. `condition` (a
## RequirementPredicate over World truth) and `odds` are optional; an outcome with
## neither always applies and is only valid as the last entry.

var id: StringName
var condition
var odds
var effects: Array
var event_type
## RareChance, or null.
var rare = null


func _init(p_id: StringName, p_effects: Array, p_event_type, p_condition = null, p_odds = null) -> void:
	assert(p_id != &"", "ActionOutcomeDefinition requires a stable id")
	assert(p_event_type != null, "ActionOutcomeDefinition requires EventDefinitionId")
	p_event_type.assert_kind(DomainId.Kind.EVENT_DEFINITION)
	id = p_id
	effects = p_effects.duplicate()
	event_type = p_event_type
	condition = p_condition
	odds = p_odds


func is_fallback() -> bool:
	return condition == null and odds == null and rare == null


func stable_key() -> String:
	return String(id)
