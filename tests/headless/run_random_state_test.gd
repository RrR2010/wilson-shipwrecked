extends SceneTree

const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

var _failures: Array[String] = []


func _init() -> void:
	_run_test()
	if _failures.is_empty():
		print("PASS run_random_state_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL run_random_state_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_test() -> void:
	_check_hash_vectors()
	_check_same_key_same_number()
	_check_draws_depend_only_on_key()
	_check_decision_counter()
	_check_seed_changes_draws()
	_check_large_and_negative_seeds()
	_check_bounds_and_distribution()


func _check_hash_vectors() -> void:
	# Published MurmurHash3_x86_32 vectors: the hash is implemented here, so its
	# stability does not depend on Godot's built-in hash().
	_expect_equal(RunRandomState.murmur3_32("hello".to_utf8_buffer(), 0), 613153351, "murmur3 x86_32 matches the published vector for hello")
	_expect_equal(RunRandomState.murmur3_32(PackedByteArray(), 1), 1364076727, "murmur3 x86_32 matches the published vector for the empty input with seed 1")
	_expect_equal(RunRandomState.murmur3_32(PackedByteArray(), 0), 0, "murmur3 x86_32 of the empty input with seed 0 is zero")


func _check_same_key_same_number() -> void:
	var first = RunRandomState.new(424242, 3)
	var second = RunRandomState.new(424242, 3)
	var key := "rung:eat:candidate_7"
	var value: float = first.unit(key)
	_expect_equal(first.unit(key), value, "same key returns the same number when drawn twice")
	_expect_equal(second.unit(key), value, "an equal state returns the same number for the same key")
	_expect_true(value >= 0.0 and value < 1.0, "unit draw lies in [0,1)")


func _check_draws_depend_only_on_key() -> void:
	var state = RunRandomState.new(777, 5)
	var a_alone: float = state.unit("candidate:a")
	var b_alone: float = state.unit("candidate:b")

	# Reordering draws and interleaving unrelated draws must not move any value.
	var reordered = RunRandomState.new(777, 5)
	var b_first: float = reordered.unit("candidate:b")
	reordered.unit("candidate:unrelated_new")
	reordered.unit("candidate:unrelated_other")
	var a_after: float = reordered.unit("candidate:a")
	_expect_equal(a_after, a_alone, "adding and reordering unrelated draws does not change a draw")
	_expect_equal(b_first, b_alone, "draw order does not change another key's draw")
	_expect_true(a_alone != b_alone, "different keys give different numbers in this sample")

	# Stateless: a draw is a pure function of (seed, decision, key).
	_expect_equal(RunRandomState.keyed_unit(777, 5, "candidate:a"), a_alone, "static keyed draw matches the instance draw")


func _check_decision_counter() -> void:
	var state = RunRandomState.new(99, 0)
	_expect_equal(state.decision_number, 0, "decision counter starts at the persisted value")
	var before: float = state.unit("rung:idle")
	_expect_equal(state.advance_decision(), 1, "advance_decision returns the new decision number")
	_expect_equal(state.decision_number, 1, "advance_decision increments the counter")
	var after: float = state.unit("rung:idle")
	_expect_true(before != after, "the same key draws a new number in a new decision")
	_expect_equal(after, RunRandomState.keyed_unit(99, 1, "rung:idle"), "draw uses the current decision number")

	var distinct := {}
	var probe = RunRandomState.new(99, 0)
	for _index in range(20):
		distinct[probe.unit("rung:idle")] = true
		probe.advance_decision()
	_expect_equal(distinct.size(), 20, "twenty decisions give twenty distinct numbers for one key")


func _check_seed_changes_draws() -> void:
	var one = RunRandomState.new(1, 0)
	var two = RunRandomState.new(2, 0)
	_expect_true(one.unit("candidate:a") != two.unit("candidate:a"), "different run seeds give different numbers for the same key")


func _check_large_and_negative_seeds() -> void:
	# 2^53 + 1 cannot survive a float round trip, so seed identity must stay exact.
	var large = RunRandomState.new(9007199254740993, 0)
	var neighbour = RunRandomState.new(9007199254740992, 0)
	_expect_true(large.unit("candidate:a") != neighbour.unit("candidate:a"), "seeds above 2^53 are distinguished exactly")
	var negative = RunRandomState.new(-123456789012345678, 0)
	_expect_equal(negative.run_seed, -123456789012345678, "negative 64-bit seed is kept exactly")
	_expect_equal(RunRandomState.keyed_unit(-123456789012345678, 0, "candidate:a"), negative.unit("candidate:a"), "negative seed draws are reproducible")


func _check_bounds_and_distribution() -> void:
	var state = RunRandomState.new(31337, 0)
	var buckets := [0, 0, 0, 0]
	var total := 0.0
	var samples := 4000
	for index in range(samples):
		var value: float = state.unit("sample:%d" % index)
		_expect_true(value >= 0.0 and value < 1.0, "sample %d lies in [0,1)" % index)
		total += value
		buckets[int(value * 4.0)] += 1
	var mean := total / float(samples)
	_expect_true(mean > 0.47 and mean < 0.53, "sample mean is near one half (got %f)" % mean)
	for bucket in buckets:
		_expect_true(bucket > 850 and bucket < 1150, "each quarter receives about a quarter of samples (got %d)" % bucket)

	_expect_equal(state.below("pick", 1), 0, "below(1) is always zero")
	var seen := {}
	for index in range(200):
		var picked: int = state.below("pick:%d" % index, 5)
		_expect_true(picked >= 0 and picked < 5, "below(5) lies in [0,5)")
		seen[picked] = true
	_expect_equal(seen.size(), 5, "below(5) reaches every outcome over many keys")


func _expect_true(condition: bool, label: String) -> void:
	if not condition:
		_failures.append("Expected true: %s" % label)


func _expect_equal(actual, expected, label: String) -> void:
	if actual != expected:
		_failures.append("Expected %s, got %s: %s" % [str(expected), str(actual), label])
