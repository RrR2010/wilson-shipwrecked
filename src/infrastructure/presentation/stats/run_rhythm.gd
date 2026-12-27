class_name RunRhythm
extends RefCounted

## The rhythm of a life, for the statistics panel: walking while awake, long walks for
## little, stretches with no reaction, the same act on the same thing in a row and
## which feelings reached the screen (section 12.1 of the interaction rules design).
## RunStats feeds it the samples of StatsProbe; thresholds are the "rules" of
## rhythm.json, beside this file. Plain data, bounded however long the run goes.
##
## Example:
##   var rhythm := RunRhythm.new(config.rhythm, look)  # look: faces and face_from
##   rhythm.add(sample, 0.5)
##   print(rhythm.walking_share(), rhythm.quiet_stretches())

const WilsonCues = preload("res://src/infrastructure/presentation/wilson/wilson_cues.gd")
## Walks and stretches kept to be listed.
const TOP := 5

var rules: Dictionary
var look: Dictionary
var awake := 0.0
var walked := 0.0  # seconds walking while awake
var long_walks := 0
var little_walks := 0
var worst_walks: Array = []  # [seconds, start, purpose]
var holes := 0
var long_holes := 0
var quietest: Array = []  # [seconds, start, activity most of the stretch]
var acts := 0
var repeats := 0  # acts equal to the one before, on the same thing
var thirds := 0  # streaks that reached three
var stale := 0  # third time or later with a result the streak had already given
var streaks: Dictionary = {}  # act -> longest streak of two or more
var felt: Dictionary = {}  # emotion -> times it was felt
var shown: Dictionary = {}  # emotion -> of those, times it reached the screen
var _walk: Dictionary = {}
var _quiet: Dictionary = {}
var _episode: Dictionary = {}  # emotion felt now -> whether it was on screen
var _affect: Dictionary = {}
var _visited: Dictionary = {}
var _balloon := ""
var _execution := ""
var _key := ""
var _streak := 0
var _results: Dictionary = {}


func _init(p_rules: Dictionary = {}, p_look: Dictionary = {}) -> void:
	rules = p_rules
	look = p_look


## `elapsed` is the simulated time since the sample before.
func add(sample: Dictionary, elapsed: float) -> void:
	# Sleep is not waking time, so it is left out of the walking share.
	var asleep: bool = _act_in(sample.activity, "asleep_acts")
	if not asleep:
		awake += elapsed
		walked += elapsed if sample.activity == "walk" else 0.0
	_add_walk(sample, elapsed)
	_add_quiet(sample, elapsed, asleep)
	_add_acts(sample)
	_add_screen(sample)
	_affect = sample.affect.duplicate()


## Share of the waking time spent walking, 0..1.
func walking_share() -> float:
	return walked / maxf(awake, 0.001)


## {holes, long, top}, counting the stretch still under way.
func quiet_stretches() -> Dictionary:
	var result := {"holes": holes, "long": long_holes, "top": quietest.duplicate()}
	_count_stretch(result)
	return result


## A walk is worth its length for a pressing body need, a work, a threat or a new place.
func _add_walk(sample: Dictionary, elapsed: float) -> void:
	var new_place: bool = not _visited.has(sample.place)
	_visited[sample.place] = true
	# 1. While walking: the reasons are taken as he sets out, threat and discovery as he goes.
	if sample.activity == "walk":
		if _walk.is_empty():
			var purpose: String = sample.get("purpose", "")
			var pressed: bool = rules.get("body_needs", []).any(func(need): return sample.needs.get(StringName(need), 0.0) >= rules.get("body_need", 0.45))
			_walk = {"start": sample.seconds - elapsed, "seconds": 0.0, "purpose": purpose, "worthy": pressed or purpose == "build"}
		_walk.seconds += elapsed
		_walk.worthy = _walk.worthy or new_place or sample.get("hurried", false)
		return
	# 2. On arrival: only long walks count.
	if not _walk.is_empty() and _walk.seconds >= rules.get("long_walk_seconds", 15.0):
		long_walks += 1
		if not (_walk.worthy or new_place):
			little_walks += 1
			_keep(worst_walks, [_walk.seconds, _walk.start, _walk.purpose])
	_walk = {}


## A reaction is a moment, a feeling that rises, a new balloon of feeling or memory, or
## a deliberate look; sleep ends a stretch too.
func _add_quiet(sample: Dictionary, elapsed: float, asleep: bool) -> void:
	var balloon: Dictionary = sample.get("balloon", {})
	var id: String = balloon.get("id", "")
	var told: bool = id != _balloon and balloon.get("mode", "") in ["feeling", "remembering"]
	_balloon = id
	var moment: String = sample.get("moment", "")
	var rose: bool = sample.affect.keys().any(func(emotion): return sample.affect[emotion] > _affect.get(emotion, 0.0) + rules.get("rise", 0.1))
	var reacted: bool = told or rose or (moment != "" and not moment in rules.get("plain_moments", [])) or _act_in(sample.activity, "looking_acts")
	# 1. A reaction or sleep closes the stretch.
	if reacted or asleep:
		var total := {"holes": holes, "long": long_holes, "top": quietest}
		_count_stretch(total)
		holes = total.holes
		long_holes = total.long
		_quiet = {}
		return
	# 2. Else it grows, noting what he spends it on.
	if _quiet.is_empty():
		_quiet = {"start": sample.seconds - elapsed, "seconds": 0.0, "by": {}}
	_quiet.seconds += elapsed
	_quiet.by[sample.activity] = _quiet.by.get(sample.activity, 0.0) + elapsed


## Adds the current stretch to {holes, long, top}, if it is long enough to be a hole.
func _count_stretch(into: Dictionary) -> void:
	if _quiet.is_empty() or _quiet.seconds < rules.get("hole_seconds", 40.0):
		return
	into.holes += 1
	into.long += 1 if _quiet.seconds > rules.get("long_hole_seconds", 60.0) else 0
	var by: Dictionary = _quiet.by
	var main: String = by.keys().reduce(func(best, key): return key if by[key] > by[best] else best)
	_keep(into.top, [_quiet.seconds, _quiet.start, main])


## Outcomes come first: they close the act before the one now running.
func _add_acts(sample: Dictionary) -> void:
	for item in sample.outcomes + [sample.running]:
		# Acts that never started carry no target and are left out.
		if not item.has("target"):
			continue
		if item.id != _execution:
			_execution = item.id
			_begin(item.act, "%s|%s" % [item.act, item.target])
		var result: String = item.get("result", "")
		if result != "":
			stale += 1 if _streak >= 3 and _results.has(result) else 0
			_results[result] = true


## `key` is act and target. Eating, drinking or sitting on and on is one activity.
func _begin(act: String, key: String) -> void:
	if key == _key and act in rules.get("one_activity_acts", []):
		return
	acts += 1
	if key != _key:
		_key = key
		_streak = 1
		_results = {}
		return
	repeats += 1
	_streak += 1
	thirds += 1 if _streak == 3 else 0
	streaks[act] = maxi(streaks.get(act, 0), _streak)


## The screen shows a feeling on his face (as WilsonCues picks it) or in the balloon.
## Each feeling counts once while it lasts.
func _add_screen(sample: Dictionary) -> void:
	var moment: String = sample.activity.get_slice(":", 1) if sample.activity.begins_with("moment:") else ""
	var seen: Array = [sample.get("balloon", {}).get("emotion", "")]
	# The figure hands back the very entry of the file it shows: that names the feeling.
	var face = WilsonCues.new(look).face({"affect": sample.affect}, moment) if look.has("faces") and not sample.affect.is_empty() else null
	for emotion in sample.affect:
		if face != null and is_same(look.faces.get(emotion), face):
			seen.append(emotion)
		if not _episode.has(emotion):
			_episode[emotion] = false
			felt[emotion] = felt.get(emotion, 0) + 1
		if not _episode[emotion] and emotion in seen:
			_episode[emotion] = true
			shown[emotion] = shown.get(emotion, 0) + 1
	for emotion in _episode.keys():
		if not sample.affect.has(emotion):
			_episode.erase(emotion)


## Whether the activity is one of the acts in the rule `list`.
func _act_in(activity: String, list: String) -> bool:
	return activity.begins_with("act:") and activity.get_slice(":", 1) in rules.get(list, [])


## Keeps the TOP longest rows of [seconds, ...].
static func _keep(rows: Array, row: Array) -> void:
	rows.append(row)
	rows.sort_custom(func(a, b): return a[0] > b[0])
	if rows.size() > TOP:
		rows.resize(TOP)
