class_name ExperienceRecorder
extends RefCounted

## Application boundary writing Wilson's ledger from what he perceived of his own
## acts, plus the relief or harm he felt from them, and returning the lesson of
## each try. An act whose participants he did not all perceive, or whose kinds he
## does not know, teaches the ledger nothing.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

var _ledger
var _beliefs
var _content
var _drives
var _actor_role: StringName
## What the last step recorded, for traces.
var last_recorded: Array = []

## A feeling hunch this strong means he counted on relief.
const EXPECTED_HUNCH := 0.5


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
		var cues: Array = FeatureCues.derive(action, bindings, believed, _content, _actor_role)
		# What he expected and had been through, before this try changes either.
		var prior = _ledger.entry(action.id.value, kinds)
		var expected: bool = (prior != null and not prior.relief.is_empty()) \
				or _drives.need_ids().any(func(need_id):
					return _ledger.predict(action.id.value, ExperienceLedger.FEELS + String(need_id), cues) >= EXPECTED_HUNCH)
		var times: int = 1 if prior == null else int(prior.outcomes.get(outcome, 0)) + 1
		var failures: int = 0 if prior == null else prior.total() - int(prior.outcomes.get(outcome, 0))
		var is_new: bool = _ledger.record(action.id.value, kinds, outcome, relief, minf(1.0, harm), cut)
		var lesson := Lesson.new()
		lesson.action = action.id.value
		lesson.bindings = bindings
		lesson.kinds = kinds
		lesson.cues = cues
		lesson.outcome = outcome
		lesson.new_outcome = is_new
		lesson.relief = relief
		lesson.harm = minf(1.0, harm)
		# Only a try that happened, with its felt result at hand, tests anything.
		if drive_result != null and drive_result.ok and observed.execution_id == outcome_execution_id \
				and outcome != ContentRegistry.ATTEMPT_REJECTED_EVENT:
			var pressed: Array = _pressed(relief)
			lesson.need = &"" if pressed.is_empty() else pressed[0]
			var felt := {"relief": relief, "cut": cut, "pressed": pressed, "harm": lesson.harm}
			felt.merge(_shown_and_given(perception_result, bindings, believed))
			lesson.effects = _ledger.teach(action.id.value, kinds, cues, felt)
		last_recorded.append({
			"action": action.id.value, "kinds": kinds, "bindings": bindings, "outcome": outcome, "relief": relief,
			"cut": cut, "new": is_new, "harm": lesson.harm, "expected": expected, "times": times, "failures": failures,
			"lesson": lesson,
		})
	return last_recorded


## The features a try with these participants would be judged by, as he sees them now.
func cues_for(action_name: StringName, bindings) -> Array:
	var action = _content.get_action_definition_by_name(action_name)
	return FeatureCues.derive(action, bindings, BelievedWorld.new(_beliefs), _content, _actor_role)


## Needs that pressed as he tried, before any relief; the strongest first.
func _pressed(relief: Dictionary) -> Array:
	var before := {}
	for need_id in _drives.need_ids():
		var value: float = _drives.value(need_id) + float(relief.get(need_id, 0.0))
		if value > DriveState.PRESSING_EXIT:
			before[need_id] = value
	var result: Array = before.keys()
	result.sort_custom(func(a, b): return String(a) < String(b) if before[a] == before[b] else before[a] > before[b])
	return result


## `gives`: capabilities a participant seen to have become something else now
## shows and did not before. `shown`: those every participant showed already.
func _shown_and_given(perception_result, bindings, believed) -> Dictionary:
	var gives := {}
	var shown := {}
	var roles: Array = bindings.role_names()
	for capability_name in CapabilityCatalog.ADMITTED + CapabilityCatalog.RESERVED:
		if not roles.is_empty() and roles.all(func(role):
				return believed.property_value(bindings.get_subject(role), capability_name) == true):
			shown[capability_name] = true
	for role in roles:
		var subject = bindings.get_subject(role)
		var seen: Array = perception_result.evidence.map(func(item): return item.claim).filter(
			func(claim): return claim.kind == EpistemicClaim.Kind.PROPERTY and claim.subject.equals(subject)
		)
		if not seen.any(func(claim): return claim.semantic_id.value == BelievedWorld.KIND_PROPERTY \
				and String(claim.value) != "" and StringName(claim.value) != believed.kind_of(subject)):
			continue
		for claim in seen:
			var name: StringName = claim.semantic_id.value
			if CapabilityCatalog.is_known(name) and claim.value == true and believed.property_value(subject, name) != true:
				gives[name] = true
	var given: Array = gives.keys()
	given.sort_custom(func(a, b): return String(a) < String(b))
	return {"gives": given, "shown": shown.keys()}
