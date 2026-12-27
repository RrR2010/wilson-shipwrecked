class_name Tunables
extends RefCounted

## Values a person tunes by eye and ear while the game runs. Which ones there are is
## data: {id, file, path, category, label, min, max, step}. Each lives at `path` in the
## loaded data of `file`; its default is what that file holds, and a change is written
## into the same loaded data, so that whoever reads it live needs no code. Those who
## copy a value once give a hook for their file. A value of the simulation tuned here
## changes how the run goes on from then.

const DEFINITIONS := "res://content/tunables.json"
const SAVED := "user://tuning.json"

## In the order of the definitions: the definition plus "default" and "value".
var items: Array = []
var _data: Dictionary = {}
var _hooks: Dictionary = {}


static func read_definitions() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DEFINITIONS))["tunables"]


## `data` is the loaded dictionary of `file`; `hook` is called after a change to it.
func add_file(file: String, data: Dictionary, definitions: Array, hook: Callable = Callable()) -> void:
	_data[file] = data
	_hooks[file] = hook
	for definition in definitions:
		if definition["file"] != file:
			continue
		var holder: Variant = _holder(data, definition["path"])
		var key := String(definition["path"]).get_slice(".", String(definition["path"]).count("."))
		assert(holder != null and holder.has(key), "A tunable names a value of its file: %s" % definition["id"])
		var item: Dictionary = definition.duplicate()
		item["default"] = float(holder[key])
		item["value"] = item["default"]
		items.append(item)


func item(id: String) -> Variant:
	for held in items:
		if held["id"] == id:
			return held
	return null


func set_value(id: String, value: float) -> void:
	var held: Variant = item(id)
	if held == null or not is_finite(value):
		return
	held["value"] = snappedf(clampf(value, held["min"], held["max"]), held["step"])
	var path := String(held["path"])
	_holder(_data[held["file"]], path)[path.get_slice(".", path.count("."))] = held["value"]
	if _hooks[held["file"]].is_valid():
		_hooks[held["file"]].call()


func reset() -> void:
	for held in items:
		set_value(held["id"], held["default"])


## The values as they go back into the content files: file -> the blocks to paste.
func as_text() -> String:
	var files := {}
	for held in items:
		var at: Dictionary = files.get_or_add(held["file"], {})
		var names: PackedStringArray = String(held["path"]).split(".")
		for index in names.size() - 1:
			at = at.get_or_add(names[index], {})
		at[names[names.size() - 1]] = held["value"]
	return JSON.stringify(files, "\t", false)


## Keeps only what differs from the defaults, so that new defaults are not hidden.
func save(path: String = SAVED) -> bool:
	var changed := {}
	for held in items:
		if not is_equal_approx(held["value"], held["default"]):
			changed[held["id"]] = held["value"]
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(changed, "\t"))
	return true


func load_saved(path: String = SAVED) -> void:
	if not FileAccess.file_exists(path):
		return
	var read = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not read is Dictionary:
		return
	for id in read:
		if read[id] is float:
			set_value(id, read[id])


static func _holder(data: Dictionary, path: String) -> Variant:
	var at = data
	var names := path.split(".")
	for index in names.size() - 1:
		at = at.get(names[index]) if at is Dictionary else null
	return at if at is Dictionary else null
