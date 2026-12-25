extends SceneTree

# Hunches as pure arithmetic (DOMAIN_MODEL.md §15): no world, no content. The
# figures are the worked cases of the accepted learning proposal.

const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")

const STONE: Array = ["act", "tool.graspable", "tool.hardness=high", "tool.colour=grey"]
const HAMMER: Array = ["act", "tool.graspable", "tool.hardness=high", "tool.shape=long"]
const PUMICE: Array = ["act", "tool.graspable", "tool.hardness=low", "tool.colour=grey"]
const MUSHROOM: Array = ["act", "target.colour=red", "target.texture=soft"]
const RED_FRUIT: Array = ["act", "target.colour=red"]
const GREEN_FRUIT: Array = ["act", "target.colour=green"]
const GIVES := "gives:drinkable"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS hunch_table_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL hunch_table_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_a_first_success_is_a_weak_hunch_that_reaches_the_alike()
	_the_one_that_matters_separates()
	_a_superstition_forms_and_dies()
	_he_learns_faster_from_harm_and_at_the_rate_given()
	_a_line_is_born_only_by_happening_and_a_test_must_be_fair()
	_starting_knowledge_is_shaken_less()
	_stays_bounded()
	_round_trips()
	_completed = true


func _a_first_success_is_a_weak_hunch_that_reaches_the_alike() -> void:
	var ledger = ExperienceLedger.new()
	var lesson := _strike(ledger, "stone", STONE, true)
	_expect_near(lesson[GIVES].expected, 0.0, "nothing was expected")
	_expect_near(lesson[GIVES].surprise, 1.0, "so it is a full surprise")
	_expect_near(ledger.predict(&"strike", GIVES, STONE), 0.30, "a weak hunch")
	_expect_near(ledger.chance(&"strike", _kinds("stone"), GIVES, STONE), 0.65, "his own try counts beside it")
	_expect_near(ledger.predict(&"strike", GIVES, HAMMER), 0.225, "three of four cues are known")
	_expect(ledger.has_hunch(&"strike", HAMMER, 0.10), "the hammer seems alike")
	_strike(ledger, "hammer", HAMMER, false)
	_expect_near(ledger.predict(&"strike", GIVES, HAMMER), 0.158, "a miss weakens it")
	_expect_near(ledger.chance(&"strike", _kinds("hammer"), GIVES, HAMMER), 0.079, "and the chance with it")
	_expect_near(ledger.chance(&"strike", _kinds("stone"), GIVES, STONE), 0.625, "the stone is barely shaken")
	_strike(ledger, "hammer", HAMMER, true)
	_expect_near(ledger.chance(&"strike", _kinds("hammer"), GIVES, HAMMER), 0.470, "two tries, one opened")


func _the_one_that_matters_separates() -> void:
	var ledger = ExperienceLedger.new()
	_strike(ledger, "stone", STONE, true)
	_expect_near(ledger.predict(&"strike", GIVES, PUMICE), 0.225, "grey and graspable, he cannot tell yet")
	for attempt in range(3):
		_strike(ledger, "pumice", PUMICE, false)
	_expect_near(ledger.predict(&"strike", GIVES, PUMICE), 0.077, "the wrong hunch dies")
	_expect_near(ledger.predict(&"strike", GIVES, HAMMER), 0.151, "hardness keeps its share")
	_expect(not ledger.has_hunch(&"strike", PUMICE, 0.10), "no longer alike")


func _a_superstition_forms_and_dies() -> void:
	var ledger = ExperienceLedger.new()
	_eat(ledger, "mushroom", MUSHROOM, 0.6)
	_expect_near(ledger.predict(&"eat", "hurts", RED_FRUIT), 0.36, "red is blamed too")
	_expect_near(ledger.hunch_size(&"eat", "hurts"), 0.6, "and how much it hurt")
	_eat(ledger, "red", RED_FRUIT, 0.0)
	_expect_near(ledger.chance(&"eat", _kinds("red"), "hurts", RED_FRUIT), 0.126, "one safe meal")
	for meal in range(4):
		_eat(ledger, "red", RED_FRUIT, 0.0)
	_expect(ledger.chance(&"eat", _kinds("red"), "hurts", RED_FRUIT) < 0.02, "the superstition is gone")
	for meal in range(5):
		_eat(ledger, "green", GREEN_FRUIT, 0.0)
	_expect(ledger.chance(&"eat", _kinds("green"), "hurts", GREEN_FRUIT) < 0.04, "green fruit he has lived with is safe")
	_expect(ledger.chance(&"eat", _kinds("mushroom"), "hurts", MUSHROOM) > 0.5, "the mushroom is still feared")


func _he_learns_faster_from_harm_and_at_the_rate_given() -> void:
	var ledger = ExperienceLedger.new()
	_eat(ledger, "mushroom", MUSHROOM, 0.6)
	_expect_near(ledger.predict(&"eat", "hurts", MUSHROOM), 0.54, "0.30 + 0.40 x harm")
	var quick = ExperienceLedger.new()
	quick.learning_rate = 0.5
	_strike(quick, "stone", STONE, true)
	_expect_near(quick.predict(&"strike", GIVES, STONE), 0.5, "the rate is open to whoever holds it")


func _a_line_is_born_only_by_happening_and_a_test_must_be_fair() -> void:
	var ledger = ExperienceLedger.new()
	ledger.teach(&"drink", _kinds("jar"), ["act"], {"pressed": [&"thirst"]})
	_expect(ledger.hunches().is_empty(), "nothing happened, no line")
	ledger.teach(&"drink", _kinds("jar"), ["act"], {"pressed": [&"thirst"], "relief": {&"thirst": 0.4}})
	_expect_near(ledger.predict(&"drink", "feels:thirst", ["act"]), 0.30, "born by happening")
	_expect_near(ledger.chance(&"drink", _kinds("jar"), "feels:thirst", ["act"]), 0.433, "the earlier empty try counts against it")
	ledger.teach(&"drink", _kinds("jar"), ["act"], {})
	_expect_near(ledger.predict(&"drink", "feels:thirst", ["act"]), 0.30, "not thirsty, nothing to judge by")
	var strikes = ExperienceLedger.new()
	_strike(strikes, "stone", STONE, true)
	strikes.teach(&"strike", _kinds("stone"), STONE, {"shown": [&"drinkable"]})
	_expect_near(strikes.predict(&"strike", GIVES, STONE), 0.30, "what already shows it tests nothing")


func _starting_knowledge_is_shaken_less() -> void:
	var ledger = ExperienceLedger.new()
	ledger.seed_hunch(&"drink", "feels:thirst", "act", 0.8, 0.3)
	_expect_near(ledger.chance(&"drink", _kinds("jar"), "feels:thirst", ["act"]), 0.8, "believed before living it")
	_expect_near(ledger.hunch_size(&"drink", "feels:thirst"), 0.3, "with its expected size")
	ledger.teach(&"drink", _kinds("jar"), ["act"], {"pressed": [&"thirst"]})
	_expect_near(ledger.predict(&"drink", "feels:thirst", ["act"]), 0.56, "the same rule: 0.30 of the surprise")
	_expect_near(ledger.chance(&"drink", _kinds("jar"), "feels:thirst", ["act"]), 0.28, "but that thing drops at once")
	ledger.teach(&"drink", _kinds("jar"), ["act"], {"pressed": [&"thirst"], "relief": {&"thirst": 0.5}})
	_expect_near(ledger.hunch_size(&"drink", "feels:thirst"), 0.5, "felt amounts replace the expected one")


func _stays_bounded() -> void:
	var ledger = ExperienceLedger.new()
	for index in range(ExperienceLedger.MAX_HUNCHES + 8):
		ledger.teach(StringName("act_%03d" % index), {}, ["act"], {"harm": 0.1})
	_expect_equal(ledger.hunches().size(), ExperienceLedger.MAX_HUNCHES, "lines are bounded")
	var wide = ExperienceLedger.new()
	for round in range(4):
		var cues: Array = ["act"]
		for index in range(10):
			cues.append("target.p%d_%d=x" % [round, index])
		wide.teach(&"hit", {}, cues, {"harm": 0.5})
	_expect(wide.hunches()[0].weights.size() <= ExperienceLedger.MAX_CUES_PER_HUNCH, "cues per line are bounded")
	_expect(wide.hunches()[0].weights.has("act"), "the base stays")


func _round_trips() -> void:
	var ledger = ExperienceLedger.new()
	_strike(ledger, "stone", STONE, true)
	_eat(ledger, "mushroom", MUSHROOM, 0.6)
	ledger.seed_hunch(&"rest", "feels:energy", "act", 0.8, 0.3)
	ledger.advance(42.0)
	var record: Dictionary = ledger.to_record()
	var restored = ExperienceLedger.new()
	_expect(restored.restore(JSON.parse_string(JSON.stringify(record))).ok, "restores")
	_expect_equal(JSON.stringify(restored.to_record()), JSON.stringify(record), "same after JSON")
	_expect_near(restored.chance(&"strike", _kinds("stone"), GIVES, STONE), 0.65, "tests and successes persist")
	var doubled := record.duplicate(true)
	doubled["hunches"].append(doubled["hunches"][0])
	_expect(not ExperienceLedger.new().restore(doubled).ok, "duplicate lines are refused")


func _kinds(kind: String) -> Dictionary:
	return {&"target": StringName(kind)}


func _strike(ledger, tool: String, cues: Array, opened: bool) -> Dictionary:
	ledger.record(&"strike", _kinds(tool), &"split_open" if opened else &"attempt_missed")
	return _by_effect(ledger.teach(&"strike", _kinds(tool), cues, {"gives": [&"drinkable"]} if opened else {}))


func _eat(ledger, kind: String, cues: Array, harm: float) -> Dictionary:
	ledger.record(&"eat", _kinds(kind), &"ate", {}, harm)
	return _by_effect(ledger.teach(&"eat", _kinds(kind), cues, {"harm": harm}))


func _by_effect(effects: Array) -> Dictionary:
	var found := {}
	for effect in effects:
		found[effect.effect] = effect
	return found


func _expect_near(actual: float, expected: float, label: String) -> void:
	if absf(actual - expected) > 0.0015:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
