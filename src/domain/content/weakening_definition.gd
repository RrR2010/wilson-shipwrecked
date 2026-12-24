class_name WeakeningDefinition
extends RefCounted

## One authored way Wilson's body weakens: once, by an outcome of an act, or
## steadily while a need is at or above a level. Weakening alone never kills
## (BodyWeakeningService floors it).

var action_id: StringName = &""
var event_id: StringName = &""
var amount: float = 0.0
var need_id: StringName = &""
var at: float = 0.0
var per_second: float = 0.0


static func from_outcome(p_action_id: StringName, p_event_id: StringName, p_amount: float):
	var definition = new()
	definition.action_id = p_action_id
	definition.event_id = p_event_id
	definition.amount = p_amount
	return definition


static func from_need(p_need_id: StringName, p_at: float, p_per_second: float):
	var definition = new()
	definition.need_id = p_need_id
	definition.at = p_at
	definition.per_second = p_per_second
	return definition


func stable_key() -> String:
	return "%s|%s|%s" % [need_id, action_id, event_id]
