extends SceneTree

## The decision map (tools/decision_map): DecisionCore reports the exact
## probability of each candidate of a draw, and a tiny map of the study pack is
## written, sums to one per point and repeats exactly.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Core = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const MapRunner = preload("res://tools/decision_map/map_runner.gd")

const CONFIG := "res://tools/decision_map/study_map.json"
const DRAWS := 1200

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS decision_map_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL decision_map_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_probabilities_match_the_draw()
	_tiny_map()
	_completed = true


## Two rungs, two candidates in one of them and one below the floor.
func _probabilities_match_the_draw() -> void:
	var mind = DecisionMind.derive({}, 1.0, 1.0, [])
	var candidates: Array = [
		_candidate(&"one", Rules.Rung.ROUTINE, 0.30),
		_candidate(&"two", Rules.Rung.ROUTINE, 0.25),
		_candidate(&"three", Rules.Rung.NEW, 0.30),
		_candidate(&"faint", Rules.Rung.ROUTINE, 0.01),
	]
	var core = Core.new()
	var random = RunRandomState.new(11)
	var expected: Dictionary = {}
	var won := {}
	for index in range(DRAWS):
		var record = core.what_now(candidates, mind, random)
		expected = Core.probabilities(record)
		var key: String = record.winner.stable_key()
		won[key] = won.get(key, 0) + 1
	var total := 0.0
	for key in expected:
		total += expected[key]
		_expect(absf(expected[key] - won.get(key, 0) / float(DRAWS)) < 0.045,
			"%s: probability %.3f, drawn %.3f" % [key, expected[key], won.get(key, 0) / float(DRAWS)])
	_expect(absf(total - 1.0) < 0.000001, "probabilities sum to 1, not %f" % total)
	_expect(expected.get(candidates[3].stable_key(), -1.0) == 0.0, "an excluded candidate has no chance")

	var busy = core.worth_stopping(candidates, candidates[1], 0.0, mind, true)
	var verdict: Dictionary = Core.probabilities(busy)
	_expect(verdict.get(busy.winner.stable_key(), 0.0) == 1.0, "the comparison is certain")


func _tiny_map() -> void:
	var config = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	_expect(config is Dictionary, "the map config is a JSON object")
	if not (config is Dictionary):
		return
	config.merge(config["tiny"], true)
	var first := OS.get_cache_dir().path_join("decision_map_test_a_%d" % OS.get_process_id())
	var second := OS.get_cache_dir().path_join("decision_map_test_b_%d" % OS.get_process_id())
	var runner = MapRunner.new()
	var failure: String = runner.run(config, first)
	_expect(failure.is_empty(), "the tiny map runs: %s" % failure)
	if not failure.is_empty():
		return
	_expect(MapRunner.new().run(config, second).is_empty(), "the tiny map runs again")
	for file in ["points.csv", "choices.csv", "acts.csv", "summary.md"]:
		var text := FileAccess.get_file_as_string(first.path_join(file))
		_expect(not text.is_empty(), "%s is written" % file)
		_expect(text == FileAccess.get_file_as_string(second.path_join(file)), "%s repeats exactly" % file)
	_expect(runner.points.size() > 4, "the tiny map has points: %d" % runner.points.size())
	for point in runner.points:
		var sum := 0.0
		for choice in point.choices:
			sum += point.choices[choice].p
		_expect(absf(sum - 1.0) < 0.000001, "point %d sums to 1, not %f" % [point.id, sum])
	for directory in [first, second]:
		for file in DirAccess.get_files_at(directory):
			DirAccess.remove_absolute(directory.path_join(file))
		DirAccess.remove_absolute(directory)


func _candidate(name: StringName, rung: int, value: float):
	return WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, name), RoleBinding.new(), rung,
		[WorthReason.new(Rules.Term.BODILY_NEED, value, &"test", name)]
	)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
