class_name SoundBank
extends RefCounted

## The sounds, read from a folder outside this repository by the manifest it holds.
## A group is an id without its number ("x_01" and "x_02" are the group "x"). Without
## the folder there are no groups and the game is silent.

## Set to a folder, or to "none" for silence.
const FOLDER_VARIABLE := "WILSON_AUDIO"
const FOLDER_ARGUMENT := "--audio="

var folder := ""
## Groups asked for and not there, for whoever makes the sounds.
var missing: Dictionary = {}
var _groups: Dictionary = {}
## id -> file, for whoever wants one sound and not one of its group.
var _clips: Dictionary = {}
var _streams: Dictionary = {}


## The folder named on the command line or in the environment; else one called
## `name` beside the project or beside any folder the project is in. "" for none.
static func find_folder(name: String) -> String:
	var asked := OS.get_environment(FOLDER_VARIABLE)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with(FOLDER_ARGUMENT):
			asked = argument.trim_prefix(FOLDER_ARGUMENT)
	if not asked.is_empty():
		return asked if DirAccess.dir_exists_absolute(asked) else ""
	var at := ProjectSettings.globalize_path("res://").trim_suffix("/")
	while at.get_base_dir() != at and not at.is_empty():
		at = at.get_base_dir()
		if DirAccess.dir_exists_absolute(at.path_join(name)):
			return at.path_join(name)
	return ""


## The first of `manifests` that is in `at` is the one read.
func _init(at: String = "", manifests: Array = []) -> void:
	folder = at
	for manifest in manifests:
		var path := at.path_join(manifest)
		if at.is_empty() or not FileAccess.file_exists(path):
			continue
		var read = JSON.parse_string(FileAccess.get_file_as_string(path))
		if not read is Dictionary:
			continue
		for entry in read.get("files", []):
			var file: String = at.path_join(entry["file"])
			if not FileAccess.file_exists(file):
				continue
			var group := group_of(entry["id"])
			if not _groups.has(group):
				_groups[group] = []
			_groups[group].append(file)
			_clips[entry["id"]] = file
		for group in _groups:
			_groups[group].sort()
		return


static func group_of(id: String) -> String:
	var cut := id.rfind("_")
	return id.left(cut) if cut > 0 and id.substr(cut + 1).is_valid_int() else id


func is_empty() -> bool:
	return _groups.is_empty()


func has(group: String) -> bool:
	return _groups.has(group)


## The first of `groups` there is, or "".
func first(groups: Array) -> String:
	for group in groups:
		if _groups.has(group):
			return group
	if not groups.is_empty():
		missing[groups[0]] = true
	return ""


func size_of(group: String) -> int:
	return _groups.get(group, []).size()


## The sound `number` of a group, read when first asked for; null if it cannot be.
func stream(group: String, number: int, loops := false) -> AudioStream:
	var files: Array = _groups.get(group, [])
	if files.is_empty():
		return null
	return _read(files[posmod(number, files.size())], loops)


## The sound with this id, or null.
func clip(id: String) -> AudioStream:
	return _read(_clips[id], false) if _clips.has(id) else null


func _read(file: String, loops: bool) -> AudioStream:
	if not _streams.has(file):
		var read: AudioStream = null
		if file.get_extension() == "ogg":
			read = AudioStreamOggVorbis.load_from_file(file)
			if read != null:
				read.loop = loops
		elif file.get_extension() == "wav":
			read = AudioStreamWAV.load_from_file(file)
			if read != null and loops:
				read.loop_mode = AudioStreamWAV.LOOP_FORWARD
				read.loop_end = int(read.get_length() * read.mix_rate)
		_streams[file] = read
	return _streams[file]
