class_name PlannedOffers
extends RefCounted

## The offers of one decision with what they do for his needs, his anger and the work
## under way (`goals`, `fills` and `site` of the view, see GoalMotives) thought of
## backwards from what he wants, as new candidates: the ones given are not touched. The
## reasons they come with and the steps stay. An odd act serves no plan. What is new pulls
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

## Reasons of what is new, beside all of Term.CURIOSITY.
const NOVEL: Array[StringName] = [&"novelty", &"explore"]
## Sources that only look for what may ease a need.
const LOOKING: Array[StringName] = [&"explore", &"search"]
## A work that answers an urgent need still counts when it may stand within this time.
const WORK_SECONDS := 120.0


## Leaves in `view` as `blocked` the goals every way he knows has failed him for.
static func of(candidates: Array, ledger, drives, emotions, content, view: Dictionary) -> Array:
	var planner = BackwardPlanner.new(ActExpectations.new(ledger, content), content, drives, view)
	var planned := {}
	for found in planner.plan(MotiveProjection.project(drives, emotions, content, view.get("goals", [])) + view.get("asides", []), candidates):
		planned[found.stable_key()] = found.reasons
	view["blocked"] = planner.blocked
	var held := gripped(drives, emotions, content)
	var urgent := _urgent(drives, content)
	# Nothing he knows or could look for eases what urges him: then what is new is all he has.
	var helpless: bool = not urgent.is_empty() and not candidates.any(func(candidate):
		return _eases((candidate.reasons + planned.get(candidate.stable_key(), [])).filter(_is_more_than_a_guess), urgent))
	if helpless:
		held[0] = 0.0
	var aside := Rules.novelty_left(held[0], held[1])
	var serving := Rules.novelty_left(0.0, held[1])
	var result: Array = candidates.map(func(candidate):
		var reasons: Array = planned.get(candidate.stable_key(), [])
		var shut: bool = _installs(candidate, content) and _about(candidate, view.get("shut", []))
		return _thought_over(candidate, reasons, serving if _serves(reasons, drives) else aside, serving, shut,
				_strain(candidate, reasons, content, view.get("tiredness", 0.0))))
	return _urged(result, urgent, helpless, content, view)


static func _urgent(drives, content) -> Array:
	var boredom: Array = content.need_set().boredom_ids()
	return drives.need_ids().filter(func(need_id):
		return not boredom.has(need_id) and drives.value(need_id) >= DriveState.URGENT_ENTER)


static func _urged(offers: Array, urgent: Array, helpless: bool, content, view: Dictionary) -> Array:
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
			return helpless or not _of_what_is_new(reason))
		return offer if kept.size() == offer.reasons.size() else _with(offer, kept))


static func _relieves(offer, needs: Array, but_from: Array = []) -> bool:
	return _eases(offer.reasons, needs, but_from)


## An act he only faintly hopes will do is no way to meet the need; a plan of several is.
static func _is_more_than_a_guess(reason) -> bool:
	return reason.source != &"planner" or reason.detail.acts.size() > 1 or reason.detail.chance >= Rules.FAMILIAR_HUNCH


static func _eases(reasons: Array, needs: Array, but_from: Array = []) -> bool:
	return reasons.any(func(reason):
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
		if definition != null and definition.grips(state.intensity()):
			grip = maxf(grip, state.intensity())
	return [need, grip]


## A blow struck in anger costs a tired body more, like going after someone does (that is
## already in the effort of an act that only confronts).
static func _strain(candidate, planned: Array, content, tiredness: float) -> float:
	var action = content.get_action_definition_by_name(candidate.intention_id.value)
	var hits: bool = action != null and action.confronts != null and not action.at_range and not action.responses.has(EmotionDefinition.CONFRONT)
	return Rules.EFFORT_TIRED * tiredness if hits and planned.any(func(reason): return reason.term == Rules.Term.EMOTION) else 0.0


static func _thought_over(candidate, planned: Array, novelty: float, looking: float, shut: bool, strain: float):
	var effort := 0.0
	var reasons: Array = []
	for reason in candidate.reasons:
		if novelty < 1.0 and _of_what_is_new(reason):
			reasons.append(reason.with_value(reason.value * novelty, reason.detail.merged({"novelty_left": novelty})))
			continue
		# A strong emotion leaves little wish to look closer at what startled him.
		if looking < 1.0 and reason.term == Rules.Term.EMOTION and reason.detail.get("response") == EmotionDefinition.EXAMINE:
			reasons.append(reason.with_value(reason.value * looking, reason.detail.merged({"novelty_left": looking})))
			continue
		# Nothing of a blocked work tempts him, what its last part is worth included.
		if shut and reason.term == Rules.Term.BODILY_NEED:
			continue
		if reason.term == Rules.Term.EFFORT:
			effort += reason.value
		reasons.append(_for_one_need(reason) if reason.term == Rules.Term.BODILY_NEED and reason.source == &"tool" else reason)
	strain = minf(strain, Rules.TERM_MAX[Rules.Term.EFFORT] - effort)
	if strain > 0.0:
		reasons.append(WorthReason.new(Rules.Term.EFFORT, strain, &"effort", &"strain"))
	var result = _with(candidate, reasons + planned)
	# Acting on an emotion takes no reach.
	if planned.any(func(reason): return reason.term == Rules.Term.EMOTION):
		result.rung = Rules.Rung.ROUTINE
	return result


static func _with(candidate, reasons: Array):
	var result = WorthCandidate.new(candidate.intention_id, candidate.bindings, candidate.rung, reasons)
	result.goals = candidate.goals.filter(func(need_id):
		return reasons.any(func(reason): return reason.term == Rules.Term.BODILY_NEED and reason.key == need_id))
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
