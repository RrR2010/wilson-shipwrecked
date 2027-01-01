extends SceneTree

# Rows 2 to 4 of the first slice's gate (2026-12-28-interaction-and-mind-spec.md §4.3),
# as exact chances over the states of the scene's map.
#
#   godot --headless --path . --script tools/decision_map/gate_rows.gd -- --config=res://path.json [--live] [--seed=N]
#
# --seed draws another 30 states than those the gate is judged on.
# The config says which kind of thing he is angry at (`gate_thing`). --live reads today's options instead of the planned ones. Exit 1 when a row is missed.

const MapRunner = preload("res://tools/decision_map/map_runner.gd")
const HUNGRY: Array = [0.6, 0.61, 0.62, 0.63, 0.64, 0.65, 0.66, 0.67, 0.68, 0.69, 0.7, 0.71, 0.72, 0.73, 0.74, 0.75]
const NEED: StringName = &"hunger"
## A search is a step to food only when that is his weightiest reason for it, as the
## balloon would show; a walk to an unseen place that might also feed him is not.
const SEARCHES: Array[String] = ["go_look", "search_place"]
const SHOWN := 7


func _init() -> void:
	var planned := not OS.get_cmdline_user_args().has("--live")
	var met := true
	var states := 0
	var path := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--config="):
			path = argument.trim_prefix("--config=")
		if argument.begins_with("--seed="):
			states = int(argument.trim_prefix("--seed="))
	if not FileAccess.file_exists(path):
		print("USAGE: -- --config=res://path.json [--live] [--seed=N]")
		quit(2)
		return
	for row in [[2, "hungry", 0.70, 1.0], [3, "other_food", 0.25, 0.50], [4, "hurt", 0.60, 1.0]]:
		var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		config["variant"] = row[1]
		config["planned"] = planned
		if states > 0:
			config["random"]["seed"] = states
		if row[0] != 4:
			config["axes"] = config["axes"].filter(func(axis): return axis["kind"] != "emotion")
			config["axes"].filter(func(axis): return axis["id"] == String(NEED))[0]["values"] = HUNGRY
		var runner = MapRunner.new()
		var failure: String = runner.prepare(config)
		var found := {"points": [], "failure": failure}
		if failure.is_empty():
			found = runner.evaluate_range(0, runner.total())
		if not found.failure.is_empty():
			print("ERROR %s" % found.failure)
			quit(3)
			return
		var got := _read(row[0], found.points, config["gate_thing"])
		var passed: bool = got.share >= row[2] and got.share <= row[3]
		met = met and passed
		print("row %d: %.1f%% (asked %d to %d%%) %s | %s" % [row[0], 100.0 * got.share, 100 * row[2], 100 * row[3], "met" if passed else "MISSED", got.also])
		print("   " + got.most)
	quit(0 if met else 1)


func _read(row: int, points: Array, thing: String) -> Dictionary:
	var towards := 0.0
	var searched := 0.0
	var any_search := 0.0
	var shaken := 0.0
	var blows := 0.0
	var answers := 0.0
	var all := {}
	for point in points:
		for label in point.choices:
			var choice: Dictionary = point.choices[label]
			all[label] = all.get(label, 0.0) + choice.p / points.size()
			var act: String = label.get_slice(" ", 0)
			var first_of_all: float = choice.purposes.get("need:" + String(NEED), 0.0)
			towards += first_of_all if act in SEARCHES else choice.needs.get(NEED, 0.0)
			searched += first_of_all if act in SEARCHES else 0.0
			any_search += choice.p if act in SEARCHES else 0.0
			if act == "shake":
				shaken += choice.needs.get(NEED, 0.0)
			if act in ["strike", "slam", "kick", "shout_at"] and label.contains("target=" + thing):
				answers += choice.p
				if act in ["strike", "slam"]:
					blows += choice.p
	var labels: Array = all.keys()
	labels.sort_custom(func(a, b): return all[a] > all[b])
	var most := ", ".join(labels.slice(0, SHOWN).map(func(label): return "%s %.1f" % [label, 100.0 * all[label]]))
	var count := float(points.size())
	match row:
		2: return {"share": towards / count, "most": most, "also": "shake for it %.1f%%, search first of all for it %.1f%% of %.1f%% searches" % [100.0 * shaken / count, 100.0 * searched / count, 100.0 * any_search / count]}
		3: return {"share": shaken / count, "most": most, "also": "all steps to food %.1f%%" % [100.0 * towards / count]}
	return {"share": 0.0 if answers == 0.0 else blows / answers, "most": most, "also": "of all choices %.1f%%" % [100.0 * blows / count]}
