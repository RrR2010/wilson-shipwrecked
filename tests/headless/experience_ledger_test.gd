extends SceneTree

const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS experience_ledger_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL experience_ledger_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_records_outcomes_per_act_and_kind()
	_tracks_freshness_and_monotony()
	_stays_bounded()
	_round_trips()
	_completed = true


func _records_outcomes_per_act_and_kind() -> void:
	var ledger = ExperienceLedger.new()
	_expect(ledger.record(&"hit", {&"target": &"a"}, &"nothing"), "a first outcome is new")
	_expect(not ledger.record(&"hit", {&"target": &"a"}, &"nothing"), "a repeated outcome is not")
	_expect(ledger.record(&"hit", {&"target": &"a"}, &"broke", {&"hunger": 0.4}), "another outcome is new")
	var entry = ledger.entry(&"hit", {&"target": &"a"})
	_expect_equal(entry.outcomes, {&"nothing": 2, &"broke": 1}, "counts per outcome, not a failure count")
	_expect_equal(entry.total(), 3, "total")
	_expect_equal(entry.relief, {&"hunger": [1, 0.4, 1, 0.0]}, "relief felt once")
	_expect(ledger.entry(&"hit", {&"target": &"b"}) == null, "another kind is another entry")


func _tracks_freshness_and_monotony() -> void:
	var ledger = ExperienceLedger.new()
	ledger.record(&"hit", {}, &"nothing")
	ledger.record(&"hit", {}, &"nothing")
	var entry = ledger.entry(&"hit", {})
	var stale: float = entry.freshness()
	_expect(stale < 0.5, "repeating wears it out: %s" % stale)
	ledger.advance(300.0)
	_expect(absf(ledger.monotony() - 0.5) < 0.001, "half way to monotony: %s" % ledger.monotony())
	ledger.advance(900.0)
	_expect_equal(ledger.monotony(), 1.0, "monotony is capped")
	_expect_equal(entry.freshness(), 1.0, "freshness recovers")
	_expect_equal(entry.total(), 2, "what happened is not forgotten")
	ledger.record(&"hit", {}, &"broke")
	_expect_equal(ledger.monotony(), 0.0, "something new ends the monotony")


func _stays_bounded() -> void:
	var ledger = ExperienceLedger.new()
	ledger.record(&"kept", {}, &"nothing")
	ledger.record(&"kept", {}, &"nothing")
	for index in range(ExperienceLedger.MAX_ENTRIES + 10):
		ledger.advance(1.0)
		ledger.record(&"act", {&"target": StringName("k%03d" % index)}, &"nothing")
	_expect_equal(ledger.entry_count(), ExperienceLedger.MAX_ENTRIES, "bounded")
	_expect(ledger.entry(&"kept", {}) != null, "the more informative entry stays")
	_expect(ledger.entry(&"act", {&"target": &"k000"}) == null, "the oldest least informative goes first")


func _round_trips() -> void:
	var ledger = ExperienceLedger.new()
	ledger.record(&"hit", {&"tool": &"b", &"target": &"a"}, &"broke", {&"hunger": 0.4}, 0.1)
	ledger.advance(42.0)
	var record: Dictionary = ledger.to_record()
	var restored = ExperienceLedger.new()
	var result = restored.restore(JSON.parse_string(JSON.stringify(record)))
	_expect(result.ok, "restores")
	_expect_equal(JSON.stringify(restored.to_record()), JSON.stringify(record), "same ledger after JSON")
	var doubled := record.duplicate(true)
	doubled["entries"].append(doubled["entries"][0])
	_expect(not ExperienceLedger.new().restore(doubled).ok, "duplicate entries are refused")


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
