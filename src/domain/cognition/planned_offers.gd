class_name PlannedOffers
extends RefCounted

## The offers of one decision with their reasons of need and confrontation thought of
## backwards from what he wants, as new candidates: the ones given are not touched. Every
## other reason, the steps and the goals stay. An odd act serves no plan and is passed on.

const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const BackwardPlanner = preload("res://src/domain/cognition/backward_planner.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")

## Sources of ExperienceCandidateSource whose reasons of need the planner gives instead.
const REPLACED: Array[StringName] = [&"knowledge", &"ledger", &"consequence", &"bringing_down"]


static func of(candidates: Array, ledger, drives, emotions, content, view: Dictionary) -> Array:
	var planner = BackwardPlanner.new(ActExpectations.new(ledger, content), content, drives, view)
	var planned := {}
	for found in planner.plan(MotiveProjection.project(drives, emotions, content), candidates):
		planned[found.stable_key()] = found.reasons
	var with_body := {}
	for state in emotions.active():
		with_body[StringName(state.key())] = state.subject != null
	return candidates.map(func(candidate): return candidate if candidate.odd else _thought_over(candidate, planned.get(candidate.stable_key(), []), with_body))


static func _thought_over(candidate, planned: Array, with_body: Dictionary):
	var reasons: Array = []
	for reason in candidate.reasons:
		if reason.term == Rules.Term.BODILY_NEED and REPLACED.has(reason.source):
			continue
		if reason.term == Rules.Term.EMOTION and reason.detail.get("response", &"") == EmotionDefinition.CONFRONT and with_body.get(reason.key, false):
			continue
		reasons.append(_for_one_need(reason) if reason.term == Rules.Term.BODILY_NEED and reason.source == &"tool" else reason)
	var result = WorthCandidate.new(candidate.intention_id, candidate.bindings, candidate.rung, reasons + planned)
	# Acting on an emotion takes no reach.
	if planned.any(func(reason): return reason.term == Rules.Term.EMOTION):
		result.rung = Rules.Rung.ROUTINE
	result.goals = candidate.goals.duplicate()
	result.steps = candidate.steps
	result.scope = candidate.scope
	return result


## A tool to be made and a plan for the same need are one reason, not two.
static func _for_one_need(reason):
	var result = WorthReason.new(reason.term, reason.value, reason.source, reason.key, reason.detail,
			Motive.condition_of(Motive.RELIEVED, String(reason.key)))
	result.band = reason.band
	return result
