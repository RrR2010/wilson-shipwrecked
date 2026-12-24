class_name ExperienceRecorder
extends RefCounted

## Application boundary writing Wilson's ledger from what he perceived of his own
## acts, plus the relief or harm he felt from them. An act whose participants he
## did not all perceive, or whose kinds he does not know, teaches the ledger nothing.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")

var _ledger
var _beliefs
var _content
var _actor_role: StringName
## What the last step recorded, for traces.
var last_recorded: Array = []


func _init(ledger, beliefs, content, actor_role: StringName = &"actor") -> void:
	assert(ledger != null and beliefs != null and content != null, "ExperienceRecorder requires ledger, beliefs and content")
	_ledger = ledger
	_beliefs = beliefs
	_content = content
	_actor_role = actor_role


## `drive_result` is the grounded drive consequence of this step's outcome, if any.
func record(perception_result, outcome_execution_id: StringName, drive_result, elapsed: float) -> Array:
	_ledger.advance(elapsed)
	last_recorded = []
	var believed = null
	for observed in perception_result.observed_events:
		if observed.action_id == null:
			continue
		var actor = observed.perceived_bindings.get(_actor_role)
		if actor == null or not actor.equals(RuntimeWorldRef.wilson()):
			continue
		var action = _content.get_action_definition(observed.action_id)
		if action == null:
			continue
		if believed == null:
			believed = BelievedWorld.new(_beliefs)
		var kinds := {}
		var complete := true
		for role in action.roles:
			if role == _actor_role:
				continue
			var subject = observed.perceived_bindings.get(role)
			if subject == null or believed.kind_of(subject) == &"":
				complete = false
				break
			kinds[role] = believed.kind_of(subject)
		if not complete:
			continue
		var relief := {}
		var harm := 0.0
		if drive_result != null and drive_result.ok and observed.execution_id == outcome_execution_id:
			for applied in drive_result.value:
				if applied["delta"] < 0.0:
					relief[applied["drive_id"]] = -applied["delta"]
				else:
					harm += applied["delta"]
		var outcome: StringName = observed.event_type.value
		var is_new: bool = _ledger.record(action.id.value, kinds, outcome, relief, minf(1.0, harm))
		last_recorded.append({"action": action.id.value, "kinds": kinds, "outcome": outcome, "relief": relief, "new": is_new})
	return last_recorded
