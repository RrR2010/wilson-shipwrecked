class_name WorldEvent
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Authoritative semantic fact emitted after an admitted World consequence.
## `action_id` is populated for ActionExecution-originated events and may be null
## for other admitted causes such as physical observations or environment rules.

var event_type
var action_id
var bindings
var execution_id: StringName
## What it was like, for whoever shows or sounds it: material, form, size, force and
## what it landed on. Never read by the mind, and empty where nothing says it.
var details: Dictionary = {}
## Name and terms (RareChance) of the rare result it is, or empty and null.
var rare_id: StringName = &""
var rare = null


func _init(p_event_type, p_action_id, p_bindings, p_execution_id: StringName) -> void:
	assert(p_event_type != null, "WorldEvent requires EventDefinitionId")
	assert(p_event_type is Object and p_event_type.has_method("assert_kind"), "event_type must be EventDefinitionId")
	p_event_type.assert_kind(DomainId.Kind.EVENT_DEFINITION)
	assert(p_bindings != null, "WorldEvent requires bindings")
	assert(p_bindings.has_method("duplicate_binding"), "WorldEvent bindings must support snapshot duplication")
	assert(p_execution_id != &"", "WorldEvent requires occurrence id")
	event_type = p_event_type
	action_id = p_action_id
	bindings = p_bindings.duplicate_binding()
	execution_id = p_execution_id
