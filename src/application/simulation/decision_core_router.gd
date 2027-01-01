class_name DecisionCoreRouter
extends RefCounted

## Lets the orchestrator ask the decision core: "what now?" when Wilson is free,
## "is this worth stopping for?" when he is busy. The mind is derived from his own
## needs, curiosity and ledger at each decision.

const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const AgendaChange = preload("res://src/domain/cognition/agenda_change.gd")
const AgendaPolicy = preload("res://src/domain/cognition/agenda_policy.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")
const LineOfThought = preload("res://src/domain/cognition/line_of_thought.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FirstEncounter = preload("res://src/domain/cognition/first_encounter.gd")
const OfferLimits = preload("res://src/domain/cognition/offer_limits.gd")
const Pursuit = preload("res://src/domain/cognition/pursuit.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")

var _core = Core.new()
var _drives
var _ledger
var _random
var _action_execution
var _curiosity: float
var _need_set
## CurrentIntentionStore, read only; null runs without wants.
var _agenda
## EmotionStore, read only; null runs without emotions.
var _emotions
var _content
## What he has lately been busy with, read only; null runs weigh each choice alone.
var _attention = null
var _beliefs
var _self_state
var _planner = null
var _steadiness := 0.5
## CoverKnowledge, or null: weather weighs on the offers.
var cover = null
## ShadowDecisions, or null as in the game: the same question asked of another reading,
## noted there and never acted on.
var shadow = null
## Whether what he is after holds the acts of its plan together, in choices of the
## planner alone; the game does not ask for it yet.
var holds_pursuit := false
## Trace of the last decision.
var last_record = null


func _init(drives, ledger, run_random, action_execution, curiosity: float, need_set, agenda = null, emotions = null, content = null) -> void:
	assert(drives != null and ledger != null and run_random != null, "DecisionCoreRouter requires drives, ledger and run random")
	assert(action_execution != null and need_set != null, "DecisionCoreRouter requires action execution and needs")
	_drives = drives
	_ledger = ledger
	_random = run_random
	_action_execution = action_execution
	_curiosity = curiosity
	_need_set = need_set
	_agenda = agenda
	assert((emotions == null) == (content == null), "Emotions need their content")
	_emotions = emotions
	_content = content


func follow_thoughts(attention, beliefs, self_state, steadiness: float) -> void:
	assert(attention != null and beliefs != null, "A line of thought requires his attention and beliefs")
	_attention = attention
	_beliefs = beliefs
	_self_state = self_state
	_steadiness = steadiness
	if self_state != null:
		_planner = Planner.new(_content, beliefs, self_state)


## What going on with his subject adds to these offers.
func _thread(candidates: Array) -> Array:
	if _attention == null or _attention.trail().is_empty():
		return []
	var believed = BelievedWorld.of(_beliefs)
	var from = null if _self_state == null else _self_state.point()
	var metres_to := func(subject):
		var entry = _beliefs.location_entry(subject)
		return INF if from == null or entry == null or entry.point == null else from.distance_to(entry.point)
	# A bored mind does not stay with its subject.
	var most: float = _content.attention.line_of_thought
	if _content.boredom != null:
		most *= 1.0 - _content.boredom.continuity_loss * _boredom_urgency()
	return LineOfThought.offers(candidates, _attention.trail(), believed.kind_of, metres_to,
			most, _steadiness, _content.attention.nearby_metres)


func _boredom_urgency() -> float:
	var result := 0.0
	for need_id in _need_set.boredom_ids():
		if _drives.has_need(need_id):
			result = maxf(result, _drives.urgency(need_id))
	return result


## Without what does not occur to him; the activity under way is not asked again.
func _occurring(candidates: Array, current) -> Array:
	if _attention == null or _planner == null or _content.movement == null:
		return candidates
	var needs := {}
	for need_id in _drives.need_ids():
		needs[need_id] = _drives.value(need_id)
	var running: String = "" if current == null else "%s|%s" % [current.intention_id.sort_key(), current.bindings.stable_key()]
	var met := func(place): return _attention.has_met("place|" + String(place.key()))
	return candidates.filter(func(candidate):
		return candidate.stable_key() == running or OfferLimits.keeps(
			candidate, _planner.longest_leg(candidate.bindings, candidate.steps), _content.movement.walk, needs, _attention.trail(), met))


func resolve(all_candidates: Array, current = null) -> DecisionSelectionResult:
	if shadow == null:
		return _decide(all_candidates, current, _random)
	var own_draws = RunRandomState.new(_random.run_seed, _random.decision_number)
	var decision: int = _random.decision_number
	var other: Array = shadow.offers(all_candidates)
	var result := _decide(all_candidates, current, _random)
	var record = last_record
	var planned := _decide(other, current, own_draws, shadow.wanted if holds_pursuit else null)
	shadow.note(decision, result, planned)
	if shadow.leads:
		planned.agenda.blocked_works = shadow.blocked_works
		return planned
	last_record = record
	return result


## `wanted` is what he wants now (condition -> true), or null to hold no pursuit.
func _decide(all_candidates: Array, current, random, wanted = null) -> DecisionSelectionResult:
	var candidates := _occurring(all_candidates, current)
	var mind = _mind()
	var change = AgendaChange.new()
	change.wanted = wanted
	var pursued: StringName = &"" if wanted == null or _agenda == null else Pursuit.pulling(_agenda.pursuit(), wanted)
	var wants: Array = [] if _agenda == null else _agenda.wants()
	var overwhelming := AgendaPolicy.overwhelming_needs(mind.inputs["need_urgencies"], _need_set.boredom_ids(), mind.inputs["curves"])
	var offered := AgendaPolicy.by_key(candidates)
	var kept: Array = []
	var overcome: bool = _emotions != null and _emotions.strongest() >= Rules.OVERWHELMING - Rules.COMPARISON_EPSILON
	for want in wants:
		var offers := AgendaPolicy.offers_of(offered, want.key())
		if not AgendaPolicy.serves(offers, overwhelming):
			change.drops.append([want.key(), &"overwhelming_need"])
		elif overcome and not AgendaPolicy.answers_emotion(offers):
			change.drops.append([want.key(), &"overwhelming_emotion"])
		else:
			kept.append(want)
	for candidate in candidates:
		var offers := AgendaPolicy.offers_of(offered, candidate.stable_key())
		if not AgendaPolicy.serves(offers, overwhelming) or (overcome and not AgendaPolicy.answers_emotion(offers)):
			change.refused[candidate.stable_key()] = true
	var own_offers: Array = candidates + AgendaPolicy.reminders(kept, offered)
	var offers: Array = own_offers + Pursuit.offers(candidates, _thread(candidates), pursued) + ([] if cover == null else cover.offers(candidates))
	if _attention != null and _attention.encounter != null and _content != null:
		offers.append_array(FirstEncounter.offers(candidates, _attention.encounter, _attention.encounter_stage, _content))
	var left_recently := AgendaPolicy.just_left(kept, offered)

	if current == null:
		# A meal goes on until he has had enough, while there is more at hand.
		var seeing_to: StringName = _drives.relief_need()
		last_record = _core.what_now(offers, mind, random, seeing_to, _drives.relief_acts(), left_recently, &"",
				Rules.MAX_CONTINUATIONS if seeing_to == &"" else _drives.most_relief_acts(seeing_to))
		if _agenda != null:
			change.runners_up = AgendaPolicy.runners_up(last_record, own_offers)
		if last_record.winner == null or last_record.winner.is_idle():
			return _result(null, &"idle", change)
		return _result(last_record.winner, &"what_now", change, pursued)

	var key := "%s|%s" % [current.intention_id.sort_key(), current.bindings.stable_key()]
	var running = null
	for candidate in candidates:
		if candidate.stable_key() == key:
			running = candidate
			break
	# The running activity cannot be valued when no source offers it: keep it.
	if running == null:
		return _result(null, &"keep", change)
	var progress := 0.0
	var can_stop := true
	var asleep := false
	for state in _action_execution.active_states():
		asleep = asleep or state.action_definition.asleep
		progress = state.elapsed / state.resolution_definition.duration
		can_stop = _action_execution.can_interrupt(state.execution_id)
	if asleep:
		# Nothing that merely interests him wakes him; what his body asks for does.
		offers = offers.filter(func(offer): return offer.reasons.any(func(reason): return reason.term == Rules.Term.BODILY_NEED))
	last_record = _core.worth_stopping(offers, running, progress, mind, can_stop, left_recently)
	if last_record.verdict != Core.VERDICT_SWITCH:
		return _result(null, &"keep", change)
	if _agenda != null:
		change.left = AgendaPolicy.want_for(
			running, AgendaWant.JUMPED_FROM, last_record.current_worth, AgendaPolicy.offers_of(offered, key)
		)
	return _result(last_record.winner, &"switch", change, pursued)


func _result(winner, regime: StringName, change, pursued: StringName = &"") -> DecisionSelectionResult:
	var result := DecisionSelectionResult.new(winner, regime)
	result.agenda = change
	if winner != null and change.wanted != null:
		change.pursued = Pursuit.served_by(winner, pursued)
	return result


func _mind():
	var urgencies := {}
	var unsolved: Array = []
	for need_id in _drives.need_ids():
		urgencies[need_id] = _drives.urgency(need_id)
		if urgencies[need_id] > 0.0 and not _ledger.entries().any(func(entry): return entry.relief.has(need_id)):
			unsolved.append(need_id)
	var joy: float = 0.0 if _emotions == null else _emotions.reach_shift(_content)
	var distress: float = 0.0 if _emotions == null else _emotions.distress(_content)
	var mind = DecisionMind.derive(urgencies, _curiosity, _ledger.monotony(), unsolved, joy, _need_set.boredom_ids(), _drives.curves(), distress)
	if _content != null and _content.boredom != null and _boredom_urgency() > 0.0:
		mind.discount_distance(_content.boredom.far_discount * _boredom_urgency())
	return mind
