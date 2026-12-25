extends SceneTree

## The two layers of the decision map (tools/decision_map): a scenario's run and
## options are reused by its variations. A spread of points, asked in one process so
## that they share what they may, gives exactly what each gives asked from scratch.

const MapRunner = preload("res://tools/decision_map/map_runner.gd")

const CONFIG := "res://tools/decision_map/study_map.json"
## Enough things that the caps leave some out, few enough to stay quick.
const PLACEMENTS := [
	"bush_1", "red_mushroom_1", "coconut_1", "coconut_2", "spring_1", "shell_bowl_1", "crate_1",
	"driftwood_1", "plank_1", "stake_1", "pole_1", "rope_1", "frond_1", "stone_1", "coin_1", "conch_1",
	"palm_1", "log_1", "gerald_1",
]
const POINTS := 40

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS decision_map_reuse_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL decision_map_reuse_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var config = JSON.parse_string(FileAccess.get_file_as_string(CONFIG))
	config["scenarios"] = [
		{"id": "a", "history": "experienced", "profile": "explorer", "placements": PLACEMENTS},
		{"id": "b", "history": "after_setback", "profile": "cautious", "placements": PLACEMENTS},
		{"id": "c", "history": "after_setback", "profile": "explorer", "placements": PLACEMENTS, "weather": "storm"},
		{"id": "d", "history": "experienced", "profile": "cautious", "placements": PLACEMENTS.slice(6)},
	]
	config["rotations"] = 2
	config["enumeration"] = 2
	config["tries"] = 1
	config["random"]["samples"] = 200
	var reusing = MapRunner.new()
	var reference = MapRunner.new()
	reference.reuse = false
	var failure: String = reusing.prepare(config) + reference.prepare(config)
	_expect(failure.is_empty(), "the map prepares: %s" % failure)
	if not failure.is_empty():
		return
	# Spread over every layer and axis, then neighbours that differ in one value.
	var ids: Array = []
	for index in range(POINTS):
		ids.append(index * reusing.total() / POINTS)
	ids.append_array([ids[1] + 1, ids[1], ids[2] + 1])
	var offered := 0
	for id in ids:
		var shared = reusing.point_at(id)
		var fresh = reference.point_at(id)
		var shared_failure: String = reusing.evaluate(shared)
		var fresh_failure: String = reference.evaluate(fresh)
		_expect(shared_failure == "" and fresh_failure == "", "point %d is evaluated" % id)
		offered += fresh.choices.size()
		_expect(var_to_str(_result(shared)) == var_to_str(_result(fresh)),
			"point %d (%s %s) differs from its own evaluation" % [id, fresh.layer, fresh.varied])
		if not _failures.is_empty():
			break
	_expect(offered > POINTS * 5, "the states offer choices: %d" % offered)
	_completed = true


func _result(point) -> Array:
	return [point.values, point.choices, point.focus, point.reach, point.switch_share, point.switch_to]


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
