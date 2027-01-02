class_name DecisionCore
extends RefCounted

## The two questions (DOMAIN_OPERATIONS.md §13). "What now?" is a seeded draw
## among good options; "Is this worth stopping for?" is a deterministic
## comparison. Candidate sources supply WorthCandidates built from Wilson-relative
## state only; this core reads nothing else. Its single mutation is advancing the
## run's decision counter on "what now?".
##
## Immediate threat is a separate regime: route() reports it and no worth or draw
## applies. The running scene still uses DecisionRouter; see DISCOVERY_STATUS.md.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DecisionRecord = preload("res://src/domain/cognition/decision_record.gd")

enum Question { NONE, IMMEDIATE_THREAT, WHAT_NOW, WORTH_STOPPING }

const VERDICT_CHOSEN: StringName = &"chosen"
const VERDICT_KEEP: StringName = &"keep"
const VERDICT_SWITCH: StringName = &"switch"
const VERDICT_SWITCH_WHEN_SAFE: StringName = &"switch_when_safe"


static func route(threat_perceived: bool, has_trigger: bool, is_free: bool) -> int:
	if threat_perceived:
		return Question.IMMEDIATE_THREAT
	if not has_trigger:
		return Question.NONE
	return Question.WHAT_NOW if is_free else Question.WORTH_STOPPING


## `continuation_goal` restricts the competition to ways of continuing it, at most
## `most_continuations` times in a row (`continuation_count` so far). A way of going on
## with it needs no more than some worth: only something new must beat idling.
## `recently_left` maps candidate key to seconds since he left it; omit options
## whose situation changed.
func what_now(
	candidates: Array,
	mind,
	run_random,
	continuation_goal: StringName = &"",
	continuation_count: int = 0,
	recently_left: Dictionary = {},
	trigger: StringName = &"",
	most_continuations: int = Rules.MAX_CONTINUATIONS
):
	assert(run_random != null, "what_now requires RunRandomState")
	var record = _new_record(&"what_now", trigger, mind)
	record.decision_number = run_random.advance_decision()
	record.run_seed = run_random.run_seed

	var merged := _merge(candidates)
	var entries: Array = _evaluate(merged, mind, recently_left, _desperate(merged, mind))
	_exclude_closed_rungs(entries, mind)
	_apply_cap(entries)
	_ensure_idle(entries, mind)
	record.entries = entries
	for entry in entries:
		entry.draw = run_random.unit("candidate:" + entry.key)

	if continuation_goal != &"" and continuation_count < most_continuations:
		record.continued = entries.any(func(entry): return _continues(entry, continuation_goal))
	if record.continued:
		for entry in entries:
			if entry.exclusion == &"" and not entry.candidate.goals.has(continuation_goal):
				entry.exclusion = &"not_continuation"

	_apply_floors(entries, 0.0 if record.continued else Rules.IDLE_FLOOR)
	var best_by_rung := {}
	for entry in entries:
		if entry.exclusion == &"":
			best_by_rung[entry.rung] = maxf(entry.worth, best_by_rung.get(entry.rung, 0.0))

	# A weighted draw as a race of exponential clocks: each rung and candidate keeps
	# its own keyed number, so an unrelated option never moves another one's.
	var chosen_rung := -1
	var chosen_rung_time := INF
	for rung in range(Rules.Rung.size()):
		if not best_by_rung.has(rung):
			continue
		var weight: float = Rules.RUNG_WEIGHT[rung] * _rate(best_by_rung[rung])
		var draw: float = run_random.unit("rung:" + Rules.RUNG_NAMES[rung])
		record.rung_draws[rung] = {"weight": weight, "draw": draw}
		var time := _clock(draw, weight)
		if time < chosen_rung_time:
			chosen_rung_time = time
			chosen_rung = rung
	var chosen_time := INF
	for entry in entries:
		if entry.exclusion != &"" or entry.rung != chosen_rung:
			continue
		var time := _clock(entry.draw, _rate(entry.worth))
		if time < chosen_time:
			chosen_time = time
			record.winner = entry.candidate
	record.verdict = VERDICT_CHOSEN
	return record


## The exact chance each entry of a decision record had, by candidate key; a pure
## read. "What now?" is its rung's share of the rung weights times its share
## inside the rung; "worth stopping?" is certain.
static func probabilities(record) -> Dictionary:
	assert(record != null, "probabilities requires a DecisionRecord")
	var result := {}
	for entry in record.entries:
		result[entry.key] = 0.0
	if record.question != &"what_now":
		result[record.winner.stable_key()] = 1.0
		return result
	var rung_total := 0.0
	for rung in record.rung_draws:
		rung_total += record.rung_draws[rung]["weight"]
	var rate_by_rung := {}
	for entry in record.entries:
		if entry.exclusion == &"":
			rate_by_rung[entry.rung] = rate_by_rung.get(entry.rung, 0.0) + _rate(entry.worth)
	for entry in record.entries:
		if entry.exclusion == &"":
			result[entry.key] = record.rung_draws[entry.rung]["weight"] / rung_total \
					* _rate(entry.worth) / rate_by_rung[entry.rung]
	return result


## `current` is the running activity with its worth terms recomputed now;
## `progress` is that of its current step. Candidates with its identity add their
## reasons to it. No dice; whims do not take part.
func worth_stopping(
	candidates: Array,
	current,
	progress: float,
	mind,
	current_can_stop: bool,
	recently_left: Dictionary = {},
	trigger: StringName = &""
):
	assert(current != null, "worth_stopping requires the current activity")
	assert(is_finite(progress), "Progress must be finite")
	var record = _new_record(&"worth_stopping", trigger, mind)
	record.progress = clampf(progress, 0.0, 1.0)
	record.current_key = current.stable_key()

	var others: Array = []
	var current_parts: Array = [current]
	for candidate in candidates:
		if candidate == current:
			continue
		if candidate.stable_key() == record.current_key:
			current_parts.append(candidate)
		else:
			others.append(candidate)
	var current_merged := _merge(current_parts)
	var others_merged := _merge(others)
	var desperate := _desperate(current_merged + others_merged, mind)
	var current_entry = _evaluate(current_merged, mind, {}, desperate)[0]
	record.current_worth = current_entry.worth
	record.threshold = (
		current_entry.worth + Rules.SWITCH_MARGIN + Rules.SWITCH_PROGRESS_COST * record.progress
	)

	var entries: Array = _evaluate(others_merged, mind, recently_left, desperate)
	_exclude_closed_rungs(entries, mind)
	for entry in entries:
		if entry.exclusion != &"":
			continue
		if entry.rung == Rules.Rung.WHIM or entry.candidate.odd:
			entry.exclusion = &"whim_while_busy"
		elif entry.worth < Rules.IDLE_FLOOR - Rules.COMPARISON_EPSILON:
			entry.exclusion = &"below_idle_floor"
	_apply_cap(entries)

	var best = null
	for entry in entries:
		# Entries are in key order, so an exact tie keeps the first key.
		if entry.exclusion == &"" and (best == null or entry.worth > best.worth):
			best = entry
	entries.append(current_entry)
	entries.sort_custom(func(a, b): return a.key < b.key)
	record.entries = entries

	if best != null and best.worth > record.threshold + Rules.COMPARISON_EPSILON:
		record.winner = best.candidate
		record.verdict = VERDICT_SWITCH if current_can_stop else VERDICT_SWITCH_WHEN_SAFE
	else:
		record.winner = current_entry.candidate
		record.verdict = VERDICT_KEEP
	return record


func _new_record(question: StringName, trigger: StringName, mind):
	assert(mind != null, "A decision requires DecisionMind")
	var record = DecisionRecord.new()
	record.question = question
	record.trigger = trigger
	record.mind = mind
	return record


## The same act from several sources becomes one candidate with every reason and
## the most routine rung. Result is in stable key order.
func _merge(candidates: Array) -> Array:
	var groups := {}
	for candidate in candidates:
		assert(candidate is WorthCandidate, "DecisionCore accepts only WorthCandidate")
		var key: String = candidate.stable_key()
		if not groups.has(key):
			groups[key] = []
		groups[key].append(candidate)
	var keys: Array = groups.keys()
	keys.sort()
	var merged: Array = []
	for key in keys:
		var first = groups[key][0]
		var reasons: Array = []
		var goals: Array[StringName] = []
		var rung: int = first.rung
		for candidate in groups[key]:
			reasons.append_array(candidate.reasons)
			rung = mini(rung, candidate.rung)
			for goal in candidate.goals:
				if not goals.has(goal):
					goals.append(goal)
		reasons.sort_custom(WorthReason.less)
		goals.sort_custom(func(a, b): return String(a) < String(b))
		var result = WorthCandidate.new(first.intention_id, first.bindings, rung, reasons)
		result.goals = goals
		for candidate in groups[key]:
			# Sources of one act derive the same steps; the first offered wins.
			if result.steps.is_empty():
				result.steps = candidate.steps.duplicate()
			result.odd = result.odd or candidate.odd
		merged.append(result)
	return merged


## A pressing need he has no familiar solution for: never felt relieved, and no
## routine or familiar act on offer that he expects to relieve it.
func _desperate(merged: Array, mind) -> bool:
	return mind.pressing_unsolved.any(func(need_id):
		return not merged.any(func(candidate):
			return candidate.rung <= Rules.Rung.FAMILIAR and candidate.reasons.any(func(reason):
				return reason.term == Rules.Term.BODILY_NEED and reason.key == need_id and not _only_faintly_hoped(reason))))


## Relief he never felt from an act and no longer counts on: a case of it (a try in
## vain) does not make it a way to meet the need.
func _only_faintly_hoped(reason) -> bool:
	return reason.source in [&"knowledge", &"planner"] and reason.detail["chance"] < Rules.FAMILIAR_HUNCH


func _evaluate(merged: Array, mind, recently_left: Dictionary, desperate: bool = false) -> Array:
	var entries: Array = []
	for candidate in merged:
		var entry = DecisionRecord.Entry.new()
		entry.key = candidate.stable_key()
		entry.candidate = candidate
		entry.rung = candidate.rung
		entry.reasons = candidate.reasons
		var counted := _one_per_condition(candidate.reasons)
		entry.terms = _terms(counted, mind)
		entry.weights = _weights(counted, mind)
		entry.worth = Rules.worth(entry.terms, entry.weights, desperate)
		entry.curiosity_unshrunk = entry.worth > Rules.worth(entry.terms, entry.weights)
		if recently_left.has(entry.key):
			var age := maxf(0.0, float(recently_left[entry.key]))
			entry.just_left_penalty = Rules.JUST_LEFT_PENALTY * clampf(1.0 - age / Rules.JUST_LEFT_SECONDS, 0.0, 1.0)
			entry.worth -= entry.just_left_penalty
		entries.append(entry)
	return entries


## Of the reasons that declare the same condition, the strongest alone, whatever
## their terms; reasons that declare none all stay.
func _one_per_condition(reasons: Array) -> Array:
	var strongest := {}
	for reason in reasons:
		if reason.condition != &"" and (not strongest.has(reason.condition) or absf(reason.value) > absf(strongest[reason.condition].value)):
			strongest[reason.condition] = reason
	if strongest.is_empty():
		return reasons
	return reasons.filter(func(reason): return reason.condition == &"" or strongest[reason.condition] == reason)


## Per term: one value per fact (the strongest report of it), facts added, then
## bounded to the term's range. What presses below a need mutes it, and a pressing body mutes danger.
func _terms(reasons: Array, mind) -> Dictionary:
	var facts := {}
	var bands := {}
	for reason in reasons:
		if not facts.has(reason.term):
			facts[reason.term] = {}
		var held = facts[reason.term].get(reason.key)
		if held == null or absf(reason.value) > absf(held) or (absf(reason.value) == absf(held) and reason.value > held):
			facts[reason.term][reason.key] = reason.value
			if reason.term == Rules.Term.BODILY_NEED:
				bands[reason.key] = mind.band_of(reason)
	var terms := {}
	for term in facts:
		var total := 0.0
		# Reasons are sorted, so facts add in the same order every time.
		for fact in facts[term]:
			var weight := 1.0
			if term == Rules.Term.BODILY_NEED:
				weight = mind.band_weight(bands[fact])
			elif term == Rules.Term.DANGER:
				weight = mind.danger_factor(fact)
			elif term == Rules.Term.EFFORT:
				weight = mind.effort_factor
			total += facts[term][fact] * weight
		terms[term] = clampf(total, Rules.TERM_MIN[term], Rules.TERM_MAX[term])
	return terms


## Optional term -> what it weighs: each of its reasons by its band, the larger ones
## counting for more.
func _weights(reasons: Array, mind) -> Dictionary:
	var sums := {}
	for reason in reasons:
		if Rules.OPTIONAL_TERMS.has(reason.term) and reason.value != 0.0:
			var sum: Array = sums.get_or_add(reason.term, [0.0, 0.0])
			sum[0] += absf(reason.value) * mind.band_weight(mind.band_of(reason))
			sum[1] += absf(reason.value)
	var result := {}
	for term in sums:
		result[term] = sums[term][0] / sums[term][1]
	return result


func _exclude_closed_rungs(entries: Array, mind) -> void:
	for entry in entries:
		if Rules.rung_open(entry.rung, mind.reach):
			continue
		if _suggestion_opens(entry, mind):
			entry.opened_by_suggestion = true
		else:
			entry.exclusion = &"closed_rung"


## A player suggestion opens one rung beyond reach, for its own option alone, and
## only if he sees no danger in it.
func _suggestion_opens(entry, mind) -> bool:
	if entry.rung == 0 or not Rules.rung_open(entry.rung - 1, mind.reach):
		return false
	if float(entry.terms.get(Rules.Term.DANGER, 0.0)) > 0.0:
		return false
	for reason in entry.reasons:
		if reason.term == Rules.Term.SUGGESTION and reason.source == Rules.PLAYER_SUGGESTION_SOURCE and reason.value > 0.0:
			return true
	return false


func _apply_cap(entries: Array) -> void:
	var open: Array = entries.filter(func(entry): return entry.exclusion == &"")
	if open.size() <= Rules.MAX_CANDIDATES:
		return
	open.sort_custom(func(a, b):
		if a.worth != b.worth:
			return a.worth > b.worth
		return a.key < b.key
	)
	for entry in open.slice(Rules.MAX_CANDIDATES):
		entry.exclusion = &"candidate_cap"


## Idling is always an option, worth the idle floor.
func _ensure_idle(entries: Array, mind) -> void:
	var idle = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, WorthCandidate.IDLE), RoleBinding.new(), Rules.Rung.ROUTINE
	)
	var key: String = idle.stable_key()
	for entry in entries:
		if entry.key == key:
			entry.worth = maxf(entry.worth, Rules.IDLE_FLOOR)
			return
	var added = _evaluate([idle], mind, {})[0]
	added.worth = Rules.IDLE_FLOOR
	entries.append(added)
	entries.sort_custom(func(a, b): return a.key < b.key)


func _continues(entry, goal: StringName) -> bool:
	return (
		entry.exclusion == &""
		and entry.candidate.goals.has(goal)
		and entry.worth > Rules.COMPARISON_EPSILON
	)


func _apply_floors(entries: Array, idle_floor: float) -> void:
	for entry in entries:
		if entry.exclusion == &"" and entry.worth < maxf(idle_floor - Rules.COMPARISON_EPSILON, Rules.COMPARISON_EPSILON):
			entry.exclusion = &"below_idle_floor"
	var best := 0.0
	for entry in entries:
		if entry.exclusion == &"":
			best = maxf(best, entry.worth)
	for entry in entries:
		if entry.exclusion == &"" and entry.worth < Rules.RELATIVE_FLOOR * best - Rules.COMPARISON_EPSILON:
			entry.exclusion = &"below_relative_floor"


## Weight of a worth in the draw.
static func _rate(worth: float) -> float:
	return pow(worth, Rules.WEIGHT_EXPONENT)


## Time of an exponential clock with the given rate; the earliest wins, with
## probability proportional to its rate.
static func _clock(draw: float, rate: float) -> float:
	return -log(1.0 - draw) / rate
