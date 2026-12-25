class_name NeedExposureDefinition
extends "res://src/domain/content/content_definition.gd"

## Authored: a need rises while the weather holds a condition and nothing where
## Wilson is shields him from it.

var need_id: StringName
var condition_id: StringName
## At a condition value of 1.
var per_second: float
## A thing at his place that has this capability and cannot be picked up shields him.
var unless_capability: StringName


func _init(p_need_id: StringName, p_condition_id: StringName, p_per_second: float, p_unless_capability: StringName) -> void:
	assert(p_need_id != &"" and p_condition_id != &"" and p_unless_capability != &"", "NeedExposureDefinition requires need, condition and capability")
	assert(is_finite(p_per_second) and p_per_second > 0.0, "NeedExposureDefinition rate must be positive")
	need_id = p_need_id
	condition_id = p_condition_id
	per_second = p_per_second
	unless_capability = p_unless_capability


func stable_key() -> String:
	return "%s|%s|%s" % [need_id, condition_id, unless_capability]
