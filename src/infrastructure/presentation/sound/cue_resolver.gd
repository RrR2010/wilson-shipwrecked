class_name CueResolver
extends RefCounted

## What should be heard when a view comes to be shown, from the look of the sounds.
## Plain data in and out: {groups, at (Vector2 or null), delay (seconds of the
## simulation), voice, chance, db}. It decides nothing about what happens.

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
			result.append(_cue(_filled(recipe["groups"], event, surface), null if recipe.get("voice", false) else at, float(delay), recipe))
	var moment: Dictionary = view.get("moment", {})
	if not moment.is_empty() and moment != before.get("moment", {}):
		var recipe: Dictionary = _look.get("moments", {}).get(moment.kind, {})
		if not recipe.is_empty():
			var cue := _cue(recipe["groups"], null, 0.0, recipe)
			cue.voice = true
			result.append(cue)
	return result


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
	return {"groups": groups, "at": at, "delay": delay, "voice": recipe.get("voice", false), "chance": float(recipe.get("chance", 1.0)), "db": float(recipe.get("db", 0.0))}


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
