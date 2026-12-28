class_name CueResolver
extends RefCounted

## What should be heard when a view comes to be shown, from the look of the sounds.
## Plain data in and out: {groups, at (Vector2 or null), delay (seconds of the
## simulation), voice, chance, db}. It decides nothing about what happens.
##
## His voice follows what the picture shows. A voice cue has a "kind": REACTION (the
## feeling shown by his balloon and pose), ACT (an act that is itself a sound, such as
## shouting; its "fits" are the feelings it can carry), QUIET (looking at something)
## or PLAIN (a grunt or a sigh), and a "tone": the feeling it sounds like, or "".

const REACTION: StringName = &"reaction"
const ACT: StringName = &"act"
const QUIET: StringName = &"quiet"
const PLAIN: StringName = &"plain"

var _look: Dictionary


func _init(look: Dictionary) -> void:
	_look = look


## `before` is the view shown until now (or empty), `surface_at` point -> surface name.
func cues(before: Dictionary, view: Dictionary, surface_at: Callable) -> Array:
	var result: Array = []
	for event in view.get("events", []):
		for recipe in _look.get("events", {}).get(event.event, []):
			# Only his own acts have his voice.
			if recipe.get("voice", false) and not event.own:
				continue
			var at: Vector2 = view.at if event.point == null else event.point
			var surface: String = surface_at.call(at)
			var delay = recipe.get("delay", 0.0)
			if delay is String:
				delay = _fall_left(view, event.thing)
			var cue := _cue(_filled(recipe["groups"], event, surface), null if recipe.get("voice", false) else at, float(delay), recipe)
			cue["event"] = event.event
			if recipe.has("long"):
				cue["long"] = recipe["long"]
				cue["about"] = "%s|%s" % [event.event, view.get("things", {}).get(event.thing, {}).get("kind", "")]
			if cue.voice and recipe.has("fits"):
				cue.kind = ACT
				cue["fits"] = recipe["fits"]
				cue.tone = recipe["fits"][0]
			result.append(cue)
	_voiced(result, before, view)
	return result


## The feeling his balloon and pose show in `view`, or "".
func shown_reaction(view: Dictionary) -> String:
	var reactions: Dictionary = _look.get("reactions", {})
	var moment := String(view.get("moment", {}).get("kind", ""))
	# A moment holds his body, so it comes first.
	if reactions.has(moment):
		return moment
	var felt := String(view.get("thought", {}).get("emotion", ""))
	return felt if reactions.has(felt) else ""


## Adds the voice of what comes to be shown, and leaves one voice where two would be.
func _voiced(cues: Array, before: Dictionary, view: Dictionary) -> void:
	var felt := shown_reaction(view)
	var moment: Dictionary = view.get("moment", {})
	var another: bool = not moment.is_empty() and String(moment.kind) == felt and moment != before.get("moment", {})
	if felt != "":
		var acts := cues.filter(func(cue): return cue.kind == ACT)
		for cue in acts:
			cue["strength"] = _strength(view, felt)
			# What he is seen doing is heard when it can carry what he is seen to feel.
			if cue.fits.has(felt):
				cue.tone = felt
			else:
				cues.erase(cue)
		if (felt != shown_reaction(before) or another) and not acts.any(func(cue): return cue.fits.has(felt)):
			var recipe: Dictionary = _look["reactions"][felt]
			var remembered: bool = view.get("thought", {}).get("mode", "") == "remembering" and moment.is_empty()
			var cue := _cue(recipe["groups"], null, 0.0, recipe)
			cue.voice = true
			cue.kind = REACTION
			cue.tone = felt
			if recipe.has("long") and not remembered:
				cue["long"] = recipe["long"]
				cue["about"] = "%s|%s" % [felt, view.get("feelings", {}).get(felt, {}).get("about", "")]
				cue["strength"] = _strength(view, felt)
			if remembered:
				cue.db += float(_look.get("remembered_db", 0.0))
			cues.append(cue)
		return
	var quiet: Dictionary = _look.get("quiet", {})
	var looks := _looking(view, quiet)
	if looks != "" and looks != _looking(before, quiet) and not cues.any(func(cue): return cue.voice):
		var cue := _cue(quiet["groups"], null, 0.0, quiet)
		cue.voice = true
		cue.kind = QUIET
		cues.append(cue)


## How strongly the feeling was raised, or 0 when only the balloon tells of it.
static func _strength(view: Dictionary, felt: String) -> float:
	return float(view.get("feelings", {}).get(felt, {}).get("strength", 0.0))


## What he is quietly looking at or about, or "".
static func _looking(view: Dictionary, quiet: Dictionary) -> String:
	var doing: Dictionary = view.get("doing", {})
	if quiet.get("acts", []).has(doing.get("act", "")):
		return "%s|%s" % [doing.act, doing.get("target", "")]
	var moment: Dictionary = view.get("moment", {})
	if quiet.get("moments", []).has(String(moment.get("kind", ""))):
		return "%s|%s" % [moment.kind, moment.get("target", "")]
	return ""


## The groups a footfall takes on a surface.
func step_groups(surface: String) -> Array:
	return _look.get("surfaces", {}).get(surface, {}).get("step", [])


## Whether a layer or an occasional sound belongs to this weather and daylight.
static func fits(rule: Dictionary, view: Dictionary) -> bool:
	var weather := String(view.get("weather", ""))
	if rule.has("weather") and not rule["weather"].has(weather):
		return false
	if rule.get("not_weather", []).has(weather):
		return false
	return not rule.has("daylight") or rule["daylight"].has(String(view.get("daylight", "")))


static func _cue(groups: Array, at, delay: float, recipe: Dictionary) -> Dictionary:
	return {"groups": groups, "at": at, "delay": delay, "voice": recipe.get("voice", false), "chance": float(recipe.get("chance", 1.0)), "db": float(recipe.get("db", 0.0)), "kind": PLAIN, "tone": ""}


func _filled(groups: Array, event: Dictionary, surface: String) -> Array:
	var result: Array = []
	for group in groups:
		if group == "$hit":
			result.append_array(_look.get("surfaces", {}).get(surface, {}).get("hit", []))
		else:
			result.append(String(group).replace("$material", event.material).replace("$family", event.family))
	return result


## Seconds until a thing coming down reaches the ground, as the picture draws it.
func _fall_left(view: Dictionary, thing: String) -> float:
	var held = view.get("happenings", {}).get(thing)
	if held == null or held.from == null:
		return 0.0
	return maxf(0.0, (float(_look.get("falling", 0.0)) - held.share) * held.seconds)
