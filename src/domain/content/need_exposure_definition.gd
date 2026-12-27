class_name NeedExposureDefinition
extends "res://src/domain/content/content_definition.gd"

## Authored: a need rises while the weather holds a condition and nothing where
## Wilson is shields him from it, and may fall while he is dry or covered.

var need_id: StringName
var condition_id: StringName
## At a condition value of 1.
var per_second: float
## A thing at his place that has this capability and cannot be picked up shields him.
var unless_capability: StringName
## Fall per second while nothing exposes him to this need; 0 never falls.
var recover_per_second: float
## Empty, or how cover eases it: {property: a number on things that give cover,
## metres: how near they cover, urge: how much the weather alone makes cover worth,
## held_capability and held_share: a thing in hand, held_action: covering himself}.
var cover: Dictionary = {}


func _init(p_need_id: StringName, p_condition_id: StringName, p_per_second: float, p_unless_capability: StringName, p_recover_per_second: float = 0.0) -> void:
	assert(p_need_id != &"" and p_condition_id != &"" and p_unless_capability != &"", "NeedExposureDefinition requires need, condition and capability")
	assert(is_finite(p_per_second) and p_per_second > 0.0, "NeedExposureDefinition rate must be positive")
	need_id = p_need_id
	condition_id = p_condition_id
	per_second = p_per_second
	unless_capability = p_unless_capability
	assert(is_finite(p_recover_per_second) and p_recover_per_second >= 0.0, "NeedExposureDefinition recovery must not be negative")
	recover_per_second = p_recover_per_second


func stable_key() -> String:
	return "%s|%s|%s" % [need_id, condition_id, unless_capability]
