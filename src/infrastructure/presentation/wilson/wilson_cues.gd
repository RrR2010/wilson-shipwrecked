class_name WilsonCues
extends RefCounted

## What the figure should show, worked out from the views of a run and the look file
## (content/wilson_look.json). Plain data in and out; it decides nothing about what
## happens, and no act is named here.

const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const STEP := preload("res://src/infrastructure/runtime/autonomous_run.gd").STEP_SECONDS

var look: Dictionary


func _init(p_look: Dictionary) -> void:
	look = p_look


## {"neutral", "happy", "low"} weights that sum to 1, from the feelings and the needs.
func mood(view: Dictionary) -> Dictionary:
	var rules: Dictionary = look["mood"]
	var full := float(rules["full_at"])
	var happy := 0.0
	var low := 0.0
	var affect: Dictionary = view.get("affect", {})
	for emotion in affect:
		happy = maxf(happy, affect[emotion] * float(rules["happy"].get(emotion, 0.0)))
		low = maxf(low, affect[emotion] * float(rules["low"].get(emotion, 0.0)))
	happy = clampf(happy / full, 0.0, 1.0)
	low = clampf(low / full, 0.0, 1.0)
	var needs: Dictionary = view.get("needs", {})
	for need in needs:
		var from := float(rules["low_needs"].get(String(need), 2.0))
		if from < 1.0:
			low = maxf(low, clampf((needs[need] - from) / (1.0 - from), 0.0, 1.0))
	happy *= 1.0 - low
	return {"neutral": 1.0 - happy - low, "happy": happy, "low": low}


## Whether he should look hurried: what the simulation says he is.
func urgent(view: Dictionary) -> bool:
	return view.get("hurried", false)


func carrying(view: Dictionary) -> bool:
	for thing in view.get("things", {}).values():
		if thing.shows == RunView.HAND:
			return true
	return false


## The act shown now and the seconds of it gone by, or an empty one. `standing` is the
## view shown, `next` the one drawn towards, `shown` the seconds of the way between.
static func act_at(standing: Dictionary, next: Dictionary, shown: float) -> Dictionary:
	var doing: Dictionary = standing.get("doing", {})
	if not doing.is_empty():
		var gone := 0.0 if is_same(standing, next) else shown
		return _timed(doing, doing.get("elapsed", 0.0) + gone)
	doing = next.get("doing", {})
	if not doing.is_empty():
		# Under way at the end of this step: it began within it.
		var began: float = doing.get("elapsed", 0.0) - STEP
		if began + shown >= 0.0:
			return _timed(doing, began + shown)
	return {}


static func _timed(doing: Dictionary, elapsed: float) -> Dictionary:
	var result := doing.duplicate()
	result["elapsed"] = minf(elapsed, doing.get("duration", INF))
	return result


## How an act shows: its entry in the file, or the one for acts the file does not know.
func of_act(act: String) -> Dictionary:
	return look["acts"].get(act, look["unmapped_act"])


## One of the variations of a clip, which last as long and touch at the same moment;
## `turn` counts the times it is played.
func varied(clip: String, turn: int) -> String:
	var others: Array = look.get("variations", {}).get(clip, [])
	var chosen: int = posmod(hash([clip, turn]), others.size() + 1)
	return clip if chosen == 0 else others[chosen - 1]


## [clip, seconds into it, times it went round] of an entry after `elapsed` seconds. A clip with a contact
## time, given the act's `duration` and `commit` share, is played so that the contact
## falls on the commit. `lengths` is clip -> seconds.
static func clip_at(entry: Dictionary, lengths: Dictionary, elapsed: float, duration := 0.0, commit := 0.0) -> Array:
	# Getting up: the clips that took him down, each played back, in the order given.
	if entry.get("reverse", false):
		var clips: Array = entry.get("chain", [entry.get("clip")])
		var into := elapsed
		for name in clips:
			if into < lengths[name]:
				return [name, lengths[name] - into, 0]
			into -= lengths[name]
		return [clips[-1], 0.0, 0]
	if entry.has("chain"):
		var chain: Array = entry["chain"]
		var left := elapsed
		for index in chain.size() - 1:
			if left < lengths[chain[index]]:
				return [chain[index], left, 0]
			left -= lengths[chain[index]]
		return [chain[-1], fposmod(left, lengths[chain[-1]]), int(left / lengths[chain[-1]])]
	var clip: String = entry["clip"]
	var length: float = lengths[clip]
	if entry.get("cycle", false):
		return [clip, fposmod(elapsed, length), int(elapsed / length)]
	if duration <= 0.0:
		return [clip, minf(elapsed, length), 0]
	var contact := float(entry.get("contact", 0.0))
	var at := duration * commit
	if contact <= 0.0 or at <= 0.0 or at >= duration:
		return [clip, clampf(elapsed / duration, 0.0, 1.0) * length, 0]
	if elapsed <= at:
		return [clip, elapsed / at * contact, 0]
	return [clip, contact + clampf((elapsed - at) / (duration - at), 0.0, 1.0) * (length - contact), 0]


## {shape key or brow value: amount}. The first that applies wins:
## the face of the clip playing (asleep), the moment's feeling, an overwhelming feeling,
## the face named by the act, pose or event `entry`, the strongest feeling over the
## threshold, a pressing need, and at last the mood.
func face(view: Dictionary, moment: String, entry: Dictionary = {}, clip: String = "") -> Dictionary:
	var faces: Dictionary = look["faces"]
	var held: String = look.get("clip_faces", {}).get(clip, "")
	if faces.has(held):
		return faces[held]
	var affect: Dictionary = view.get("affect", {})
	if faces.has(moment):
		return _graded(moment, affect.get(moment, -1.0))
	var strongest := float(look["face_from"])
	var found := ""
	for emotion in affect:
		if faces.has(emotion) and affect[emotion] > strongest:
			strongest = affect[emotion]
			found = emotion
	if found != "" and strongest >= float(look["grades"]["strong_from"]):
		return _graded(found, strongest)
	if faces.has(entry.get("face", "")):
		return faces[entry["face"]]
	if found != "":
		return _graded(found, strongest)
	var needs: Dictionary = view.get("needs", {})
	for need in needs:
		var rule: Dictionary = look.get("need_faces", {}).get(String(need), {})
		if not rule.is_empty() and needs[need] >= float(rule["from"]):
			return faces[rule["face"]]
	var weights := mood(view)
	var result := {}
	for name in weights:
		for key in faces[name]:
			result[key] = result.get(key, 0.0) + faces[name][key] * weights[name]
	return result


## The soft, plain or strong face of a feeling, by its amount (negative: unknown).
func _graded(name: String, amount: float) -> Dictionary:
	var faces: Dictionary = look["faces"]
	var grades: Dictionary = look["grades"]
	var grade := ""
	if amount >= float(grades["strong_from"]):
		grade = "_strong"
	elif amount >= 0.0 and amount < float(grades["soft_below"]):
		grade = "_soft"
	return faces.get(name + grade, faces[name])


## A passing face (a wink) for this instant of standing about in a mood, or empty.
## A feeling worth showing keeps its place: a great one while happy, any one otherwise.
func flourish(view: Dictionary, mood_name: String, clock: float) -> Dictionary:
	var limit := float(look["grades"]["strong_from"] if mood_name == "happy" else look["face_from"])
	if view.get("affect", {}).values().any(func(amount): return amount >= limit):
		return {}
	var rule: Dictionary = look.get("flourish", {})
	var names: Array = rule.get(mood_name, [])
	if names.is_empty() or fposmod(clock, float(rule["every"])) < float(rule["every"]) - float(rule["seconds"]):
		return {}
	return look["faces"][names[posmod(int(clock / float(rule["every"])), names.size())]]
