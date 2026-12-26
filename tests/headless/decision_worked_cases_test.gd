extends SceneTree

## Worked cases of the consumed decision-system proposal, section 2.13, computed
## through the canonical formulae (DOMAIN_OPERATIONS.md §13). The proposal states
## worth totals only; chances of success, effort and harm here are inputs chosen
## to reach those totals. Curiosity 0.8, risk tolerance 0.5 and independence 0.5
## unless stated.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionCore = preload("res://src/domain/cognition/decision_core.gd")

const CURIOSITY := 0.8
const DRAWS := 3000
const FREQUENCY_TOLERANCE := 0.025

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run_test()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS decision_worked_cases_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL decision_worked_cases_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_test() -> void:
	_check_bored_nothing_pressing()
	_check_hunger_interrupts_long_work()
	# Starving, the harm the act itself may do weighs about 0.7 of it (need
	# levels): the risky taste and the safe search both stay at a cautious risk
	# tolerance; a bold one no longer searches safely (operator, 2026-12-25).
	_check_starving_without_known_food(0.5, [0.29, 0.16, 0.29], [0.51, 0.11, 0.38])
	_check_starving_without_known_food(0.8, [0.30, 0.16, 0.38], [0.40, 0.00, 0.60])
	_check_actor_takes_tool_during_work()
	_completed = true


func _check_bored_nothing_pressing() -> void:
	var drives = DriveState.new({DriveState.STIMULATION: 0.85})
	var mind = _mind(drives, [])
	_expect_near(mind.reach, 0.65, 0.01, "bored and curious reaches 0.65")
	_expect_near(mind.focus, 0.0, 0.0001, "boredom does not count as focus")

	var boredom := Rules.pressure(drives.urgency(DriveState.STIMULATION))
	var strike = _candidate(&"strike", Rules.Rung.NEW, [
		_reason(Rules.Term.CURIOSITY, Rules.curiosity_value(CURIOSITY, 1.0)),
		_reason(Rules.Term.BOREDOM_RELIEF, Rules.need_relief(boredom, 1.0, 0.468), &"stimulation"),
	])
	var skip = _candidate(&"skip", Rules.Rung.FAMILIAR, [
		_reason(Rules.Term.BOREDOM_RELIEF, Rules.need_relief(boredom, 1.0, 0.5), &"stimulation"),
		_reason(Rules.Term.LIKING, 0.09, &"habit"),
	])
	var talk = _candidate(&"talk", Rules.Rung.WHIM, [
		_reason(Rules.Term.CURIOSITY, Rules.curiosity_value(CURIOSITY, 1.0)),
		_reason(Rules.Term.BOREDOM_RELIEF, Rules.need_relief(boredom, 1.0, 0.29), &"stimulation"),
	])
	var work = _candidate(&"work", Rules.Rung.ROUTINE, [_reason(Rules.Term.LIKING, 0.24, &"project")])
	var candidates := [strike, skip, talk, work]

	var record = DecisionCore.new().what_now(candidates, mind, RunRandomState.new(1, 0))
	_expect_near(record.entry(strike.stable_key()).worth, 0.57, 0.01, "new strike is worth 0.57")
	_expect_near(record.entry(skip.stable_key()).worth, 0.40, 0.01, "stale familiar game is worth 0.40")
	_expect_near(record.entry(talk.stable_key()).worth, 0.46, 0.01, "whim is worth 0.46")
	_expect_near(record.entry(work.stable_key()).worth, 0.24, 0.01, "routine work is worth 0.24")
	_expect_equal(record.entry(work.stable_key()).exclusion, &"below_relative_floor", "routine work is below half of the best")
	_expect_frequencies(candidates, mind, [strike, skip, talk], [0.63, 0.35, 0.03], "bored")

	var suggestion := Rules.suggestion_value(0.5, 0.571)
	var suggested = _candidate(&"strike", Rules.Rung.NEW, [_reason(Rules.Term.SUGGESTION, suggestion, &"player")])
	var with_suggestion := candidates + [suggested]
	var boosted = DecisionCore.new().what_now(with_suggestion, mind, RunRandomState.new(1, 0))
	_expect_near(boosted.entry(strike.stable_key()).worth, 0.67, 0.01, "a suggestion merges into the same act and raises it to 0.67")
	_expect_frequencies(with_suggestion, mind, [strike, skip, talk], [0.73, 0.25, 0.02], "bored with suggestion")


func _check_hunger_interrupts_long_work() -> void:
	# hunger, worth of food, worth of current work, needed to interrupt, switches
	var rows := [[0.70, 0.24, 0.28, 0.47, false], [0.80, 0.43, 0.23, 0.42, true], [0.90, 0.65, 0.17, 0.36, true]]
	for row in rows:
		var drives = DriveState.new({DriveState.HUNGER: row[0]})
		var mind = _mind(drives, [])
		var hunger := Rules.pressure(drives.urgency(DriveState.HUNGER))
		var share := Rules.deficit_share(row[0], 0.6)
		var food = _candidate(&"eat", Rules.Rung.ROUTINE, [
			_reason(Rules.Term.BODILY_NEED, Rules.need_relief(hunger, share, 0.95), &"hunger"),
			_reason(Rules.Term.EFFORT, 0.05),
		])
		var work = _candidate(&"work", Rules.Rung.ROUTINE, [_reason(Rules.Term.LIKING, 0.35, &"project")])
		var record = DecisionCore.new().worth_stopping([food, work], work, 0.6, mind, true)
		var label := "hunger %.2f" % row[0]
		_expect_near(record.entry(food.stable_key()).worth, row[1], 0.011, label + " food worth")
		_expect_near(record.current_worth, row[2], 0.011, label + " work worth")
		_expect_near(record.threshold, row[3], 0.011, label + " needed to interrupt")
		_expect_equal(record.verdict, DecisionCore.VERDICT_SWITCH if row[4] else DecisionCore.VERDICT_KEEP, label + " verdict")


func _check_starving_without_known_food(risk_tolerance: float, worths: Array, chances: Array) -> void:
	var label := "starving rt %.1f" % risk_tolerance
	var drives = DriveState.new({DriveState.HUNGER: 0.90})
	var mind = _mind(drives, [DriveState.HUNGER])
	_expect_near(mind.reach, 0.5, 0.0001, label + " desperation reaches 0.5")
	var hunger := Rules.pressure(drives.urgency(DriveState.HUNGER))
	var unknown := Rules.curiosity_value(CURIOSITY, 1.0)

	var strike = _candidate(&"strike_closed", Rules.Rung.SIMILAR, [
		_reason(Rules.Term.BODILY_NEED, Rules.need_relief(hunger, 1.0, 0.30), &"hunger"),
		_reason(Rules.Term.CURIOSITY, unknown),
		_reason(Rules.Term.EFFORT, 0.022),
		_reason(Rules.Term.DANGER, Rules.danger_value(0.1, risk_tolerance, 0.0)),
	])
	var search = _candidate(&"search_again", Rules.Rung.FAMILIAR, [
		_reason(Rules.Term.BODILY_NEED, Rules.need_relief(hunger, 1.0, 0.25), &"hunger"),
		_reason(Rules.Term.EFFORT, 0.025),
	])
	var taste = _candidate(&"taste_unknown", Rules.Rung.NEW, [
		_reason(Rules.Term.BODILY_NEED, Rules.need_relief(hunger, 1.0, 0.65), &"hunger"),
		_reason(Rules.Term.CURIOSITY, unknown),
		_reason(Rules.Term.EFFORT, 0.043),
		_reason(Rules.Term.DANGER, Rules.danger_value(0.62, risk_tolerance, 0.0)),
	])
	var talk = _candidate(&"talk", Rules.Rung.WHIM, [_reason(Rules.Term.CURIOSITY, unknown)])
	var candidates := [strike, search, taste, talk]

	var record = DecisionCore.new().what_now(candidates, mind, RunRandomState.new(1, 0))
	_expect_near(record.entry(strike.stable_key()).worth, worths[0], 0.011, label + " strike worth")
	_expect_near(record.entry(search.stable_key()).worth, worths[1], 0.011, label + " search worth")
	_expect_near(record.entry(taste.stable_key()).worth, worths[2], 0.011, label + " taste worth")
	_expect_equal(record.entry(talk.stable_key()).exclusion, &"closed_rung", label + " desperation never opens a whim")
	_expect_frequencies(candidates, mind, [strike, search, taste], chances, label)


func _check_actor_takes_tool_during_work() -> void:
	var mind = _mind(DriveState.new(), [])
	var work = _candidate(&"work", Rules.Rung.ROUTINE, [_reason(Rules.Term.LIKING, 0.35, &"project")])
	var rows := [[0.9, 0.61, DecisionCore.VERDICT_SWITCH], [0.7, 0.46, DecisionCore.VERDICT_KEEP]]
	for row in rows:
		var chase = _candidate(&"chase", Rules.Rung.ROUTINE, [
			_reason(Rules.Term.EMOTION, Rules.emotion_value(row[0], 1.0), &"anger"),
			_reason(Rules.Term.EFFORT, 0.065),
		])
		var record = DecisionCore.new().worth_stopping([chase], work, 0.6, mind, true)
		var label := "anger %.1f" % row[0]
		_expect_near(record.entry(chase.stable_key()).worth, row[1], 0.011, label + " chase worth")
		_expect_near(record.threshold, 0.54, 0.001, label + " needed")
		_expect_equal(record.verdict, row[2], label + " verdict")


func _mind(drives, unsolved: Array):
	var urgencies := {}
	for drive_id in drives.need_ids():
		urgencies[drive_id] = drives.urgency(drive_id)
	return DecisionMind.derive(urgencies, CURIOSITY, 0.0, unsolved)


func _candidate(intention: StringName, rung: int, reasons: Array):
	return WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, intention), RoleBinding.new(), rung, reasons)


func _reason(term: int, value: float, key: StringName = &""):
	return WorthReason.new(term, value, &"test", key)


func _expect_frequencies(candidates: Array, mind, expected_of: Array, expected: Array, label: String) -> void:
	var core = DecisionCore.new()
	var run_random = RunRandomState.new(20261224, 0)
	var counts := {}
	for _index in range(DRAWS):
		var key: String = core.what_now(candidates, mind, run_random).winner.stable_key()
		counts[key] = int(counts.get(key, 0)) + 1
	for index in range(expected_of.size()):
		var frequency := float(counts.get(expected_of[index].stable_key(), 0)) / float(DRAWS)
		_expect_near(frequency, expected[index], FREQUENCY_TOLERANCE, "%s chance of %s" % [label, expected_of[index].stable_key()])


func _expect_near(actual: float, expected: float, tolerance: float, label: String) -> void:
	if absf(actual - expected) > tolerance:
		_failures.append("%s | expected=%.4f actual=%.4f" % [label, expected, actual])


func _expect_equal(actual, expected, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, str(expected), str(actual)])
