class_name IntentionBootstrapSeed
extends RefCounted

var intention_id
var bindings
var selected_step_id: StringName
var steps: Array
var step_elapsed: float


func _init(p_intention_id, p_bindings, p_selected_step_id: StringName, p_steps: Array = [], p_step_elapsed: float = 0.0) -> void:
	assert(p_intention_id != null, "IntentionBootstrapSeed requires intention id")
	assert(p_bindings != null, "IntentionBootstrapSeed requires bindings")
	assert(p_selected_step_id != &"", "IntentionBootstrapSeed requires selected step id")
	intention_id = p_intention_id
	bindings = p_bindings.duplicate_binding()
	selected_step_id = p_selected_step_id
	assert(is_finite(p_step_elapsed) and p_step_elapsed >= 0.0, "IntentionBootstrapSeed step time must be finite and non-negative")
	steps = p_steps.duplicate()
	step_elapsed = p_step_elapsed
