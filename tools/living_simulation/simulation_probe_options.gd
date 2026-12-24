extends RefCounted

## Command-line options for the living-simulation probe (diagnostics only).
## Run from the repository root, arguments after `--` reach the probe:
##   godot --headless --path . --script tools/living_simulation/simulation_probe.gd -- --seconds=600
## Each option is `--name=value`. Parsing never changes simulation behaviour.

const CATEGORIES: Array[StringName] = [&"decision", &"action", &"food", &"weather", &"chest", &"drive"]
const DEFAULT_SECONDS := 600.0
const DEFAULT_MAX_LINES := 12
const MAX_ALLOWED_LINES := 30
const DEFAULT_SPEED := 16.0
## Same speeds the calibration overlay accepts (0 = pause is not useful for a probe).
const ALLOWED_SPEEDS: Array[float] = [1.0, 4.0, 16.0]
const DEFAULT_OUT := "user://living_simulation_probe.jsonl"


static func defaults() -> Dictionary:
	return {
		"ok": true,
		"error": "",
		"seconds": DEFAULT_SECONDS,
		"categories": [],
		"from": 0.0,
		"to": INF,
		"max_lines": DEFAULT_MAX_LINES,
		"step": "",
		"out": DEFAULT_OUT,
		"speed": DEFAULT_SPEED,
	}


static func parse(args: PackedStringArray) -> Dictionary:
	var options := defaults()
	for arg in args:
		if not arg.begins_with("--") or not arg.contains("="):
			return _error("expected --name=value, got '%s'" % arg)
		var separator := arg.find("=")
		var name := arg.substr(2, separator - 2)
		var value := arg.substr(separator + 1)
		var failure := _apply(options, name, value)
		if failure != "":
			return _error(failure)
	return options


## Keeps events matching the category list (empty = all) inside [from_t, to_t].
static func _apply(options: Dictionary, name: String, value: String) -> String:
	match name:
		"seconds":
			if not value.is_valid_float() or float(value) <= 0.0:
				return "--seconds must be a positive number"
			options.seconds = float(value)
		"categories":
			var categories: Array[StringName] = []
			for part in value.split(",", false):
				var category := StringName(part.strip_edges())
				if not CATEGORIES.has(category):
					return "unknown category '%s' (allowed: %s)" % [part, ",".join(PackedStringArray(CATEGORIES))]
				categories.append(category)
			options.categories = categories
		"from":
			if not value.is_valid_float() or float(value) < 0.0:
				return "--from must be a non-negative number of simulated seconds"
			options.from = float(value)
		"to":
			if not value.is_valid_float() or float(value) <= 0.0:
				return "--to must be a positive number of simulated seconds"
			options.to = float(value)
		"max-lines":
			if not value.is_valid_int() or int(value) < 0 or int(value) > MAX_ALLOWED_LINES:
				return "--max-lines must be an integer from 0 to %d" % MAX_ALLOWED_LINES
			options.max_lines = int(value)
		"step":
			options.step = value
		"out":
			if value == "":
				return "--out must name a file"
			options.out = value
		"speed":
			if not value.is_valid_float() or not ALLOWED_SPEEDS.has(float(value)):
				return "--speed must be one of %s" % str(ALLOWED_SPEEDS)
			options.speed = float(value)
		_:
			return "unknown option --%s" % name
	if name == "from" or name == "to":
		if options.to <= options.from:
			return "--from must be smaller than --to"
	return ""


static func _error(message: String) -> Dictionary:
	var options := defaults()
	options.ok = false
	options.error = message
	return options
