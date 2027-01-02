extends "res://tests/headless/support/emotion_case.gd"

## Motives: what he wants and how hard, read from needs and emotions in one shape;
## and the reasons of an act, where one condition counts once across terms.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DecisionCore = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")


func _run() -> void:
	_needs_press_as_today()
	_only_an_anger_that_calls_for_it_confronts()
	_quotas_leave_room_for_every_source()
	_one_condition_counts_once_across_terms()
	_a_reason_keeps_its_condition_when_weighed()
	_completed = true


func _needs_press_as_today() -> void:
	var rig = _rig()
	if rig == null:
		return
	var drives = DriveState.new({&"hunger": 0.6, &"thirst": 0.3, &"stimulation": 0.9}, rig.content.need_set())
	var motives: Array = MotiveProjection.project(drives, rig.emotions, rig.content)
	var hunger = _about(motives, "relieved:hunger")
	_expect(hunger != null and is_equal_approx(hunger.pressure, drives.pressure(&"hunger")), "hunger presses by today's curve")
	_expect(hunger != null and hunger.band == 1 and hunger.insistence == 0.0 and hunger.source == Motive.NEED, "a need speaks from its own band and does not insist")
	_expect(_about(motives, "relieved:stimulation") == null, "boredom stays with its own source")
	_expect(motives.all(func(motive): return motive.pressure > 0.0), "what does not press is no motive")
	_expect_equal(MotiveProjection.project(DriveState.new({}, rig.content.need_set()), rig.emotions, rig.content).size(), 0, "calm: no motive")
	var bent = DriveState.new({&"hunger": 0.6}, rig.content.need_set())
	bent.set_curves({&"hunger": 1.0})
	_expect(is_equal_approx(_about(MotiveProjection.project(bent, rig.emotions, rig.content), "relieved:hunger").pressure, bent.pressure(&"hunger")), "a trait bends the motive too")


func _only_an_anger_that_calls_for_it_confronts() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var calm = DriveState.new({}, rig.content.need_set())
	var coconut = _ref(rig, "coconut_1")
	var condition := "confronted:%s" % coconut.sort_key()
	rig.emotions.raise(&"fear", &"harm_expected", 0.9, 180.0, null, &"red_mushroom", &"eat", 0.35)
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 0.2, 90.0, coconut, &"coconut")
	_expect_equal(MotiveProjection.project(calm, rig.emotions, rig.content).size(), 0, "fear and a slight anger confront nothing")
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 0.6, 90.0, coconut, &"coconut")
	var angry = _about(MotiveProjection.project(calm, rig.emotions, rig.content), condition)
	_expect(angry != null and is_equal_approx(angry.pressure, Rules.emotion_value(0.6, 1.0)), "anger presses by its strength, about that individual")
	_expect(angry != null and angry.band == 2 and angry.source == Motive.EMOTION, "an emotion speaks from its term's band")
	for state in rig.emotions.active():
		rig.emotions.mark_answered(state)
	_expect_equal(MotiveProjection.project(calm, rig.emotions, rig.content).size(), 0, "an answered anger asks no more")
	rig.emotions.clear()
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 0.8, 90.0, null, &"nature")
	_expect(_about(MotiveProjection.project(calm, rig.emotions, rig.content), "confronted:kind/nature") != null, "without a body it is about the kind")


func _quotas_leave_room_for_every_source() -> void:
	var many: Array = []
	for source in Motive.SOURCES:
		for index in range(20):
			many.append(Motive.new(StringName("%s:%02d" % [source, index]), 0.9 - 0.01 * index if source == Motive.NEED else 0.3 - 0.01 * index, 1, source))
	var chosen: Array = MotiveProjection.choose(many)
	_expect_equal(_counts(chosen), [4, 4, 2, 2], "needs 4, goals 4, curiosity 2, emotion and suggestion 2")
	_expect(_about(chosen, "need:00") != null and _about(chosen, "need:04") == null, "the strongest of each")
	many.reverse()
	_expect_equal(_described(MotiveProjection.choose(many)), _described(chosen), "the order they come in does not matter")
	var no_goals: Array = many.filter(func(motive): return motive.source != Motive.GOAL)
	_expect_equal(_counts(MotiveProjection.choose(no_goals)), [8, 0, 2, 2], "places nobody uses go to the needs first")
	var few_needs: Array = many.filter(func(motive): return motive.source != Motive.NEED)
	_expect_equal(_counts(MotiveProjection.choose(few_needs)), [0, 8, 2, 2], "then to the goals")
	_expect_equal(MotiveProjection.choose([]), [], "nothing wanted")
	var twice: Array = MotiveProjection.choose([Motive.new(&"relieved:x", 0.2, 1, Motive.NEED), Motive.new(&"relieved:x", 0.5, 2, Motive.GOAL, 0.5)])
	_expect(twice.size() == 1 and twice[0].pressure == 0.5, "one condition is one motive, the strongest")


func _one_condition_counts_once_across_terms() -> void:
	var need := Rules.Term.BODILY_NEED
	var goal := Rules.Term.GOAL
	var apart = _entry([_reason(need, 0.3, &"a"), _reason(goal, 0.2, &"a")])
	_expect(is_equal_approx(_total(apart), 0.5), "without a condition each term counts, as today")
	var shared = _entry([_reason(need, 0.3, &"a", &"relieved:a"), _reason(goal, 0.2, &"b", &"relieved:a")])
	_expect(is_equal_approx(_total(shared), 0.3), "one condition counts once, the strongest: %s" % _total(shared))
	_expect_equal(shared.reasons.size(), 2, "both reasons stay in the explanation")
	var within = _entry([_reason(goal, 0.2, &"a", &"relieved:a"), _reason(goal, 0.25, &"b", &"relieved:a")])
	_expect(is_equal_approx(_total(within), 0.25), "also inside one term")
	var two = _entry([_reason(need, 0.3, &"a", &"relieved:a"), _reason(Rules.Term.EMOTION, 0.2, &"b", &"confronted:b")])
	_expect(is_equal_approx(_total(two), 0.5), "different conditions add up")
	_expect(not _reason(need, 0.3, &"a").to_dictionary().has("condition"), "an undeclared condition leaves the record as it was")
	_expect_equal(_reason(need, 0.3, &"a", &"relieved:a").to_dictionary().get("condition"), "relieved:a", "a declared one is shown")


func _a_reason_keeps_its_condition_when_weighed() -> void:
	var reason = _reason(Rules.Term.GOAL, 0.4, &"a", &"relieved:a")
	reason.band = 3
	var weighed = reason.with_value(0.1, {"firmness": 0.25})
	_expect_equal([weighed.term, weighed.value, weighed.key, weighed.condition, weighed.band, weighed.detail], [Rules.Term.GOAL, 0.1, &"a", &"relieved:a", 3, {"firmness": 0.25}], "only the value and detail change")
	_expect_equal(reason.value, 0.4, "the first is untouched")


func _reason(term: int, value: float, key: StringName, condition: StringName = &""):
	return WorthReason.new(term, value, &"test", key, {}, condition)


func _entry(reasons: Array):
	var candidate = WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"act"), RoleBinding.new(), Rules.Rung.ROUTINE, reasons)
	var mind = DecisionMind.derive({}, 0.0, 0.0, [])
	return DecisionCore.new().what_now([candidate], mind, RunRandomState.new(1, 0)).entry(candidate.stable_key())


func _total(entry) -> float:
	var sum := 0.0
	for term in entry.terms:
		sum += entry.terms[term]
	return sum


func _about(motives: Array, condition: String):
	for motive in motives:
		if String(motive.condition) == condition:
			return motive
	return null


func _counts(motives: Array) -> Array:
	var counts := [0, 0, 0, 0]
	for motive in motives:
		counts[mini(Motive.SOURCES.find(motive.source), 3)] += 1
	return counts


func _described(motives: Array) -> Array:
	return motives.map(func(motive): return motive.to_dictionary())
