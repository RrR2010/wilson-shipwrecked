class_name AgendaPolicy
extends RefCounted

## Pure rules of the agenda's wants (GUARDS_AND_CALIBRATION.md §11.2-§11.3): what
## a want adds to a decision, what becomes one and what an overwhelming need
## clears. It reads candidates and wants and mutates nothing.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")

const WANT_SOURCE: StringName = &"want"


## Needs so pressing that other interests are dropped. Boredom never is.
static func overwhelming_needs(need_urgencies: Dictionary, boredom_needs: Array, curves: Dictionary = {}) -> Array:
	var result: Array = []
	for need_id in need_urgencies:
		if not boredom_needs.has(need_id) and pow(float(need_urgencies[need_id]), curves.get(need_id, {}).get("exponent", NeedDefinition.DEFAULT_EXPONENT)) >= Rules.OVERWHELMING - Rules.COMPARISON_EPSILON:
			result.append(need_id)
	return result


## True when nothing overwhelms him or one of these offers relieves what does.
static func serves(offers: Array, overwhelming: Array) -> bool:
	if overwhelming.is_empty():
		return true
	for offer in offers:
		for reason in offer.reasons:
			if reason.term == Rules.Term.BODILY_NEED and overwhelming.has(reason.key):
				return true
	return false


## True when one of these offers acts on an emotion.
static func answers_emotion(offers: Array) -> bool:
	return offers.any(func(offer): return offer.reasons.any(func(reason): return reason.term == Rules.Term.EMOTION))


## key -> the offers under it, in candidate order. One pass for a whole decision.
static func by_key(candidates: Array) -> Dictionary:
	var result := {}
	for candidate in candidates:
		result.get_or_add(candidate.stable_key(), []).append(candidate)
	return result


## The offers under `key`.
static func offers_of(offers_by_key: Dictionary, key: String) -> Array:
	return offers_by_key.get(key, [])


## A want proposes nothing by itself: where a source offers the same act, it adds
## its small bonus and makes it routine.
static func reminders(wants: Array, offers_by_key: Dictionary) -> Array:
	var result: Array = []
	for want in wants:
		if offers_of(offers_by_key, want.key()).is_empty():
			continue
		result.append(WorthCandidate.new(
			want.intention_id, want.bindings, Rules.Rung.ROUTINE,
			[WorthReason.new(Rules.Term.LIKING, Rules.WANT_BONUS, WANT_SOURCE, WANT_SOURCE)]
		))
	return result


## Want key -> seconds since he left it, for those whose situation is unchanged:
## no reason for them appeared or went away.
static func just_left(wants: Array, offers_by_key: Dictionary) -> Dictionary:
	var result := {}
	for want in wants:
		if want.reason == AgendaWant.JUMPED_FROM and want.age < Rules.JUST_LEFT_SECONDS \
				and facts_of(offers_of(offers_by_key, want.key())) == want.facts:
			result[want.key()] = want.age
	return result


static func facts_of(offers: Array) -> Array:
	var found := {}
	for offer in offers:
		for reason in offer.reasons:
			if reason.source != WANT_SOURCE:
				found["%s:%s" % [Rules.TERM_NAMES[reason.term], reason.key]] = true
	var result: Array = found.keys()
	result.sort()
	return result


## A want for the activity behind `candidate`, or null: idling and whims pass.
static func want_for(candidate, reason: StringName, strength: float, offers: Array):
	if candidate.is_idle() or candidate.rung == Rules.Rung.WHIM:
		return null
	return AgendaWant.new(candidate.intention_id, candidate.bindings, reason, strength, facts_of(offers))


## The options that took part in a draw, lost and are worth keeping, best first.
static func runners_up(record, candidates: Array) -> Array:
	var winner_key: String = "" if record.winner == null else record.winner.stable_key()
	var losers: Array = record.entries.filter(func(entry):
		return entry.exclusion == &"" and entry.key != winner_key \
			and entry.worth >= Rules.WANT_FLOOR - Rules.COMPARISON_EPSILON
	)
	var offers_by_key := by_key(candidates)
	losers.sort_custom(func(a, b):
		if a.worth != b.worth:
			return a.worth > b.worth
		return a.key < b.key
	)
	var result: Array = []
	for entry in losers:
		var offers := offers_of(offers_by_key, entry.key)
		# Its own rung, not the routine one a want gives it.
		var own: Array = offers.filter(func(offer): return offer.reasons.all(func(reason): return reason.source != WANT_SOURCE))
		var source = entry.candidate if own.is_empty() else own[0]
		var want = want_for(source, AgendaWant.RUNNER_UP, entry.worth, offers)
		if want != null:
			result.append(want)
	return result
