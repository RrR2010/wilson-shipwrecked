class_name ExperienceRecorder
extends RefCounted

## Application boundary writing Wilson's ledger from what he perceived of his own
## acts, plus the relief or harm he felt from them, and returning the lesson of
## each try. An act whose participants he did not all perceive, or whose kinds he
## does not know, teaches the ledger nothing. Harm he perceives that no act of his
## brought is a lesson too, about whatever else he perceived in that event.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ActivityPlanner = preload("res://src/domain/cognition/activity_planner.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

const SOURCE_ROLE := &"source"
## A ledger "act" for what happens to him, one per perceived event kind.
const SUFFERED := "suffered:"
## What fear is about when he perceived no cause.
const UNKNOWN_CAUSE := &"unknown_cause"
## Blows of one step beyond these, the weakest first, teach nothing.
const MAX_SUFFERED_PER_STEP := 4

var _ledger
var _beliefs
var _content
var _drives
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
## `felt_harm` maps an occurrence id to what that event did to his body.
func record(perception_result, outcome_execution_id: StringName, drive_result, elapsed: float, body_harm: float = 0.0, felt_harm: Dictionary = {}) -> Array:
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
		if action == null or action.aside:
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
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
				if applied["whole"] < 0.0:
					relief[applied["drive_id"]] = -applied["whole"]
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
		# What he had been through, before this try changes it.
		var prior = _ledger.entry(action.id.value, kinds)
		var times: int = 1 if prior == null else int(prior.outcomes.get(outcome, 0)) + 1
		var failures: int = 0 if prior == null else prior.total() - int(prior.outcomes.get(outcome, 0))
		var fresh: float = 1.0 if prior == null else prior.freshness()
		var is_new: bool = _ledger.record(action.id.value, kinds, outcome, relief, minf(1.0, harm), cut)
		var lesson := Lesson.new()
		lesson.action = action.id.value
		lesson.execution_id = observed.execution_id
		lesson.event_type = observed.event_type
		if not observed.modalities.is_empty():
			lesson.modality = observed.modalities[0]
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
			lesson.tried = true
			var pressed: Array = _pressed(relief)
			lesson.need = &"" if pressed.is_empty() else pressed[0]
			var felt := {"relief": relief, "cut": cut, "pressed": pressed, "harm": lesson.harm}
			felt.merge(_shown_and_given(perception_result, bindings, believed))
			lesson.effects = _ledger.teach(action.id.value, kinds, cues, felt)
		last_recorded.append({
			"action": action.id.value, "kinds": kinds, "bindings": bindings, "outcome": outcome, "relief": relief,
			"cut": cut, "new": is_new, "harm": lesson.harm, "times": times, "failures": failures, "fresh": fresh,
			"lesson": lesson,
		})
	_record_suffered(perception_result, felt_harm)
	return last_recorded


## Only events he perceived as happening to him, and of them only what he
## perceived: the cause is whatever else took part, told apart by its features.
func _record_suffered(perception_result, felt_harm: Dictionary) -> void:
	if felt_harm.is_empty():
		return
	var suffered: Array = perception_result.observed_events.filter(func(observed):
		var actor = observed.perceived_bindings.get(_actor_role)
		return float(felt_harm.get(observed.execution_id, 0.0)) > 0.0 \
			and (actor == null or not actor.equals(RuntimeWorldRef.wilson())) \
			and observed.perceived_bindings.values().any(func(subject): return subject.equals(RuntimeWorldRef.wilson())))
	suffered.sort_custom(func(a, b):
		if felt_harm[a.execution_id] == felt_harm[b.execution_id]:
			return String(a.execution_id) < String(b.execution_id)
		return felt_harm[a.execution_id] > felt_harm[b.execution_id])
	var believed = BelievedWorld.of(_beliefs)
	for observed in suffered.slice(0, MAX_SUFFERED_PER_STEP):
		var lesson := Lesson.new()
		lesson.origin = Lesson.SUFFERED
		lesson.action = StringName(SUFFERED + String(observed.event_type.value))
		lesson.execution_id = observed.execution_id
		lesson.event_type = observed.event_type
		lesson.outcome = observed.event_type.value
		if not observed.modalities.is_empty():
			lesson.modality = observed.modalities[0]
		lesson.credibility = _credibility(perception_result, observed.execution_id)
		lesson.tried = true
		lesson.harm = minf(1.0, float(felt_harm[observed.execution_id]))
		lesson.bindings = RoleBinding.new()
		var roles: Array = observed.perceived_bindings.keys()
		roles.sort_custom(func(a, b): return String(a) < String(b))
		for role in roles:
			var subject = observed.perceived_bindings[role]
			if subject.equals(RuntimeWorldRef.wilson()):
				lesson.self_role = role
				continue
			lesson.bindings.bind(role, subject)
			if believed.kind_of(subject) != &"":
				lesson.kinds[role] = believed.kind_of(subject)
		if lesson.bindings.role_names().is_empty():
			# No cause to learn about: it simply came out of nowhere.
			lesson.effects = [{"effect": ExperienceLedger.HURTS, "expected": 0.0, "occurred": true, "surprise": 1.0}]
		else:
			lesson.cues = FeatureCues.derive(null, lesson.bindings, believed, _content, &"")
			lesson.new_outcome = _ledger.record(lesson.action, lesson.kinds, lesson.outcome, {}, lesson.harm)
			lesson.effects = _ledger.teach(lesson.action, lesson.kinds, lesson.cues, {"harm": lesson.harm})
		last_recorded.append({
			"action": lesson.action, "kinds": lesson.kinds, "bindings": lesson.bindings, "outcome": lesson.outcome,
			"relief": {}, "cut": [], "new": lesson.new_outcome, "harm": lesson.harm, "times": 1, "failures": 0, "fresh": 1.0,
			"lesson": lesson,
		})


## How sure the senses were of it.
func _credibility(perception_result, execution_id: StringName) -> float:
	for item in perception_result.evidence:
		if item.source_execution_id == execution_id:
			return item.confidence
	return 1.0


## The features a try with these participants would be judged by, as he sees them now.
func cues_for(action_name: StringName, bindings) -> Array:
	var action = _content.get_action_definition_by_name(action_name)
	return FeatureCues.derive(action, bindings, BelievedWorld.of(_beliefs), _content, _actor_role)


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
	for capability_name in _content.capability_names():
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
			if _content.knows_capability(name) and claim.value == true and believed.property_value(subject, name) != true:
				gives[name] = true
	# With nothing hanging from it, that nothing came down tells him nothing.
	var hanging: Dictionary = ActivityPlanner.hanging_in(_beliefs, believed, _content)
	if not roles.any(func(role): return hanging.has(bindings.get_subject(role).key())):
		shown[ExperienceLedger.HANGING] = true
	# What it let go of is now where he can have it.
	for observed in perception_result.observed_events:
		var source = observed.perceived_bindings.get(SOURCE_ROLE)
		var thing = observed.perceived_bindings.get(Responses.TARGET)
		if source == null or thing == null or observed.action_id != null or thing.equals(RuntimeWorldRef.wilson()) \
				or not roles.any(func(role): return bindings.get_subject(role).equals(source)):
			continue
		gives[ExperienceLedger.HANGING] = true
		for name in believed.features_of(thing):
			if _content.knows_capability(name) and believed.property_value(thing, name) == true \
					and not roles.any(func(role): return believed.property_value(bindings.get_subject(role), name) == true):
				gives[name] = true
	var given: Array = gives.keys()
	given.sort_custom(func(a, b): return String(a) < String(b))
	return {"gives": given, "shown": shown.keys()}
