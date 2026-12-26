extends SceneTree

## The study island's objects written as parts (block 1 of the composition design):
## what each did before is still what it does, apart from the differences listed with
## their reason in the fixture. A difference nobody listed fails, and so does one
## listed that is no longer there.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")

const ISLAND := "res://tools/decision_study/content/study_island.json"
const FIXTURE := "res://tests/headless/fixtures/island_conversion.json"

var _failures: Array[String] = []


func _init() -> void:
	_run()
	if _failures.is_empty():
		print("PASS island_conversion_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL island_conversion_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var loaded = ContentPackLoader.new().load_dictionary(JSON.parse_string(FileAccess.get_file_as_string(ISLAND)))
	var fixture = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	if not loaded.ok or not (fixture is Dictionary):
		_failures.append("the island and its fixture load: %s" % [loaded.diagnostics])
		return
	var listed := {}
	for difference in fixture.differences:
		var key := "%s %s" % [difference.object, difference.capability]
		if String(difference.get("reason", "")).length() < 10 or listed.has(key):
			_failures.append("%s needs one entry with a reason" % key)
		listed[key] = difference
	var converted := 0
	for definition in loaded.value.entity_definitions():
		if definition.composition == null or definition.generated:
			continue
		var id := String(definition.id.value)
		# An object added since was never converted.
		if not fixture.before.has(id):
			continue
		converted += 1
		var before: Array = fixture.before.get(id, [])
		var derived: Array = definition.composition.capability_names().map(func(name): return String(name))
		var now: Array = definition.describe().capabilities.map(func(key): return key.get_slice(":", 1))
		var all := {}
		for name in before + derived + now:
			all[name] = true
		for name in all:
			var key := "%s %s" % [id, name]
			var difference = listed.get(key)
			listed.erase(key)
			if (name in before) == (name in derived) and difference == null:
				if (name in now) != (name in before):
					_failures.append("%s changed and is derived as it was" % key)
				continue
			if difference == null:
				_failures.append("%s is %s now and is not listed" % [key, "derived" if name in derived else "not derived"])
				continue
			if (name in before) == (name in derived):
				_failures.append("%s is listed and there is no difference" % key)
			var kept: bool = difference.kept
			if (name in now) != ((name in before) if kept else (name in derived)):
				_failures.append("%s is listed as %s and is not" % [key, "kept as before" if kept else "changed"])
	for key in listed:
		_failures.append("%s is listed and the island has no such thing" % key)
	if converted != fixture.before.size():
		_failures.append("%d objects are written as parts, expected %d" % [converted, fixture.before.size()])
