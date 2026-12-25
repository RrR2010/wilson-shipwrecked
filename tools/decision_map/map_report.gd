extends RefCounted

## Writes the map's data and a short summary of it. It counts; it concludes nothing.
## Everything is in a stable order and carries no timing, so a run repeats exactly.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

const DOMINANT := 0.8
const RARE := 0.01
## Distributions this close are the same one.
const SAME := 0.000001

var _map
var _directory: String
var _points_file: FileAccess
var _choices_file: FileAccess
var _ids := {}  # choice id -> label
## scenario id -> "act|term" -> points that had it
var _coverage := {}


## Opens the data tables. Returns "" or why it cannot.
func begin(map, directory: String) -> String:
	_map = map
	_directory = directory
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return "cannot create %s" % directory
	_points_file = FileAccess.open(directory.path_join("points.csv"), FileAccess.WRITE)
	_choices_file = FileAccess.open(directory.path_join("choices.csv"), FileAccess.WRITE)
	if _points_file == null or _choices_file == null:
		return "cannot write the tables"
	_points_file.store_string(",".join(["point", "scenario", "layer", "varied", "history", "profile", "decision"] + _map.axis_ids() + [
		"focus", "reach", "top", "top_p", "entropy_bits", "open_choices", "busy_switch_share", "busy_switch_to",
	]) + "\n")
	_choices_file.store_string("point,choice_id,p,peak_window_p,worth,rung\n")
	return ""


## The text of some points, ready to append: {points, choices, ids}. A child
## process makes it; the parent only concatenates.
func rows(evaluated: Array, axes: Array) -> Dictionary:
	var ids := {}
	var by_label := {}
	var point_lines: PackedStringArray = []
	var choice_lines: PackedStringArray = []
	var coverage := {}
	for point in evaluated:
		point_lines.append(_point_line(point, axes))
		var seen: Dictionary = coverage.get_or_add(point.scenario["id"], {})
		for key in point.terms:
			seen[key] = seen.get(key, 0) + 1
		var labels: Array = point.choices.keys()
		labels.sort()
		for label in labels:
			var choice: Dictionary = point.choices[label]
			if choice.p <= 0.0:
				continue
			var id = by_label.get(label)
			if id == null:
				id = choice_id(label)
				by_label[label] = id
				ids[id] = label
			choice_lines.append("%d,%d,%.5f,%.5f,%.4f,%d" % [point.id, id, choice.p, choice.peak, choice.worth, choice.rung])
	point_lines.append("")
	choice_lines.append("")
	return {"points": "\n".join(point_lines), "choices": "\n".join(choice_lines), "ids": ids, "coverage": coverage}


## Appends rows in point order. Returns "" or why it cannot.
func add(chunk: Dictionary) -> String:
	_points_file.store_string(chunk.points)
	_choices_file.store_string(chunk.choices)
	for scenario in chunk.coverage:
		var held: Dictionary = _coverage.get_or_add(scenario, {})
		for key in chunk.coverage[scenario]:
			held[key] = held.get(key, 0) + chunk.coverage[scenario][key]
	for id in chunk.ids:
		if _ids.get(id, chunk.ids[id]) != chunk.ids[id]:
			return "two choices share the id %d" % id
		_ids[id] = chunk.ids[id]
	return ""


## Closes the tables and writes the lookups and, from the map's kept points, the
## totals and the summary.
func finish() -> String:
	_points_file.close()
	_choices_file.close()
	var ids: Array = _ids.keys()
	ids.sort_custom(func(a, b): return _ids[a] < _ids[b])
	var outputs: Array = [
		["choice_ids.csv", ["choice_id,choice,act"] + ids.map(
			func(id): return "%d,%s,%s" % [id, _ids[id], _ids[id].get_slice(" ", 0)])],
		["rungs.csv", ["rung,name"] + range(Rules.RUNG_NAMES.size()).map(
			func(rung): return "%d,%s" % [rung, Rules.RUNG_NAMES[rung]])],
		["scenarios.csv", _scenarios()],
		["coverage.csv", _covered()],
	]
	if _map.keeps_points():
		outputs.append_array([["acts.csv", _acts()], ["summary.md", _summary()]])
	for output in outputs:
		var file := FileAccess.open(_directory.path_join(output[0]), FileAccess.WRITE)
		if file == null:
			return "cannot write %s" % output[0]
		file.store_string("\n".join(output[1]) + "\n")
		file.close()
	return ""


func _scenarios() -> Array:
	var baseline: Dictionary = _map.config["baseline"]
	return ["scenario,history,profile,weather,daylight,placements"] + _map.scenarios.map(func(scenario): return ",".join([
		scenario["id"], scenario["history"], scenario["profile"],
		scenario.get("weather", baseline["weather"]), scenario.get("daylight", baseline["daylight"]),
		" ".join(scenario.get("placements", _map.config.get("only_placements", []))),
	]))


## What each scenario offered; an empty term counts the act being offered at all.
func _covered() -> Array:
	var lines: Array = ["scenario,act,term,points"]
	for scenario in _map.scenarios:
		var held: Dictionary = _coverage.get(scenario["id"], {})
		var keys: Array = held.keys()
		keys.sort()
		for key in keys:
			lines.append("%s,%s,%s,%d" % [scenario["id"], key.get_slice("|", 0), key.get_slice("|", 1), held[key]])
	return lines


## The same label has the same id in every process and every run.
static func choice_id(label: String) -> int:
	return RunRandomState.murmur3_32(label.to_utf8_buffer(), 0)


func _point_line(point, axes: Array) -> String:
	var top := _top(point)
	var entropy := 0.0
	var open := 0
	for label in point.choices:
		var p: float = point.choices[label].p
		if p > 0.0:
			open += 1
			entropy -= p * log(p) / log(2.0)
	var row: Array = [point.id, point.scenario["id"], point.layer, point.varied, point.history["id"], point.profile, point.decision]
	for axis_id in axes:
		row.append(_text(point.values[axis_id]))
	var switches: Array = point.switch_to.keys()
	switches.sort()
	row.append_array([
		"%.3f" % point.focus, "%.3f" % point.reach, top, "%.4f" % point.choices[top].p, "%.3f" % entropy, open,
		"" if point.switch_share < 0.0 else "%.3f" % point.switch_share,
		"|".join(switches.map(func(to): return "%s x%d" % [to, point.switch_to[to]])),
	])
	return ",".join(row.map(func(cell): return str(cell)))


## choice -> totals over every point.
func _totals() -> Dictionary:
	var totals := {}
	for point in _map.points:
		var top := _top(point)
		for label in point.choices:
			if not totals.has(label):
				totals[label] = {"offered": 0, "open": 0, "top": 0, "dominant": 0, "max": 0.0, "peak": 0.0, "sum": 0.0, "excluded": {}}
			var total: Dictionary = totals[label]
			var choice: Dictionary = point.choices[label]
			total.offered += 1
			total.sum += choice.p
			total.max = maxf(total.max, choice.p)
			total.peak = maxf(total.peak, choice.peak)
			if choice.p > 0.0:
				total.open += 1
			if choice.excluded != "":
				total.excluded[choice.excluded] = total.excluded.get(choice.excluded, 0) + 1
			if label == top:
				total.top += 1
			if choice.p > DOMINANT:
				total.dominant += 1
	return totals


func _acts() -> Array:
	var totals := _totals()
	var labels: Array = totals.keys()
	labels.sort()
	var lines: Array = ["choice,points_offered,points_with_chance,points_top,points_above_80,max_p,max_window_p,mean_p_over_all_points,excluded_by"]
	for label in labels:
		var total: Dictionary = totals[label]
		var reasons: Array = total.excluded.keys()
		reasons.sort()
		lines.append("%s,%d,%d,%d,%d,%.4f,%.4f,%.5f,%s" % [
			label, total.offered, total.open, total.top, total.dominant, total.max, total.peak, total.sum / _map.points.size(),
			"|".join(reasons.map(func(reason): return "%s x%d" % [reason, total.excluded[reason]])),
		])
	return lines


func _summary() -> Array:
	var lines: Array = ["# Decision map: summary", ""]
	var by_layer := {}
	for point in _map.points:
		by_layer[point.layer] = by_layer.get(point.layer, 0) + 1
	lines.append("Points: %d (%s). Each point averages %d decision numbers. Seed %d." % [
		_map.points.size(), ", ".join(by_layer.keys().map(func(layer): return "%s %d" % [layer, by_layer[layer]])),
		int(_map.config["rotations"]), int(_map.config["seed"]),
	])
	lines.append("Histories: %s. Profiles: %s." % [
		", ".join(_map.config["histories"].map(func(history): return history["id"])), ", ".join(_map.config["profiles"]),
	])
	lines.append("A choice's p is its mean over those decision numbers, which move the candidate sources' caps over different subjects; its window p is its chance in one of them.")
	_sweeps(lines)
	_never(lines)
	_dominance(lines)
	_profiles(lines)
	_busy(lines)
	return lines


## Flip points and sensitivity, from the one-at-a-time sweeps.
func _sweeps(lines: Array) -> void:
	var series := {}  # [axis, history, profile] -> points in value order
	for point in _map.points:
		if point.layer != "sweep":
			continue
		var key := "%s\t%s\t%s\t%s" % [point.varied, point.history["id"], point.profile, point.scenario["id"]]
		if not series.has(key):
			series[key] = []
		series[key].append(point)
	var effect := {}  # axis -> [largest distance from the first value, series with any change, series, top flips]
	var flips := {}  # axis -> history -> sequence text -> profiles
	for key in series:
		var parts: PackedStringArray = key.split("\t")
		var axis := parts[0]
		if not effect.has(axis):
			effect[axis] = [0.0, 0, 0, 0]
			flips[axis] = {}
		var largest := 0.0
		var sequence: Array = []
		var last := ""
		for point in series[key]:
			largest = maxf(largest, _distance(series[key][0], point))
			var top := _top(point)
			if top != last:
				sequence.append("%s: %s (%.2f)" % [_text(point.values[axis]), top, point.choices[top].p])
				if last != "":
					effect[axis][3] += 1
				last = top
		effect[axis][0] = maxf(effect[axis][0], largest)
		effect[axis][2] += 1
		if largest > SAME:
			effect[axis][1] += 1
		var text := " -> ".join(sequence)
		if not flips[axis].has(parts[1]):
			flips[axis][parts[1]] = {}
		if not flips[axis][parts[1]].has(text):
			flips[axis][parts[1]][text] = []
		flips[axis][parts[1]][text].append(parts[2])
	lines.append_array(["", "## Sensitivity (one variable at a time)", "",
		"Distance is the total variation between the distribution at a value and at the first value (0 = identical, 1 = disjoint).", "",
		"| variable | largest distance | series that change | top-choice flips |", "|---|---|---|---|"])
	var silent: Array = []
	for axis in _map.axis_ids():
		if not effect.has(axis):
			continue
		lines.append("| %s | %.3f | %d of %d | %d |" % [axis, effect[axis][0], effect[axis][1], effect[axis][2], effect[axis][3]])
		if effect[axis][1] == 0:
			silent.append(axis)
	lines.append_array(["", "Variables with no effect at all: %s." % ("none" if silent.is_empty() else ", ".join(silent))])
	lines.append_array(["", "## Flip points (top choice along each variable, only series with a flip)"])
	for axis in _map.axis_ids():
		if not effect.has(axis) or effect[axis][3] == 0:
			continue
		lines.append_array(["", "### %s" % axis])
		for history in flips[axis]:
			for text in flips[axis][history]:
				if text.contains(" -> "):
					lines.append("- %s, %s: %s" % [history, "/".join(flips[axis][history][text]), text])


func _never(lines: Array) -> void:
	var totals := _totals()
	var labels: Array = totals.keys()
	labels.sort()
	var closed: Array = labels.filter(func(label): return totals[label].open == 0)
	var rare: Array = labels.filter(func(label): return totals[label].open > 0 and totals[label].max < RARE)
	var untopped: Array = labels.filter(func(label): return totals[label].top == 0 and totals[label].max >= RARE)
	lines.append_array(["", "## Candidates that never win", "",
		"%d choices were offered. %d never had any chance, %d never reach %d%%, %d reach it but are never the most likely choice. Full table in acts.csv." % [
			labels.size(), closed.size(), rare.size(), int(RARE * 100), untopped.size()]])
	lines.append_array(["", "Never a chance, by act: %s." % _by_act(closed)])
	lines.append_array(["", "Never above 1%%, by act: %s." % _by_act(rare)])
	lines.append_array(["", "Never the top choice, by act: %s." % _by_act(untopped)])
	var offered := {}
	for label in labels:
		offered[label.get_slice(" ", 0)] = true
	var absent: Array = _map.states.content.action_definitions().map(func(action): return String(action.id.value)).filter(
		func(name): return not offered.has(name))
	absent.sort()
	lines.append_array(["", "Authored actions never offered in any state: %s." % _list(absent)])


func _dominance(lines: Array) -> void:
	var totals := _totals()
	var with_dominant := 0
	for point in _map.points:
		if point.choices[_top(point)].p > DOMINANT:
			with_dominant += 1
	lines.append_array(["", "## Choices above 80%", "",
		"%d of %d points (%.1f%%) have one choice above 80%%." % [
			with_dominant, _map.points.size(), 100.0 * with_dominant / _map.points.size()], "",
		"| choice | points above 80% | share of points | points as top |", "|---|---|---|---|"])
	var labels: Array = totals.keys().filter(func(label): return totals[label].dominant > 0)
	labels.sort_custom(func(a, b):
		if totals[a].dominant != totals[b].dominant:
			return totals[a].dominant > totals[b].dominant
		return a < b)
	for label in labels.slice(0, 15):
		lines.append("| %s | %d | %.1f%% | %d |" % [
			label, totals[label].dominant, 100.0 * totals[label].dominant / _map.points.size(), totals[label].top])
	var tops: Array = totals.keys()
	tops.sort_custom(func(a, b):
		if totals[a].sum != totals[b].sum:
			return totals[a].sum > totals[b].sum
		return a < b)
	lines.append_array(["", "## Mean share over all points", "", "| choice | mean p | points as top |", "|---|---|---|"])
	for label in tops.slice(0, 15):
		lines.append("| %s | %.3f | %d |" % [label, totals[label].sum / _map.points.size(), totals[label].top])


## The same state under each profile; a sweep of a trait overrides the profile's.
func _profiles(lines: Array) -> void:
	var same_state := {}  # state without profile -> profile -> point
	for point in _map.points:
		var axis_is_trait: bool = point.layer == "sweep" and _map.config["axes"].any(
			func(axis): return axis["id"] == point.varied and axis["kind"] == "trait")
		if axis_is_trait:
			continue
		var values: Array = _map.config["axes"].filter(func(axis): return axis["kind"] != "trait").map(
			func(axis): return _text(point.values[axis["id"]]))
		var place: Dictionary = point.scenario.duplicate()
		place.erase("id")
		place.erase("profile")
		var key := "%s|%s|%s|%s" % [point.layer, point.varied, var_to_str(place), "|".join(values)]
		if not same_state.has(key):
			same_state[key] = {}
		same_state[key][String(point.profile)] = point
	var profiles: Array = _map.config["profiles"]
	lines.append_array(["", "## Differences between profiles (same state)", "",
		"| profiles | states | mean distance | states with another top choice |", "|---|---|---|---|"])
	for first in range(profiles.size()):
		for second in range(first + 1, profiles.size()):
			var total := 0.0
			var states := 0
			var other := 0
			for key in same_state:
				var held: Dictionary = same_state[key]
				if held.has(profiles[first]) and held.has(profiles[second]):
					states += 1
					total += _distance(held[profiles[first]], held[profiles[second]])
					if _top(held[profiles[first]]) != _top(held[profiles[second]]):
						other += 1
			if states > 0:
				lines.append("| %s / %s | %d | %.3f | %d |" % [profiles[first], profiles[second], states, total / states, other])
	var share := {}  # choice -> profile -> sum
	var counted := {}
	for key in same_state:
		for profile in same_state[key]:
			counted[profile] = counted.get(profile, 0) + 1
			for label in same_state[key][profile].choices:
				if not share.has(label):
					share[label] = {}
				share[label][profile] = share[label].get(profile, 0.0) + same_state[key][profile].choices[label].p
	var spread := func(label) -> float:
		var means: Array = profiles.map(func(profile): return share[label].get(profile, 0.0) / maxi(1, counted.get(profile, 0)))
		return means.max() - means.min()
	var labels: Array = share.keys()
	labels.sort_custom(func(a, b):
		var left: float = spread.call(a)
		var right: float = spread.call(b)
		if left != right:
			return left > right
		return a < b)
	lines.append_array(["", "Choices whose mean share differs most between profiles:", "",
		"| choice | %s |" % " | ".join(profiles), "|---|%s" % "---|".repeat(profiles.size())])
	for label in labels.slice(0, 10):
		lines.append("| %s | %s |" % [label, " | ".join(profiles.map(
			func(profile): return "%.3f" % (share[label].get(profile, 0.0) / maxi(1, counted.get(profile, 0)))))])


func _busy(lines: Array) -> void:
	var asked := 0
	var switched := 0.0
	var targets := {}
	for point in _map.points:
		if point.switch_share < 0.0:
			continue
		asked += 1
		switched += point.switch_share
		for to in point.switch_to:
			targets[to] = targets.get(to, 0) + point.switch_to[to]
	if asked == 0:
		return
	var labels: Array = targets.keys()
	labels.sort_custom(func(a, b):
		if targets[a] != targets[b]:
			return targets[a] > targets[b]
		return a < b)
	lines.append_array(["", "## Busy: would this interrupt \"%s\"?" % _map.config["busy_act"], "",
		"Asked at %d points (progress 0). Switches in %.1f%% of them. Most frequent targets (counted per decision number): %s." % [
			asked, 100.0 * switched / asked, _list(labels.slice(0, 10).map(func(to): return "%s x%d" % [to, targets[to]]))]])


## The most likely choice; a tie keeps the first label.
func _top(point) -> String:
	var best := ""
	var labels: Array = point.choices.keys()
	labels.sort()
	for label in labels:
		if best == "" or point.choices[label].p > point.choices[best].p:
			best = label
	return best


## Total variation between two points' distributions.
func _distance(a, b) -> float:
	var total := 0.0
	for label in a.choices:
		total += absf(a.choices[label].p - (b.choices[label].p if b.choices.has(label) else 0.0))
	for label in b.choices:
		if not a.choices.has(label):
			total += b.choices[label].p
	return total * 0.5


## "act (first participants, …)" per act.
static func _by_act(labels: Array) -> String:
	var acts := {}
	for label in labels:
		var act: String = label.get_slice(" ", 0)
		if not acts.has(act):
			acts[act] = []
		acts[act].append(label.substr(act.length() + 1))
	return _list(acts.keys().map(func(act):
		var on: Array = acts[act]
		if on == [""]:
			return act
		return "%s x%d (%s%s)" % [act, on.size(), "; ".join(on.slice(0, 4)), "; ..." if on.size() > 4 else ""]))


static func _text(value) -> String:
	if value is float:
		return "%.2f" % value
	return str(value)


static func _list(items: Array) -> String:
	return "none" if items.is_empty() else ", ".join(items)
