extends SceneTree

# Writes the page that shows what every act does to every thing, and its JSON, from the
# content and the rules the game itself uses (InteractionMatrix).
#
#   godot --headless --path . --script tools/content/interaction_matrix.gd -- --pack=res://path/pack.json --out=<folder> [--words=res://content/words_pt.json]
#
# Prints one HOLD line per act (what it asks to have in hand), one FLAG line per finding and the count of each. The page is not kept in the
# repository. Exit 2 for usage errors, 3 when the pack does not load. Changes no state.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const InteractionMatrix = preload("res://src/domain/composition/interaction_matrix.gd")

const TEMPLATE := "res://tools/content/interaction_matrix.html"


func _init() -> void:
	var options := {"pack": "", "out": "", "words": "res://content/words_pt.json"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=", true, 1)
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	if options.pack == "" or options.out == "":
		print("USAGE: -- --pack=<content JSON> --out=<folder> [--words=<words JSON>]")
		quit(2)
		return
	var loaded = ContentPackLoader.new().load_dictionary(ContentPackLoader.read(options.pack))
	if not loaded.ok:
		print("ERROR content does not load: %s %s" % [loaded.code, loaded.diagnostics])
		quit(3)
		return
	var words = JSON.parse_string(FileAccess.get_file_as_string(options.words))
	if not (words is Dictionary):
		words = {}
	var data: Dictionary = InteractionMatrix.of(loaded.value, words.get("results", {}))
	data["words"] = {"acts": words.get("acts", {}), "things": words.get("things", {})}
	for act in data.acts:
		print("HOLD %s %s" % [act.id, "no" if act.holds.is_empty() else ", ".join(act.holds.keys().map(func(role): return "%s=%s" % [role, act.holds[role]]))])
	for flag in data.flags:
		for what in data.flags[flag]:
			print("FLAG %s %s" % [flag, what])
	print("COUNTS %s" % ", ".join(data.flags.keys().map(func(flag): return "%s=%d" % [flag, data.flags[flag].size()])))
	DirAccess.make_dir_recursive_absolute(options.out)
	var text := JSON.stringify(data)
	_write(options.out.path_join("interactions.json"), text)
	# A name in the content must not be able to end the script it is put in.
	_write(options.out.path_join("interactions.html"), FileAccess.get_file_as_string(TEMPLATE).replace("__DATA__", text.replace("</", "<\\/")))
	quit(0)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write %s" % path)
		return
	file.store_string(text)
	print("WROTE %s" % path)
