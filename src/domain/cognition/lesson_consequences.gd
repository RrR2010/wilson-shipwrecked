class_name LessonConsequences
extends RefCounted

## What one lesson proposes to liking, habit and episodic memory
## (DOMAIN_OPERATIONS.md §13). It reads only the lesson, the habits held and which
## things are at hand; it knows no object and stores nothing. The owners apply
## the proposals within their own bounds.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const AssociationImpact = preload("res://src/domain/cognition/association_impact.gd")
const HabitEvidence = preload("res://src/domain/cognition/habit_evidence.gd")
const EpisodeCandidate = preload("res://src/domain/cognition/episode_candidate.gd")

## GUARDS_AND_CALIBRATION.md §11.9; calibration starts.
const VALENCE_PER_FELT := 0.2
const VALENCE_PER_SURPRISE := 0.1
const ATTACHMENT_PER_TRY := 0.05
const ATTACHMENT_PER_SURPRISE := 0.15
const HABIT_GAIN := 0.15
const HABIT_LOSS := 0.10
const DEBUT_IMPORTANCE := 0.5
## Habit cues derived from the need that pressed him.
const NEED_CUE := "need:"


static func need_cue(need_id: StringName) -> StringName:
	return StringName(NEED_CUE + String(need_id))


## `habits` are HabitStore entries; `at_hand` holds the sort keys of the things he
## could have acted on. Only a try that happened proposes anything.
func derive(lesson, habits: Array, at_hand: Dictionary) -> Dictionary:
	var result := {"association_impacts": [], "habit_evidence": [], "episode_candidates": []}
	if not lesson.tried:
		return result
	var surprise: float = lesson.surprise()
	var felt := 0.0
	for need_id in lesson.relief:
		felt += float(lesson.relief[need_id])
	felt = minf(1.0, felt)
	var valence := clampf(
		VALENCE_PER_FELT * (felt - lesson.harm) + VALENCE_PER_SURPRISE * surprise, -1.0, 1.0
	)
	var attachment := ATTACHMENT_PER_TRY + ATTACHMENT_PER_SURPRISE * absf(surprise)
	for role in _roles(lesson.bindings):
		result.association_impacts.append(AssociationImpact.new(
			lesson.bindings.get_subject(role), valence, attachment, lesson.credibility, lesson.execution_id
		))
	_habits(lesson, habits, at_hand, result.habit_evidence)
	var importance := maxf(maxf(absf(surprise), felt), lesson.harm)
	if lesson.new_outcome:
		importance = maxf(importance, DEBUT_IMPORTANCE)
	result.episode_candidates.append(EpisodeCandidate.new(
		_claim(lesson), clampf(importance, 0.0, 1.0) * lesson.credibility, lesson.execution_id, lesson.modality
	))
	return result


## Relieving the need that pressed him makes "that need, this act" stronger. Any
## other habit of that need he could have followed, and this one when it did not
## help, gets weaker.
func _habits(lesson, habits: Array, at_hand: Dictionary, result: Array) -> void:
	if lesson.need == &"":
		return
	var cue := need_cue(lesson.need)
	var intention = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, lesson.action)
	var worked: bool = lesson.relief.has(lesson.need)
	if worked:
		result.append(HabitEvidence.new(cue, intention, lesson.bindings, HABIT_GAIN, lesson.credibility, lesson.execution_id))
	for habit in habits:
		if habit["cue_id"] != cue:
			continue
		var bindings = habit["bindings"]
		var same: bool = habit["intention_id"].equals(intention) and bindings.stable_key() == lesson.bindings.stable_key()
		var could: bool = same or bindings.role_names().all(
			func(role): return at_hand.has(bindings.get_subject(role).sort_key()))
		if (worked and same) or not could:
			continue
		result.append(HabitEvidence.new(
			cue, habit["intention_id"], bindings, -HABIT_LOSS, lesson.credibility, lesson.execution_id
		))


## The episode is about the target, else the first participant, else himself.
func _claim(lesson):
	var roles := _roles(lesson.bindings)
	var role: StringName = lesson.self_role
	var subject = RuntimeWorldRef.wilson()
	if not roles.is_empty():
		role = &"target" if roles.has(&"target") else roles[0]
		subject = lesson.bindings.get_subject(role)
	return EpistemicClaim.event_claim(subject, lesson.event_type, role)


func _roles(bindings) -> Array:
	var roles: Array = bindings.role_names()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	return roles
