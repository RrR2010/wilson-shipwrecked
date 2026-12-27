class_name StatsReport
extends RefCounted

## The statistics in the reader's words, as blocks: one list drives both the panel and
## the text that is copied or saved, so the two never tell different things.
##
## Blocks:
##   {kind: "tiles", items: [[label, value]]}
##   {kind: "bars", title, rows: [[label, value, share 0..1, colour]]}
##   {kind: "lines", title, lines: [String]}
##   {kind: "chart", title, series: [[id, label, colour]], points: RunStats.series}
##
## Example: print(StatsReport.text(stats, words, "explorer, seed 1"))

const TABS: Array[String] = ["summary", "rhythm", "activities", "actions", "places", "needs", "works", "events"]
## Rows of the needs table in the text, however long the run.
const SPANS := 12
## Lines of the timeline in the text, so that it can still be pasted in a chat.
const TEXT_LINES := 60


## Seconds as "1 h 05 min", "3 min 20 s" or "45 s".
static func span(seconds: float) -> String:
	var total := int(seconds)
	if total == 0 and seconds > 0.0:
		return "<1 s"
	if total >= 3600:
		return "%d h %02d min" % [total / 3600, total / 60 % 60]
	if total >= 60:
		return "%d min %02d s" % [total / 60, total % 60]
	return "%d s" % total


static func clock(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d:%02d" % [total / 3600, total / 60 % 60, total % 60]


static func colour(stats, id: String) -> Color:
	# An id may have its own colour, or its family's ("moment:look" takes "moment").
	var colours: Dictionary = stats.config.get("colours", {})
	var found = colours.get(id, colours.get(id.get_slice(":", 0)))
	return Color(found) if found != null else Color.from_hsv(fposmod(id.hash() / 997.0, 1.0), 0.55, 0.65)


## The blocks of one of TABS.
static func blocks(stats, words, tab: String) -> Array:
	match tab:
		"summary":
			return _summary(stats, words)
		"rhythm":
			return _rhythm(stats, words)
		"activities":
			return [_bars(words, "time_by_activity", _activity_rows(stats, words))]
		"actions":
			return _actions(stats, words)
		"places":
			return _places(stats, words)
		"needs":
			return _needs(stats, words)
		"works":
			return _works(stats, words)
	return _events(stats, words)


## Everything, as text to paste in a chat.
static func text(stats, words, header: String = "") -> String:
	var out: Array[String] = ["# %s" % words.of("stats", "title"), header]
	for tab in TABS:
		out.append("\n## %s" % words.of("stats", "tab_" + tab))
		for block in blocks(stats, words, tab):
			if block.has("title"):
				out.append("### %s" % block.title)
			match block.kind:
				"tiles":
					out.append_array(block.items.map(func(item): return "- %s: %s" % [item[0], item[1]]))
				"bars":
					out.append_array(block.rows.map(func(row): return "- %s: %s" % [row[0], row[1]]))
				"lines":
					out.append_array(block.lines.slice(0, TEXT_LINES).map(func(line): return "- %s" % line))
					if block.lines.size() > TEXT_LINES:
						out.append(words.of("stats", "left_out").format({"count": block.lines.size() - TEXT_LINES}))
				"chart":
					out.append_array(_table(block))
	return "\n".join(out) + "\n"


## The chart as a table of mean values over equal spans of time.
static func _table(block: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var points: Array = block.points
	if points.is_empty():
		return out
	out.append(" | ".join(["t"] + block.series.map(func(item): return item[1])))
	var size := maxi(1, ceili(points.size() / float(SPANS)))
	for first in range(0, points.size(), size):
		var group := points.slice(first, first + size)
		var cells: Array = [clock(group[0][0])]
		for item in block.series:
			var sum := 0.0
			for point in group:
				sum += point[1].get(item[0], 0.0)
			cells.append("%d%%" % roundi(100.0 * sum / group.size()))
		out.append(" | ".join(cells))
	return out


static func _summary(stats, words) -> Array:
	var total: float = maxf(stats.seconds, 0.001)
	var acts := 0
	for act in stats.actions:
		for result in stats.actions[act]:
			acts += stats.actions[act][result] if result != "interrupted" else 0
	var reacting := 0.0
	for key in stats.activity:
		reacting += stats.activity[key] if key.begins_with("moment:") else 0.0
	var built: int = stats.works.values().filter(func(work): return work.completed > 0).size()
	var tiles := [
		["observed", span(stats.seconds)],
		["idle", "%d%%" % roundi(100.0 * stats.activity.get("idle", 0.0) / total)],
		["reacting", "%d%%" % roundi(100.0 * reacting / total)],
		["walking", "%d%%" % roundi(100.0 * stats.activity.get("walk", 0.0) / total)],
		["acts_done", str(acts)],
		["places_seen", str(stats.places.size())],
		["works_count", "%d / %d" % [stats.works.size(), built]],
		["thefts", str(_total(stats.thefts))],
		["blows", str(_total(stats.blows))],
	]
	return [
		{"kind": "tiles", "items": tiles.map(func(tile): return [words.of("stats", tile[0]), tile[1]])},
		_bars(words, "top_activities", _activity_rows(stats, words).slice(0, 5)),
	]


static func _activity_rows(stats, words) -> Array:
	var total: float = maxf(stats.seconds, 0.001)
	return _sorted(stats.activity).map(func(key):
		var name := _activity_name(words, key)
		var share: float = stats.activity[key] / total
		return [name, "%s (%d%%)" % [span(stats.activity[key]), roundi(share * 100.0)], share, colour(stats, key)])


static func _activity_name(words, key: String) -> String:
	var id: String = key.get_slice(":", 1)
	if key.begins_with("act:"):
		return words.of("acts", id)
	if key.begins_with("moment:"):
		return "%s: %s" % [words.of("stats", "reaction"), words.of("moments", id)]
	return words.of("stats", "activity_" + key)


## The measures of RunRhythm, with the targets of the design beside their names.
static func _rhythm(stats, words) -> Array:
	var rhythm = stats.rhythm
	var quiet: Dictionary = rhythm.quiet_stretches()
	var rules: Dictionary = rhythm.rules
	var targets := {
		"walk": roundi(100.0 * rules.get("walk_target", 0.35)), "long": int(rules.get("long_walk_seconds", 15)),
		"hole": int(rules.get("hole_seconds", 40)), "over": int(rules.get("long_hole_seconds", 60)),
		"repeat": roundi(100.0 * rules.get("repeat_target", 0.03)),
	}
	# 1. The five numbers on top.
	var tiles := [
		["walking_awake", "%d%%" % roundi(100.0 * rhythm.walking_share())],
		["little_walks", words.of("stats", "of_total").format({"part": rhythm.little_walks, "total": rhythm.long_walks})],
		["quiet_holes", words.of("stats", "holes_value").format({"holes": quiet.holes, "long": quiet.long}.merged(targets))],
		["repeat_share", "%d%%" % roundi(100.0 * rhythm.repeats / maxf(rhythm.acts, 1.0))],
		["on_screen", words.of("stats", "of_total").format({"part": rhythm.shown.size(), "total": rhythm.felt.size()})],
	]
	# 2. What is behind them: feelings (the bar is the share seen), walks, stretches and streaks.
	var seen: Array = _sorted(rhythm.felt).map(func(emotion):
		var times: int = rhythm.shown.get(emotion, 0)
		return [_capital(words.of("emotions", emotion)), words.of("stats", "of_total").format({"part": times, "total": rhythm.felt[emotion]}),
			times / float(rhythm.felt[emotion]), colour(stats, emotion)])
	var walks: Array = rhythm.worst_walks.map(func(walk):
		var why: String = "" if walk[2] == "" else ", " + words.purpose(walk[2]).to_lower()
		return "%s  %s%s" % [clock(walk[1]), span(walk[0]), why])
	var stretches: Array = quiet.top.map(func(stretch):
		return "%s  %s, %s" % [clock(stretch[1]), span(stretch[0]), _activity_name(words, stretch[2]).to_lower()])
	var again: Array = []
	if rhythm.repeats > 0:
		again.append(words.of("stats", "repeat_line").format({"repeats": rhythm.repeats, "acts": rhythm.acts, "thirds": rhythm.thirds, "stale": rhythm.stale}))
		again.append_array(_sorted(rhythm.streaks).map(func(act):
			return words.of("stats", "streak_line").format({"act": words.of("acts", act), "times": rhythm.streaks[act]})))
	return [
		{"kind": "tiles", "items": tiles.map(func(tile): return [words.of("stats", tile[0]).format(targets), tile[1]])},
		_bars(words, "screen_title", seen), _lines(words, "little_title", walks, targets),
		_lines(words, "quiet_title", stretches), _lines(words, "repeat_title", again),
	]


static func _actions(stats, words) -> Array:
	# 1. One row per act, the most done first, with each result beside it.
	var totals := {}
	for act in stats.actions:
		totals[act] = _total(stats.actions[act])
	var most: float = 1.0 if totals.is_empty() else float(totals.values().max())
	var rows: Array = _sorted(totals).map(func(act):
		var results: Array = _sorted(stats.actions[act]).map(func(result): return "%s %d" % [words.of("results", result), stats.actions[act][result]])
		return [words.of("acts", act), "%d  (%s)" % [totals[act], ", ".join(results)], totals[act] / most, colour(stats, "act:" + act)])
	return [_bars(words, "acts_and_results", rows)]


static func _places(stats, words) -> Array:
	var total: float = maxf(stats.seconds, 0.001)
	var times := {}
	for id in stats.places:
		times[id] = stats.places[id].seconds
	var rows: Array = _sorted(times).map(func(id):
		var held: Dictionary = stats.places[id]
		var value := "%s (%d%%), %s %d" % [span(held.seconds), roundi(100.0 * held.seconds / total), words.of("stats", "visits"), held.visits]
		return [words.of("places", id), value, held.seconds / total, colour(stats, id)])
	return [_bars(words, "time_by_place", rows)]


static func _needs(stats, words) -> Array:
	var total: float = maxf(stats.seconds, 0.001)
	var series: Array = []
	var rows: Array = []
	for id in stats.needs:
		var held: Dictionary = stats.needs[id]
		var name: String = _capital(words.of("needs", id))
		series.append([id, name, colour(stats, id)])
		var value: String = words.of("stats", "need_line").format({
			"now": roundi(held.now * 100.0), "mean": roundi(100.0 * held.sum / total),
			"max": roundi(held.max * 100.0), "high": roundi(100.0 * held.high / total),
		})
		rows.append([name, value, held.sum / total, colour(stats, id)])
	return [
		{"kind": "chart", "title": words.of("stats", "needs_over_time"), "series": series, "points": stats.series},
		_bars(words, "needs_total", rows),
	]


static func _works(stats, words) -> Array:
	var lines: Array = stats.works.keys().map(func(id):
		var work: Dictionary = stats.works[id]
		return words.of("stats", "work_line").format({
			"name": _capital(words.of("works", String(id).get_slice("~", 0))), "state": words.of("work_states", work.state), "parts": work.parts,
			"start": clock(work.started), "done": work.completed, "left": work.abandoned,
		}))
	return [_lines(words, "works_title", lines)]


static func _events(stats, words) -> Array:
	# 1. Emotions, then thefts and blows, then the timeline with the newest first.
	var total: float = maxf(stats.seconds, 0.001)
	var times := {}
	for emotion in stats.feelings:
		times[emotion] = stats.feelings[emotion].seconds
	var emotions: Array = _sorted(times).map(func(emotion):
		var held: Dictionary = stats.feelings[emotion]
		var value: String = words.of("stats", "feeling_line").format({"times": held.times, "span": span(held.seconds), "peak": roundi(held.peak * 100.0)})
		return [_capital(words.of("emotions", emotion)), value, held.seconds / total, colour(stats, emotion)])
	var suffered: Array = []
	for key in _sorted(stats.thefts):
		var from: String = key.get_slice("|", 1)
		suffered.append("%s %s%s: %d" % [_capital(_thing(words, key.get_slice("|", 0))), words.of("stats", "stole"),
			"" if from == "" else " " + words.of("stats", "from_" + from), stats.thefts[key]])
	for kind in _sorted(stats.blows):
		suffered.append("%s %s: %d" % [words.of("stats", "blow_from"), _thing(words, kind), stats.blows[kind]])
	for event in _sorted(stats.given):
		suffered.append("%s (%s): %d" % [words.of("stats", "gave"), words.of("results", event), stats.given[event]])
	if stats.health_lost > 0.0:
		suffered.append("%s: %d%%" % [words.of("stats", "health_lost"), roundi(stats.health_lost * 100.0)])
	var told: Array = stats.log.map(func(entry): return "%s  %s" % [clock(entry[0]), _entry(words, entry[1], entry[2])])
	told.reverse()
	return [_bars(words, "feelings_title", emotions), _lines(words, "harm_title", suffered), _lines(words, "timeline_title", told)]


## One line of the timeline, without its time.
static func _entry(words, kind: String, data: Dictionary) -> String:
	match kind:
		"theft":
			var from: String = "" if data.from == "" else " (%s)" % words.of("stats", "from_" + data.from)
			return "%s %s %s%s" % [_capital(_thing(words, data.by)), words.of("stats", "stole"), _thing(words, data.target), from]
		"blow":
			return "%s %s" % [words.of("stats", "blow_from"), _thing(words, data.source)]
		"event":
			var by: String = "" if data.mine or data.by == "" else _capital(_thing(words, data.by)) + ": "
			var about: String = "" if data.target in ["", "wilson"] else " (%s)" % _thing(words, data.target)
			return by + _capital(words.of("results", data.event)) + about
		"work":
			return "%s %s: %s" % [words.of("stats", "work"), words.of("works", String(data.work).get_slice("~", 0)), words.of("work_states", data.state)]
		"place":
			return "%s %s" % [words.of("stats", "discovered"), words.of("places", data.place)]
		"feeling":
			# `about` is a kind of thing or an act; the key of one individual has no name here.
			var about := ""
			for family in ["things", "acts"]:
				if words.has(family, data.about):
					about = " (%s)" % words.of(family, data.about)
					break
			return "%s %s%s" % [words.of("stats", "felt"), words.of("emotions", data.emotion), about]
	return "%s: %s" % [words.of("stats", "weather"), words.of("weather", data.weather)]


## A thing's name. Pieces made while the run goes have no name of their own.
static func _thing(words, kind: String) -> String:
	if kind == "":
		return words.of("stats", "something")
	if kind.begins_with("shard_of_"):
		return words.of("stats", "shard")
	return words.of("things", kind)


## Only the first letter: String.capitalize() would raise every word.
static func _capital(value: String) -> String:
	return value.left(1).to_upper() + value.substr(1)


static func _bars(words, title: String, rows: Array) -> Dictionary:
	if rows.is_empty():
		return _lines(words, title, [])
	return {"kind": "bars", "title": words.of("stats", title), "rows": rows}


static func _lines(words, title: String, lines: Array, values: Dictionary = {}) -> Dictionary:
	return {"kind": "lines", "title": words.of("stats", title).format(values), "lines": lines if not lines.is_empty() else [words.of("stats", "nothing_yet")]}


static func _total(counts: Dictionary) -> int:
	var sum := 0
	for key in counts:
		sum += counts[key]
	return sum


## Keys by value, the greatest first; equal values by key, so rows do not swap places.
static func _sorted(values: Dictionary) -> Array:
	var keys := values.keys()
	keys.sort_custom(func(a, b): return a < b if values[a] is Dictionary or values[a] == values[b] else values[a] > values[b])
	return keys
