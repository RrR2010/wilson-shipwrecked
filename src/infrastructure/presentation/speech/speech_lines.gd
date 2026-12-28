class_name SpeechLines
extends RefCounted

## The speech and thought service: every line Wilson has, by what it is about (a feeling,
## an act or an intention) and by how strong. Any presentation system asks it for a line;
## a name without lines gives none, so the caller keeps what it did before. New lines and
## names need no code: see content/wilson_speech.json.

var routes: Dictionary
## key -> its lines, each {id, key, grade, pt, icon}.
var _by_key: Dictionary = {}
var _last: Dictionary = {}
var _draw := RandomNumberGenerator.new()


# 1) Index the catalogue once by key, so asking is a dictionary lookup.
func _init(lines: Array = [], speech_routes: Dictionary = {}) -> void:
	routes = speech_routes
	_draw.randomize()
	for line in lines:
		_by_key.get_or_add(String(line["key"]), []).append(line)


## Reads the routes and the catalogue they name; an empty service when either is missing.
static func read(path: String) -> SpeechLines:
	var held = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not held is Dictionary or not FileAccess.file_exists(String(held.get("lines", ""))):
		return new()
	return new(JSON.parse_string(FileAccess.get_file_as_string(held["lines"]))["lines"], held)


## Every name that has lines.
func keys() -> Array:
	return _by_key.keys()


# 2) A name is a key, or an alias of one; anything else has nothing to say.
## The key with lines that `name` stands for, or "".
func key_of(name: String) -> String:
	var key := String(routes.get("aliases", {}).get(name, name))
	return key if _by_key.has(key) else ""


## The key of the act or intention `act`, or "".
func key_of_act(act: String) -> String:
	return key_of(String(routes.get("acts", {}).get(act, "")))


## The key of what was done or happened, as the view names it, or "".
func key_of_event(event: String) -> String:
	return key_of(String(routes.get("events", {}).get(event, "")))


## 1 (slight), 2 or 3 (strong), by the same cuts as his faces.
func grade_of(strength: float) -> int:
	var cuts: Array = routes.get("grades", [0.4, 0.8])
	return 1 + int(strength >= float(cuts[0])) + int(strength >= float(cuts[1]))


# 3) Idle rules are read in order: the first whose hour and feeling or need fit wins.
## The passing thought of an idle moment in `view`: {name, strength}, or {} with no rule.
func idle_of(view: Dictionary) -> Dictionary:
	for rule in routes.get("idle", {}).get("rules", []):
		if rule.has("daylight") and not rule["daylight"].has(String(view.get("daylight", ""))):
			continue
		# A rule without a need or a feeling takes any grade.
		var strength := _draw.randf()
		if rule.has("need"):
			strength = _strongest(view.get("needs", {}), [rule["need"]])
		elif rule.has("affect"):
			strength = _strongest(view.get("affect", {}), rule["affect"])
		if rule.has("from") and strength < float(rule["from"]):
			continue
		return {"name": String(rule["keys"][_draw.randi_range(0, rule["keys"].size() - 1)]), "strength": strength}
	return {}


static func _strongest(values: Dictionary, names: Array) -> float:
	var best := 0.0
	for name in values:
		if names.has(String(name)):
			best = maxf(best, float(values[name]))
	return best


# 4) Keep the lines nearest to the wanted grade, drop the one just given, draw one.
## A line of `name` at the nearest grade to `strength`; {} when there is none.
func pick(name: String, strength := 0.5) -> Dictionary:
	var key := key_of(name)
	if key == "":
		return {}
	var wanted := grade_of(strength)
	var nearest: int = _by_key[key].map(func(line): return absi(int(line["grade"]) - wanted)).min()
	var pool: Array = _by_key[key].filter(func(line): return absi(int(line["grade"]) - wanted) == nearest)
	if pool.size() > 1:
		pool = pool.filter(func(line): return line["id"] != _last.get(key, ""))
	var line: Dictionary = pool[_draw.randi_range(0, pool.size() - 1)]
	_last[key] = line["id"]
	return line
