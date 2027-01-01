class_name PlannedOffers
extends RefCounted

## The offers of one decision with their reasons of need, confrontation and the work
## under way (`goals`, `fills` and `site` of the view, see GoalMotives) thought of
## backwards from what he wants, as new candidates: the ones given are not touched. Every
## other reason, the steps and the goals stay. An odd act serves no plan. What is new pulls
## him less while a need or a strong emotion has hold of him; a need leaves him curious
## about what may serve it, an emotion about nothing. While his body urges him, work and
## what is new count only on what relieves it.

const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const BackwardPlanner = preload("res://src/domain/cognition/backward_planner.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")

## Sources of ExperienceCandidateSource whose reasons of need the planner gives instead.
const REPLACED: Array[StringName] = [&"knowledge", &"ledger", &"consequence", &"bringing_down"]

## Source of the pull of a work in SiteProjectCandidateSource.
const WORK: StringName = &"project"
## Reasons of what is new, beside all of Term.CURIOSITY.
const NOVEL: Array[StringName] = [&"novelty", &"explore"]
## Sources that only look for what may ease a need.
const LOOKING: Array[StringName] = [&"explore", &"search"]
## A work that answers an urgent need still counts when it may stand within this time.
const WORK_SECONDS := 120.0
## What a strong emotion calls for when it takes him up; one that makes him look closer does not.
const GRIPPING: Array[StringName] = [EmotionDefinition.CONFRONT, EmotionDefinition.AVOID]


## Leaves in `view` as `blocked` the goals every way he knows has failed him for.
static func of(candidates: Array, ledger, drives, emotions, content, view: Dictionary) -> Array:
	var planner = BackwardPlanner.new(ActExpectations.new(ledger, content), content, drives, view)
	var planned := {}
	for found in planner.plan(MotiveProjection.project(drives, emotions, content, view.get("goals", [])) + view.get("asides", []), candidates):
		planned[found.stable_key()] = found.reasons
	view["blocked"] = planner.blocked
	var with_body := {}
	for state in emotions.active():
		with_body[StringName(state.key())] = state.subject != null
	var held := gripped(drives, emotions, content)
	var aside := Rules.novelty_left(held[0], held[1])
	var serving := Rules.novelty_left(0.0, held[1])
	var result: Array = candidates.map(func(candidate):
		var reasons: Array = planned.get(candidate.stable_key(), [])
		var install := _installs(candidate, content)
		var shut: bool = install and _about(candidate, view.get("shut", []))
		var of_goal: bool = shut or install and view.get("site") != null and _about(candidate, [view.site])
		return _thought_over(candidate, reasons, with_body, serving if _serves(reasons, drives) else aside, install and not shut, of_goal))
	return _urged(result, drives, content, view)


static func _urged(offers: Array, drives, content, view: Dictionary) -> Array:
	var boredom: Array = content.need_set().boredom_ids()
	var urgent: Array = drives.need_ids().filter(func(need_id):
		return not boredom.has(need_id) and drives.value(need_id) >= DriveState.URGENT_ENTER)
	if urgent.is_empty():
		return offers
	var answers: StringName = view.get("answers", &"")
	var by_work: bool = urgent.has(answers) and view.has("seconds") and not offers.any(func(offer):
		return not _installs(offer, content) and _relieves(offer, [answers], LOOKING))
	return offers.map(func(offer):
		if _relieves(offer, urgent):
			return offer
		var kept: Array = offer.reasons.filter(func(reason):
			if reason.term == Rules.Term.GOAL:
				return by_work and reason.source == &"planner" \
						and view.seconds.call(offer, reason.detail.acts.slice(1)) * view.slots_left <= WORK_SECONDS
			return not _of_what_is_new(reason))
		return offer if kept.size() == offer.reasons.size() else _with(offer, kept))


static func _relieves(offer, needs: Array, but_from: Array = []) -> bool:
	return offer.reasons.any(func(reason):
		return reason.term == Rules.Term.BODILY_NEED and reason.value > 0.0 and needs.has(reason.key) and not but_from.has(reason.source))


static func _of_what_is_new(reason) -> bool:
	return reason.term == Rules.Term.CURIOSITY or reason.term == Rules.Term.BOREDOM_RELIEF and NOVEL.has(reason.source)


static func _about(candidate, things: Array) -> bool:
	return candidate.bindings.role_names().any(func(role):
		return things.any(func(thing): return candidate.bindings.get_subject(role).equals(thing)))


## Whether it ends in setting a part in a site.
static func _installs(candidate, content) -> bool:
	return candidate.steps.any(func(step):
		var resolution = content.get_action_resolution_definition(step.resolution_id) if step.kind == ActivityStep.Kind.ACT else null
		return resolution != null and resolution.installs_slot != null)


## Whether it is a step of a plan for a need that asks. A walk that might also turn up
## something for it is not: the pull of an unseen place is not about the need.
static func _serves(reasons: Array, drives) -> bool:
	return reasons.any(func(reason): return reason.term == Rules.Term.BODILY_NEED and reason.value > 0.0 and drives.urgency(reason.key) > 0.0)


## What has hold of him: the value of his strongest need but boredom, and the intensity
## of the strongest emotion that grips him.
static func gripped(drives, emotions, content) -> Array:
	var boredom: Array = content.need_set().boredom_ids()
	var need := 0.0
	for need_id in drives.need_ids():
		if not boredom.has(need_id):
			need = maxf(need, drives.value(need_id))
	var grip := 0.0
	for state in emotions.active():
		var definition = content.get_emotion_definition(state.emotion)
		if definition != null and GRIPPING.any(func(response): return definition.calls_for(response, state.intensity())):
			grip = maxf(grip, state.intensity())
	return [need, grip]


static func _thought_over(candidate, planned: Array, with_body: Dictionary, novelty: float, install: bool, of_goal: bool):
	var reasons: Array = []
	for reason in candidate.reasons:
		if novelty < 1.0 and _of_what_is_new(reason):
			reasons.append(reason.with_value(reason.value * novelty, reason.detail.merged({"novelty_left": novelty})))
			continue
		if of_goal and reason.term == Rules.Term.GOAL and reason.source == WORK:
			continue
		# What the last part of a work is worth is the work's own reason.
		if reason.term == Rules.Term.BODILY_NEED and REPLACED.has(reason.source) and not install:
			continue
		if reason.term == Rules.Term.EMOTION and reason.detail.get("response", &"") == EmotionDefinition.CONFRONT and with_body.get(reason.key, false):
			continue
		reasons.append(_for_one_need(reason) if reason.term == Rules.Term.BODILY_NEED and reason.source == &"tool" else reason)
	var result = _with(candidate, reasons + planned)
	# Acting on an emotion takes no reach.
	if planned.any(func(reason): return reason.term == Rules.Term.EMOTION):
		result.rung = Rules.Rung.ROUTINE
	return result


static func _with(candidate, reasons: Array):
	var result = WorthCandidate.new(candidate.intention_id, candidate.bindings, candidate.rung, reasons)
	result.goals = candidate.goals.duplicate()
	result.odd = candidate.odd
	result.steps = candidate.steps
	result.scope = candidate.scope
	return result


## A tool to be made and a plan for the same need are one reason, not two.
static func _for_one_need(reason):
	var result = WorthReason.new(reason.term, reason.value, reason.source, reason.key, reason.detail,
			Motive.condition_of(Motive.RELIEVED, String(reason.key)))
	result.band = reason.band
	return result
