class_name ExperienceRecorder
extends RefCounted

## Application boundary writing Wilson's ledger from what he perceived of his own
## acts, plus the relief or harm he felt from them. An act whose participants he
## did not all perceive, or whose kinds he does not know, teaches the ledger nothing.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const KnowledgeRevision = preload("res://src/domain/cognition/relief_knowledge_revision.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

var _ledger
var _beliefs
var _content
var _drives
var _revision = KnowledgeRevision.new()
var _actor_role: StringName
## What the last step recorded, for traces.
var last_recorded: Array = []


func _init(ledger, beliefs, content, drives, actor_role: StringName = &"actor") -> void:
	assert(ledger != null and beliefs != null and content != null and drives != null, "ExperienceRecorder requires ledger, beliefs, content and needs")
	_ledger = ledger
	_beliefs = beliefs
	_content = content
	_drives = drives
	_actor_role = actor_role


## `drive_result` is the grounded drive consequence of this step's outcome, if any.
func record(perception_result, outcome_execution_id: StringName, drive_result, elapsed: float, body_harm: float = 0.0) -> Array:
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
		var cut: Array = []
		if drive_result != null and drive_result.ok and observed.execution_id == outcome_execution_id:
			for applied in drive_result.value:
				if applied["delta"] < 0.0:
					relief[applied["drive_id"]] = -applied["delta"]
					if applied["cut"]:
						cut.append(applied["drive_id"])
				else:
					harm += applied["delta"]
		var bindings = RoleBinding.new()
		for role in kinds:
			bindings.bind(role, observed.perceived_bindings[role])
		if observed.execution_id == outcome_execution_id:
			harm += body_harm
		var outcome: StringName = observed.event_type.value
		# What he expected and had been through, before this try changes either.
		var prior = _ledger.entry(action.id.value, kinds)
		var expected: bool = not believed.known_reliefs(action.id.value, bindings).is_empty() \
				or (prior != null and not prior.relief.is_empty())
		var times: int = 1 if prior == null else int(prior.outcomes.get(outcome, 0)) + 1
		var failures: int = 0 if prior == null else prior.total() - int(prior.outcomes.get(outcome, 0))
		# Only a try that happened, with its felt result at hand, tests what he knew.
		if drive_result != null and drive_result.ok and observed.execution_id == outcome_execution_id \
				and outcome != ContentRegistry.ATTEMPT_REJECTED_EVENT:
			for evidence in _revision.derive(_beliefs, believed, action.id.value, observed, relief, _drives):
				_beliefs.apply_evidence(evidence)
		var is_new: bool = _ledger.record(action.id.value, kinds, outcome, relief, minf(1.0, harm), cut)
		last_recorded.append({
			"action": action.id.value, "kinds": kinds, "bindings": bindings, "outcome": outcome, "relief": relief,
			"cut": cut, "new": is_new, "harm": minf(1.0, harm), "expected": expected, "times": times, "failures": failures,
		})
	return last_recorded
