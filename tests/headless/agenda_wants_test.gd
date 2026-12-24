extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const DecisionCoreRouter = preload("res://src/application/simulation/decision_core_router.gd")
const DecisionCommitCoordinator = preload("res://src/application/simulation/decision_commit_coordinator.gd")

var _failures: Array[String] = []
var _completed := false


## Nothing runs: a committed activity can always be stopped.
class NoExecutions:
	extends RefCounted

	func active_states() -> Array:
		return []

	func can_interrupt(_id) -> bool:
		return true


class Island:
	extends RefCounted
	var drives
	var agenda = preload("res://src/domain/cognition/current_intention_store.gd").new()
	var router
	var commit


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS agenda_wants_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL agenda_wants_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_losing_runners_up_become_wants()
	_weak_options_and_whims_are_not_kept()
	_a_want_competes_as_a_routine_option_with_a_small_bonus()
	_a_jump_leaves_the_old_activity_as_a_want_that_must_win_to_return()
	_what_he_just_left_is_briefly_worth_less()
	_wants_expire()
	_an_overwhelming_need_clears_unrelated_wants()
	_the_agenda_stays_bounded()
	_current_and_suspended_exits_name_a_reason()
	_completed = true


func _losing_runners_up_become_wants() -> void:
	var island := _island()
	var offers := [_offer(&"a", 0.6), _offer(&"b", 0.55), _offer(&"c", 0.5), _offer(&"d", 0.45), _offer(&"e", 0.4)]
	var result = _decide(island, offers)
	var winner: String = result.selected_candidate.intention_id.value
	var expected: Array = ["a", "b", "c", "d", "e"].filter(func(name): return name != winner).slice(0, 3)
	_expect_equal(_names(island), expected, "the three best losers are wanted, never the winner")
	var events: Array = island.agenda.drain_events()
	_expect(events.any(func(event): return event.change == &"want_added" and event.reason == &"runner_up"), "added for a reason: %s" % [events])
	_expect_equal(island.agenda.current().intention_id.value, result.selected_candidate.intention_id.value, "the winner is current")


func _weak_options_and_whims_are_not_kept() -> void:
	# Curious and restless, so the whim takes part.
	var island := _island(1.0)
	island.drives.set_value(DriveState.STIMULATION, 0.99)
	_decide(island, [_offer(&"best", 0.5), _offer(&"weak", 0.29), _offer(&"whim", 0.34, Rules.Rung.WHIM)])
	_expect_equal(island.router.last_record.entry(_key(&"whim")).exclusion, &"", "the whim took part")
	_expect(not _names(island).has("weak") and not _names(island).has("whim"), "below 0.30 or a whim is not worth keeping: %s" % [_names(island)])


func _a_want_competes_as_a_routine_option_with_a_small_bonus() -> void:
	var island := _island()
	_want(island, &"new_thing")
	_decide(island, [_offer(&"new_thing", 0.4, Rules.Rung.NEW)])
	var entry = island.router.last_record.entry(_key(&"new_thing"))
	_expect_equal(entry.rung, Rules.Rung.ROUTINE, "a want is routine, whatever rung it came from")
	_expect(absf(entry.worth - 0.45) < 0.0001, "want bonus 0.05: %s" % entry.worth)
	_expect_equal(entry.exclusion, &"", "it takes part with reach closed")
	_want(island, &"unoffered")
	island.agenda.clear(&"test")
	_decide(island, [_offer(&"new_thing", 0.4)])
	_expect(island.router.last_record.entry(_key(&"unoffered")) == null, "a want proposes nothing no source offers")


func _a_jump_leaves_the_old_activity_as_a_want_that_must_win_to_return() -> void:
	var island := _island()
	_decide(island, [_offer(&"work", 0.3)])
	_expect_equal(island.agenda.current().intention_id.value, &"work", "working")
	island.agenda.drain_events()
	var result = _decide(island, [_offer(&"work", 0.3), _offer(&"better", 0.8)])
	_expect_equal(result.regime, &"switch", "clearly better")
	_expect_equal(island.agenda.current().intention_id.value, &"better", "jumped")
	_expect_equal(_names(island), ["work"], "the old activity is a want")
	var events: Array = island.agenda.drain_events()
	_expect(events.any(func(event): return event.change == &"current_left" and event.reason == &"jumped"), "the old activity left for a reason: %s" % [events])
	_expect(events.any(func(event): return event.change == &"want_added" and event.reason == &"jumped_from"), "and became a want: %s" % [events])
	island.agenda.clear(&"completed")
	island.commit.advance_agenda(1.0)
	_expect(not island.agenda.has_current(), "nothing restores a want")
	_expect_equal(_names(island), ["work"], "it waits")
	# It returns only as the winner of a decision, and then leaves the agenda's wants.
	_decide(island, [_offer(&"work", 0.3)])
	_expect_equal(island.agenda.current().intention_id.value, &"work", "it won")
	_expect_equal(_names(island), [], "promoted")
	events = island.agenda.drain_events()
	_expect(events.any(func(event): return event.change == &"want_dropped" and event.reason == &"chosen"), "promotion is recorded: %s" % [events])


func _what_he_just_left_is_briefly_worth_less() -> void:
	var island := _island()
	_decide(island, [_offer(&"work", 0.3)])
	_decide(island, [_offer(&"work", 0.3), _offer(&"better", 0.8)])
	island.agenda.clear(&"completed")
	_decide(island, [_offer(&"work", 0.6)])
	var entry = island.router.last_record.entry(_key(&"work"))
	_expect(absf(entry.just_left_penalty - 0.15) < 0.0001, "just left: %s" % entry.just_left_penalty)

	island = _island()
	_decide(island, [_offer(&"work", 0.3)])
	_decide(island, [_offer(&"work", 0.3), _offer(&"better", 0.8)])
	island.agenda.clear(&"completed")
	island.commit.advance_agenda(30.0)
	_decide(island, [_offer(&"work", 0.6)])
	_expect_equal(island.router.last_record.entry(_key(&"work")).just_left_penalty, 0.0, "faded after 30 s")

	island = _island()
	_decide(island, [_offer(&"work", 0.3)])
	_decide(island, [_offer(&"work", 0.3), _offer(&"better", 0.8)])
	island.agenda.clear(&"completed")
	var changed = _offer(&"work", 0.6)
	changed.reasons.append(WorthReason.new(Rules.Term.WINDOW, 0.1, &"test", &"closing"))
	_decide(island, [changed])
	_expect_equal(island.router.last_record.entry(_key(&"work")).just_left_penalty, 0.0, "its situation changed")


func _wants_expire() -> void:
	var island := _island()
	_want(island, &"swim")
	island.agenda.drain_events()
	island.commit.advance_agenda(Rules.WANT_LIFETIME - 1.0)
	_expect_equal(_names(island), ["swim"], "still wanted")
	island.commit.advance_agenda(1.0)
	_expect_equal(_names(island), [], "about five minutes")
	var events: Array = island.agenda.drain_events()
	_expect_equal(events.map(func(event): return [event.change, event.reason]), [[&"want_dropped", &"expired"]], "with a reason")


func _an_overwhelming_need_clears_unrelated_wants() -> void:
	var island := _island()
	_want(island, &"swim")
	_want(island, &"eat")
	island.agenda.drain_events()
	island.drives.set_value(DriveState.HUNGER, 0.99)
	# Boredom alone is never overwhelming: the next island checks it.
	var food = _offer(&"eat", 0.6, Rules.Rung.ROUTINE, DriveState.HUNGER)
	_decide(island, [_offer(&"swim", 0.9), food, _offer(&"other", 0.5)])
	_expect(not _names(island).has("swim"), "unrelated want cleared: %s" % [_names(island)])
	_expect(not _names(island).has("other"), "and no unrelated one is taken up: %s" % [_names(island)])
	var events: Array = island.agenda.drain_events()
	_expect(events.any(func(event): return event.change == &"want_dropped" and event.reason == &"overwhelming_need" and event.intention == &"swim"), "with a reason: %s" % [events])
	_expect(island.agenda.current().intention_id.value == &"eat" or _names(island).has("eat") or events.any(func(event): return event.intention == &"eat" and event.reason == &"chosen"), "the one that serves it stays")

	island = _island()
	_want(island, &"swim")
	island.drives.set_value(DriveState.STIMULATION, 0.99)
	_decide(island, [_offer(&"swim", 0.4), _offer(&"other", 0.4)])
	_expect(island.agenda.current().intention_id.value == &"swim" or _names(island).has("swim"), "boredom does not clear wants")


func _the_agenda_stays_bounded() -> void:
	var island := _island()
	_want(island, &"a", 0.5)
	_want(island, &"b", 0.6)
	_want(island, &"c", 0.7)
	island.agenda.drain_events()
	_want(island, &"d", 0.4)
	_expect_equal(_names(island), ["a", "b", "c"], "a weaker newcomer is not admitted")
	_want(island, &"e", 0.65)
	_expect_equal(_names(island), ["b", "c", "e"], "the weakest makes room")
	var events: Array = island.agenda.drain_events()
	_expect(events.any(func(event): return event.change == &"want_dropped" and event.reason == &"displaced" and event.intention == &"a"), "displaced with a reason: %s" % [events])
	# What he jumped from is always kept, whatever it was worth.
	_decide(island, [_offer(&"f", 0.3)])
	_decide(island, [_offer(&"f", 0.3), _offer(&"g", 0.9)])
	_expect(_names(island).has("f") and _names(island).size() == 3, "the activity left is kept: %s" % [_names(island)])


func _current_and_suspended_exits_name_a_reason() -> void:
	var agenda = CurrentIntentionStore.new()
	agenda.select(_intention(&"a"), RoleBinding.new(), &"s1")
	agenda.suspend_current()
	agenda.select(_intention(&"b"), RoleBinding.new(), &"s2")
	agenda.clear(&"completed")
	agenda.clear_suspended(&"no_longer_valid")
	var events: Array = agenda.drain_events()
	_expect_equal(
		events.map(func(event): return [event.change, event.reason, event.intention]),
		[[&"current_left", &"threat", &"a"], [&"current_left", &"completed", &"b"], [&"suspended_left", &"no_longer_valid", &"a"]],
		"every exit has a reason"
	)


func _island(curiosity: float = 0.0) -> Island:
	var island := Island.new()
	island.drives = DriveState.new({}, NeedSet.core())
	var random = RunRandomState.new(7, 0)
	island.router = DecisionCoreRouter.new(
		island.drives, ExperienceLedger.new(), random, NoExecutions.new(), curiosity, NeedSet.core(), island.agenda
	)
	island.commit = DecisionCommitCoordinator.new(island.agenda, random)
	return island


## One decision, committed.
func _decide(island: Island, offers: Array):
	var result = island.router.resolve(offers, island.agenda.current())
	island.commit.apply(result, &"step")
	return result


func _offer(name: StringName, value: float, rung: int = Rules.Rung.ROUTINE, need: StringName = &"thirst"):
	return WorthCandidate.new(
		_intention(name), RoleBinding.new(), rung, [WorthReason.new(Rules.Term.BODILY_NEED, value, &"test", need)]
	)


func _want(island: Island, name: StringName, strength: float = 0.5) -> void:
	island.agenda.add_want(_intention(name), RoleBinding.new(), &"runner_up", strength, [])


func _intention(name: StringName):
	return DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, name)


func _key(name: StringName) -> String:
	return _offer(name, 0.0).stable_key()


func _names(island: Island) -> Array:
	var names: Array = island.agenda.wants().map(func(want): return String(want.intention_id.value))
	names.sort()
	return names


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
