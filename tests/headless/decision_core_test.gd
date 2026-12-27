extends SceneTree

## Rule tests for the decision core: merging, two questions, floors, continuation,
## determinism, the urgent-need ranking invariant and the trace.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionCore = preload("res://src/domain/cognition/decision_core.gd")

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run_test()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS decision_core_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL decision_core_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_test() -> void:
	_check_mind()
	_check_formula_bounds()
	_check_merging()
	_check_routing()
	_check_worth_stopping()
	_check_what_now_floors_and_idle()
	_check_continuation()
	_check_just_left()
	_check_candidate_cap()
	_check_determinism_under_reordering()
	_check_unrelated_candidate_changes_no_other_draw()
	_check_urgent_need_ranking_invariant()
	_check_trace()
	_completed = true


func _check_mind() -> void:
	var calm = DecisionMind.derive({}, 0.8, 0.0, [])
	_expect_near(calm.reach, 0.24, "curiosity alone reaches 0.3 of itself")
	var monotonous = DecisionMind.derive({}, 0.8, 1.0, [])
	_expect_near(monotonous.reach, 0.8, "full monotony reaches curiosity")
	var joyful = DecisionMind.derive({}, 0.8, 0.0, [], 0.15)
	_expect_near(joyful.reach, 0.39, "joy shifts reach")
	var clamped = DecisionMind.derive({}, 1.0, 1.0, [], 0.15)
	_expect_near(clamped.reach, 1.0, "reach is clamped")
	var focused = DecisionMind.derive({&"hunger": 0.25, &"energy": 0.64, &"stimulation": 1.0}, 0.0, 0.0, [])
	_expect_near(focused.focus, 0.512, "focus is the highest bodily pressure, stimulation excluded")


func _check_formula_bounds() -> void:
	_expect_near(Rules.deficit_share(0.9, 0.9), 1.0, "share is capped at one")
	_expect_near(Rules.deficit_share(0.95, 0.25), 0.5, "a small drop removes a share of the deficit")
	_expect_near(Rules.deficit_share(0.3, 0.2), 0.0, "no deficit, no share")
	_expect_near(Rules.curiosity_value(1.0, 1.0), 0.35, "curiosity maximum")
	_expect_near(Rules.emotion_value(1.0, 1.0), 0.75, "emotion maximum")
	_expect_near(Rules.suggestion_value(0.0, 1.0), 0.25, "suggestion maximum")
	_expect_near(Rules.suggestion_value(1.0, 0.5), 0.05, "independence and trust shrink a suggestion")
	_expect_near(Rules.danger_value(1.0, 0.0, 1.0), 0.75, "danger is capped")
	_expect_near(Rules.liking_value(1.0, 1.0, 1.0), 0.35, "liking is capped")
	_expect_near(Rules.liking_value(0.0, -1.0, 0.0), -0.15, "dislike is bounded")

	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var rich = _candidate(&"rich", [
		_reason(Rules.Term.CURIOSITY, 0.35), _reason(Rules.Term.LIKING, 0.35), _reason(Rules.Term.EMOTION, 0.75),
		_reason(Rules.Term.SUGGESTION, 0.25), _reason(Rules.Term.WINDOW, 0.20),
		_reason(Rules.Term.BOREDOM_RELIEF, 1.0, &"stimulation"),
	])
	var record = DecisionCore.new().what_now([rich], mind, RunRandomState.new(1, 0))
	_expect_near(record.entry(rich.stable_key()).worth, 0.75, "optional reasons are capped together")


func _check_merging() -> void:
	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var own = _candidate(&"eat", [_reason(Rules.Term.BODILY_NEED, 0.3, &"hunger", &"ledger")], Rules.Rung.FAMILIAR)
	var again = _candidate(&"eat", [_reason(Rules.Term.BODILY_NEED, 0.25, &"hunger", &"habit")], Rules.Rung.ROUTINE)
	var other_need = _candidate(&"eat", [_reason(Rules.Term.BODILY_NEED, 0.1, &"thirst", &"ledger")], Rules.Rung.SIMILAR)
	var suggestion = _candidate(&"eat", [_reason(Rules.Term.SUGGESTION, 0.2, &"player", &"suggestion")], Rules.Rung.NEW)
	var director = _candidate(&"eat", [_reason(Rules.Term.SUGGESTION, 0.2, &"director", &"director")], Rules.Rung.NEW)
	var record = DecisionCore.new().what_now([own, again, other_need, suggestion, director], mind, RunRandomState.new(1, 0))
	_expect_equal(_keys(record).size(), 2, "the same act from five sources is one candidate, plus idle")
	var entry = record.entry(own.stable_key())
	_expect_equal(entry.reasons.size(), 5, "every reason is kept")
	_expect_near(entry.terms[Rules.Term.BODILY_NEED], 0.4, "the same need counts once, different needs add")
	_expect_near(entry.terms[Rules.Term.SUGGESTION], 0.25, "suggestion and director share one budget")
	_expect_equal(entry.rung, Rules.Rung.ROUTINE, "the most routine rung wins")

	var bound := RoleBinding.new()
	bound.bind(&"target", DomainId.entity(&"other"))
	var elsewhere = WorthCandidate.new(_intention(&"eat"), bound, Rules.Rung.ROUTINE, [_reason(Rules.Term.BODILY_NEED, 0.3, &"hunger")])
	record = DecisionCore.new().what_now([own, elsewhere], mind, RunRandomState.new(1, 0))
	_expect_equal(_keys(record).size(), 3, "different bindings stay different candidates")


func _check_routing() -> void:
	_expect_equal(DecisionCore.route(true, true, false), DecisionCore.Question.IMMEDIATE_THREAT, "threat while busy")
	_expect_equal(DecisionCore.route(true, false, true), DecisionCore.Question.IMMEDIATE_THREAT, "threat while free")
	_expect_equal(DecisionCore.route(false, true, true), DecisionCore.Question.WHAT_NOW, "free and triggered asks what now")
	_expect_equal(DecisionCore.route(false, true, false), DecisionCore.Question.WORTH_STOPPING, "busy and changed asks whether to stop")
	_expect_equal(DecisionCore.route(false, false, false), DecisionCore.Question.NONE, "busy with nothing new asks nothing")
	_expect_equal(DecisionCore.route(false, false, true), DecisionCore.Question.NONE, "free with no trigger asks nothing")


func _check_worth_stopping() -> void:
	var mind = DecisionMind.derive({}, 1.0, 1.0, [])
	var core = DecisionCore.new()
	var current = _candidate(&"current", [_reason(Rules.Term.LIKING, 0.2, &"project")])
	var equal_to_margin = _candidate(&"near", [_reason(Rules.Term.EMOTION, 0.3)])
	var record = core.worth_stopping([equal_to_margin], current, 0.0, mind, true)
	_expect_equal(record.verdict, DecisionCore.VERDICT_KEEP, "matching the margin is not clearly better")
	_expect_equal(record.winner.stable_key(), current.stable_key(), "keeping reports the current activity")

	var better = _candidate(&"better", [_reason(Rules.Term.EMOTION, 0.5)])
	var whim = _candidate(&"whim", [_reason(Rules.Term.EMOTION, 0.75)], Rules.Rung.WHIM)
	record = core.worth_stopping([better, whim], current, 0.0, mind, true)
	_expect_equal(record.verdict, DecisionCore.VERDICT_SWITCH, "a clearly better option switches")
	_expect_equal(record.winner.stable_key(), better.stable_key(), "whims take no part while busy")
	_expect_equal(record.entry(whim.stable_key()).exclusion, &"whim_while_busy", "the whim says why")
	_expect_equal(record.run_random_draws(), 0, "no dice while busy")

	record = core.worth_stopping([better], current, 0.0, mind, false)
	_expect_equal(record.verdict, DecisionCore.VERDICT_SWITCH_WHEN_SAFE, "a step that may not stop defers the switch")

	record = core.worth_stopping([better], current, 1.0, mind, true)
	_expect_near(record.threshold, 0.45, "progress raises the cost of switching")

	var dull_mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var new_thing = _candidate(&"new_thing", [_reason(Rules.Term.EMOTION, 0.75)], Rules.Rung.NEW)
	record = core.worth_stopping([new_thing], current, 0.0, dull_mind, true)
	_expect_equal(record.entry(new_thing.stable_key()).exclusion, &"closed_rung", "closed rungs stay closed while busy")

	var disliked = _candidate(&"disliked", [_reason(Rules.Term.DANGER, 0.6)])
	var meaningless = _candidate(&"meaningless", [_reason(Rules.Term.WINDOW, 0.05)])
	record = core.worth_stopping([meaningless], disliked, 0.0, mind, true)
	_expect_equal(record.verdict, DecisionCore.VERDICT_KEEP, "an option below the idle floor never interrupts")

	var support = _candidate(&"current", [_reason(Rules.Term.SUGGESTION, 0.2, &"player")])
	record = core.worth_stopping([better, support], current, 0.0, mind, true)
	_expect_near(record.current_worth, 0.4, "a suggestion about the current activity supports it")
	_expect_equal(record.verdict, DecisionCore.VERDICT_KEEP, "supported work is kept")


func _check_what_now_floors_and_idle() -> void:
	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var core = DecisionCore.new()
	var run_random = RunRandomState.new(5, 0)
	var record = core.what_now([], mind, run_random)
	_expect_true(record.winner.is_idle(), "with nothing to do he idles")
	_expect_equal(run_random.decision_number, 1, "what now advances the persisted decision counter once")
	_expect_equal(record.decision_number, 1, "the trace names the decision")

	var weak = _candidate(&"weak", [_reason(Rules.Term.LIKING, 0.1, &"habit")])
	record = core.what_now([weak], mind, run_random)
	_expect_equal(record.entry(weak.stable_key()).exclusion, &"below_idle_floor", "meaningless options stay outside the draw")

	var strong = _candidate(&"strong", [_reason(Rules.Term.BODILY_NEED, 0.6, &"hunger")])
	var half = _candidate(&"half", [_reason(Rules.Term.LIKING, 0.29, &"project")])
	record = core.what_now([strong, half], mind, run_random)
	_expect_equal(record.entry(half.stable_key()).exclusion, &"below_relative_floor", "below half of the best is dropped")
	_expect_equal(record.winner.stable_key(), strong.stable_key(), "the only survivor wins")

	var idled := 0
	var mild = _candidate(&"mild", [_reason(Rules.Term.LIKING, 0.15, &"habit")])
	for _index in range(200):
		if core.what_now([mild], mind, run_random).winner.is_idle():
			idled += 1
	_expect_true(idled > 0 and idled < 200, "doing nothing for a while is a real choice")


func _check_continuation() -> void:
	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var core = DecisionCore.new()
	var follow = _candidate(&"follow_up", [_reason(Rules.Term.LIKING, 0.2, &"project")], Rules.Rung.ROUTINE, &"open_it")
	var other = _candidate(&"other", [_reason(Rules.Term.BODILY_NEED, 0.9, &"hunger")])
	var run_random = RunRandomState.new(3, 0)
	for count in range(Rules.MAX_CONTINUATIONS):
		var record = core.what_now([follow, other], mind, run_random, &"open_it", count)
		_expect_true(record.continued, "continuation %d restricts the competition" % count)
		_expect_equal(record.winner.stable_key(), follow.stable_key(), "only ways to continue compete")
		_expect_equal(record.entry(other.stable_key()).exclusion, &"not_continuation", "the rest says why")
	var released = core.what_now([follow, other], mind, run_random, &"open_it", Rules.MAX_CONTINUATIONS)
	_expect_true(not released.continued, "after three in a row everything competes")
	var nothing = core.what_now([other], mind, run_random, &"open_it", 0)
	_expect_true(not nothing.continued, "with no way to continue everything competes")
	_expect_equal(nothing.winner.stable_key(), other.stable_key(), "the ordinary competition runs")


func _check_just_left() -> void:
	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	var core = DecisionCore.new()
	var left = _candidate(&"left", [_reason(Rules.Term.LIKING, 0.35, &"project")])
	var key: String = left.stable_key()
	var record = core.what_now([left], mind, RunRandomState.new(1, 0), &"", 0, {key: 0.0})
	_expect_near(record.entry(key).worth, 0.2, "an option just left loses 0.15")
	record = core.what_now([left], mind, RunRandomState.new(1, 0), &"", 0, {key: 15.0})
	_expect_near(record.entry(key).worth, 0.275, "the loss fades")
	record = core.what_now([left], mind, RunRandomState.new(1, 0), &"", 0, {key: 30.0})
	_expect_near(record.entry(key).worth, 0.35, "the loss is gone after 30 s")


func _check_candidate_cap() -> void:
	var candidates: Array = []
	for index in range(Rules.MAX_CANDIDATES + 6):
		candidates.append(_candidate(StringName("option_%03d" % index), [_reason(Rules.Term.LIKING, 0.2 + 0.001 * index, &"habit")]))
	var record = DecisionCore.new().what_now(candidates, DecisionMind.derive({}, 0.0, 0.0, []), RunRandomState.new(1, 0))
	var capped := 0
	for entry in record.entries:
		if entry.exclusion == &"candidate_cap":
			capped += 1
	_expect_equal(capped, 6, "merged candidates are bounded")
	_expect_equal(record.entry(candidates[0].stable_key()).exclusion, &"candidate_cap", "the weakest are cut first")


func _check_determinism_under_reordering() -> void:
	var mind = DecisionMind.derive({}, 1.0, 1.0, [])
	var candidates := _varied_candidates()
	var reversed := candidates.duplicate()
	reversed.reverse()
	var rotated: Array = candidates.slice(2) + candidates.slice(0, 2)
	var first = RunRandomState.new(99, 0)
	var second = RunRandomState.new(99, 0)
	var third = RunRandomState.new(99, 0)
	var winners := {}
	for _index in range(100):
		var a: Dictionary = DecisionCore.new().what_now(candidates, mind, first).to_dictionary()
		var b: Dictionary = DecisionCore.new().what_now(reversed, mind, second).to_dictionary()
		var c: Dictionary = DecisionCore.new().what_now(rotated, mind, third).to_dictionary()
		_expect_true(a == b and a == c, "input order changes nothing")
		winners[a["winner"]] = true
	_expect_true(winners.size() >= 3, "the draw varies between decisions")


func _check_unrelated_candidate_changes_no_other_draw() -> void:
	var mind = DecisionMind.derive({}, 1.0, 1.0, [])
	var candidates := _varied_candidates()
	var newcomers := [
		_candidate(&"unrelated_weak", [_reason(Rules.Term.LIKING, 0.05, &"habit")], Rules.Rung.FAMILIAR),
		_candidate(&"unrelated_competing", [_reason(Rules.Term.LIKING, 0.3, &"project")], Rules.Rung.ROUTINE),
		_candidate(&"unrelated_new_rung", [_reason(Rules.Term.EMOTION, 0.35)], Rules.Rung.SIMILAR),
	]
	for newcomer in newcomers:
		var plain = RunRandomState.new(123, 0)
		var extended = RunRandomState.new(123, 0)
		for _index in range(100):
			var before = DecisionCore.new().what_now(candidates, mind, plain)
			var after = DecisionCore.new().what_now(candidates + [newcomer], mind, extended)
			for entry in before.entries:
				_expect_equal(after.entry(entry.key).draw, entry.draw, "draw of %s is unchanged" % entry.key)
			for rung in before.rung_draws:
				_expect_equal(after.rung_draws[rung].draw, before.rung_draws[rung].draw, "rung %d draw is unchanged" % rung)
			var same: bool = after.winner.stable_key() == before.winner.stable_key()
			var taken: bool = after.winner.stable_key() == newcomer.stable_key()
			# None raises an existing rung's best, so the newcomer can only take the draw.
			_expect_true(same or taken, "an unrelated candidate moves no other choice")


func _check_urgent_need_ranking_invariant() -> void:
	var core = DecisionCore.new()
	var stimulating := [
		_reason(Rules.Term.BOREDOM_RELIEF, 1.0, &"stimulation"), _reason(Rules.Term.CURIOSITY, 0.35),
		_reason(Rules.Term.LIKING, 0.35, &"project"), _reason(Rules.Term.EMOTION, 0.75),
		_reason(Rules.Term.SUGGESTION, 0.25), _reason(Rules.Term.WINDOW, 0.20),
	]
	var everything = _candidate(&"every_optional_reason", stimulating)
	# Only the needs of the body: comfort is of the same band as these reasons.
	for drive_id in [DriveState.HUNGER, DriveState.ENERGY]:
		var value := 0.82
		while value <= 1.0001:
			var drives = DriveState.new({drive_id: minf(value, 1.0)})
			var mind = DecisionMind.derive({drive_id: drives.urgency(drive_id)}, 1.0, 1.0, [])
			var relief := Rules.need_relief(Rules.pressure(drives.urgency(drive_id)), 1.0, 0.95)
			var solution = _candidate(&"solution", [
				_reason(Rules.Term.BODILY_NEED, relief, drive_id), _reason(Rules.Term.EFFORT, 0.05),
			])
			var record = core.what_now([everything, solution], mind, RunRandomState.new(1, 0))
			var urgent: float = record.entry(solution.stable_key()).worth
			var optional: float = record.entry(everything.stable_key()).worth
			_expect_true(urgent > optional, "%s %.2f: solution %.3f beats every optional reason %.3f" % [drive_id, value, urgent, optional])
			value += 0.01


func _check_trace() -> void:
	var mind = DecisionMind.derive({&"hunger": 0.5}, 0.8, 0.0, [])
	var candidate = _candidate(&"eat", [
		_reason(Rules.Term.BODILY_NEED, 0.3, &"hunger", &"ledger"),
		_reason(Rules.Term.CURIOSITY, 0.2, &"", &"novelty"),
		_reason(Rules.Term.EFFORT, 0.05, &"", &"distance"),
	])
	var hidden = _candidate(&"prank", [_reason(Rules.Term.CURIOSITY, 0.3)], Rules.Rung.WHIM)
	var run_random = RunRandomState.new(77, 4)
	var record = DecisionCore.new().what_now([candidate, hidden], mind, run_random, &"", 0, {}, &"completion")
	var data: Dictionary = record.to_dictionary()
	_expect_equal(data["question"], "what_now", "the trace names the question")
	_expect_equal(data["trigger"], "completion", "and the trigger")
	_expect_equal([data["run_seed"], data["decision_number"]], [77, 5], "and the replay key")
	_expect_near(data["mind"]["focus"], mind.focus, "focus is recorded")
	_expect_near(data["mind"]["inputs"]["curiosity"], 0.8, "with its inputs")
	_expect_equal(data["winner"], record.winner.stable_key(), "the winner is recorded")
	var traced: Dictionary = data["candidates"][candidate.stable_key()]
	_expect_equal(traced["reasons"].size(), 3, "every reason is recorded")
	_expect_equal(traced["reasons"][0]["source"], "ledger", "with its source")
	_expect_equal(traced["terms"].keys(), ["bodily_need", "curiosity", "effort"], "terms are named")
	_expect_equal(data["candidates"][hidden.stable_key()]["exclusion"], "closed_rung", "why not is answerable")
	_expect_equal(record.leading_terms(candidate.stable_key(), 2), ["bodily_need", "curiosity"], "the two largest reasons")
	var replay = DecisionCore.new().what_now([candidate, hidden], mind, RunRandomState.new(77, 4), &"", 0, {}, &"completion")
	_expect_equal(replay.to_dictionary(), data, "one decision replays from seed and counter")


func _varied_candidates() -> Array:
	return [
		_candidate(&"a", [_reason(Rules.Term.LIKING, 0.35, &"project")], Rules.Rung.ROUTINE),
		_candidate(&"b", [_reason(Rules.Term.LIKING, 0.3, &"habit")], Rules.Rung.ROUTINE),
		_candidate(&"c", [_reason(Rules.Term.EMOTION, 0.4)], Rules.Rung.FAMILIAR),
		_candidate(&"d", [_reason(Rules.Term.EMOTION, 0.45)], Rules.Rung.NEW),
		_candidate(&"e", [_reason(Rules.Term.EMOTION, 0.4)], Rules.Rung.NEW),
		_candidate(&"f", [_reason(Rules.Term.EMOTION, 0.5)], Rules.Rung.WHIM),
	]


func _intention(intention: StringName):
	return DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, intention)


func _candidate(intention: StringName, reasons: Array, rung: int = Rules.Rung.ROUTINE, goal: StringName = &""):
	return WorthCandidate.new(_intention(intention), RoleBinding.new(), rung, reasons, goal)


func _reason(term: int, value: float, key: StringName = &"", source: StringName = &"test"):
	return WorthReason.new(term, value, source, key)


func _keys(record) -> Array:
	return record.entries.map(func(entry): return entry.key)


func _expect_near(actual: float, expected: float, label: String) -> void:
	if absf(actual - expected) > 0.0005:
		_failures.append("%s | expected=%.4f actual=%.4f" % [label, expected, actual])


func _expect_true(actual: bool, label: String) -> void:
	if not actual:
		_failures.append("Expected true: %s" % label)


func _expect_equal(actual, expected, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, str(expected), str(actual)])
