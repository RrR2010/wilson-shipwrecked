extends SceneTree

# Rows 2 to 5 and 7 of the first slice's gate (2026-12-28-interaction-and-mind-spec.md §4.3),
# as exact chances over the states of the scene's map.
#
#   godot --headless --path . --script tools/decision_map/gate_rows.gd -- --config=res://path.json [--live] [--seed=N]
#
# --seed draws another 30 states than those the gate is judged on.
# The config says which kind of thing he is angry at (`gate_thing`). --live reads today's options instead of the planned ones. Exit 1 when a row is missed.
# Row 7 is the share of his choices of work that are steps of a dream, while it waits and, as the
# control, with nothing to make it wait. It is read twice: for one who has just arrived, to whom
# taking up a log is an act too new for most of these states with or without the rule, so its
# control proves nothing, and for one who has handled things, who is the one the exit code judges.
# Row 5 is how often he takes the step `goal_step` names, beside how often without the goal.

const MapRunner = preload("res://tools/decision_map/map_runner.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
const HUNGRY: Array = [0.6, 0.61, 0.62, 0.63, 0.64, 0.65, 0.66, 0.67, 0.68, 0.69, 0.7, 0.71, 0.72, 0.73, 0.74, 0.75]
const NEED: StringName = &"hunger"
## A search is a step to food only when that is his weightiest reason for it, as the
## balloon would show; a walk to an unseen place that might also feed him is not.
const SEARCHES: Array[String] = ["go_look", "search_place"]
const SHOWN := 7
const RISES := 3.0
const DREAMS := 0.2
const HANDLED: Array = [{"id": "arrived"}, {"id": "experienced", "experienced": true, "felt_needs": true, "routes": ["look", "handle"]}]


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
	if planned:
		var shares: Array = []
		for without in [false, true]:
			var config := _config(path, "roof_hangs", true, states, false)
			config["without_goal"] = without
			var found := _points(config)
			if not found.failure.is_empty():
				print("ERROR %s" % found.failure)
				quit(3)
				return
			shares.append(_share_of(found.points, config["goal_step"]))
		var risen: bool = shares[0] >= RISES * shares[1] and shares[0] > 0.0
		met = risen
		print("row 5: %.1f%% with the goal, %.1f%% without (asked %d times or more) %s" % [100.0 * shares[0], 100.0 * shares[1], int(RISES), "met" if risen else "MISSED"])
		for history in HANDLED:
			shares = []
			for unruled in [false, true]:
				var config := _config(path, "driftwood", true, states, false)
				config["histories"] = [history]
				config["dream"] = "raft"
				config["dream_unruled"] = unruled
				var found := _points(config)
				if not found.failure.is_empty():
					print("ERROR %s" % found.failure)
					quit(3)
					return
				shares.append(_dream_share(found.points, config["dream_step"]))
			var waits: bool = shares[0] == 0.0 and shares[1] > DREAMS
			met = met and (waits or history["id"] == "arrived" and shares[0] == 0.0)
			print("row 7, %s: %.1f%% of work is the dream's while it waits (asked none), %.1f%% without the rule (asked over %d%%) %s" % [
					history["id"], 100.0 * shares[0], 100.0 * shares[1], int(100 * DREAMS), "met" if waits else "MISSED"])
	for row in [[2, "hungry", 0.65, 1.0], [3, "other_food", 0.25, 0.50], [4, "hurt", 0.60, 1.0]]:
		var config := _config(path, row[1], planned, states, row[0] == 4)
		if row[0] != 4:
			config["axes"].filter(func(axis): return axis["id"] == String(NEED))[0]["values"] = HUNGRY
		var found := _points(config)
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


func _config(path: String, variant: String, planned: bool, states: int, angry: bool) -> Dictionary:
	var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	config["variant"] = variant
	config["planned"] = planned
	if states > 0:
		config["random"]["seed"] = states
	if not angry:
		config["axes"] = config["axes"].filter(func(axis): return axis["kind"] != "emotion")
	return config


func _points(config: Dictionary) -> Dictionary:
	var runner = MapRunner.new()
	var failure: String = runner.prepare(config)
	return {"points": [], "failure": failure} if not failure.is_empty() else runner.evaluate_range(0, runner.total())


func _share_of(points: Array, step: String) -> float:
	var total := 0.0
	for point in points:
		for label in point.choices:
			if label.begins_with(step):
				total += point.choices[label].p
	return total / points.size()


func _dream_share(points: Array, step: String) -> float:
	var work := 0.0
	var dream := 0.0
	for point in points:
		for label in point.choices:
			var built: float = point.choices[label].purposes.get(Purpose.BUILD, 0.0)
			work += built
			dream += built if label.begins_with(step) else 0.0
	return 0.0 if work == 0.0 else dream / work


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
