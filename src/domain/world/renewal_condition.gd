class_name RenewalCondition
extends RefCounted

## How one environmental magnitude in [0,1] changes a renewal rate. The rate factor
## moves linearly from `factor_without` (magnitude 0) to `factor_with` (magnitude 1):
## (0, 1) requires the condition, (1, 2) speeds renewal up, (1, 0) harms it.
## A factor never goes below zero, so a condition can stop renewal, never remove stock.

var condition_id: StringName
var factor_without: float
var factor_with: float


func _init(p_condition_id: StringName, p_factor_without: float, p_factor_with: float) -> void:
	assert(p_condition_id != &"", "RenewalCondition requires condition id")
	assert(is_finite(p_factor_without) and p_factor_without >= 0.0, "Renewal factor must be finite and non-negative")
	assert(is_finite(p_factor_with) and p_factor_with >= 0.0, "Renewal factor must be finite and non-negative")
	condition_id = p_condition_id
	factor_without = p_factor_without
	factor_with = p_factor_with


func factor(magnitude: float) -> float:
	return lerpf(factor_without, factor_with, clampf(magnitude, 0.0, 1.0))
