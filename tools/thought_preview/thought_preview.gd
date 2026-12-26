extends SceneTree

## Draws the thoughts of the stories to PNG files, to be looked at:
##   <godot> --path . --script tools/thought_preview/thought_preview.gd [-- --out=<folder>]
## It needs a renderer, so not --headless. Each story is one image, its thoughts from
## top to bottom; `icons.png` shows every drawing.
## With `-- --missing=<pack.json>` it only lists the ids of that pack that have no
## drawing, and runs headless too.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const IconLibrary = preload("res://src/infrastructure/presentation/thought_icon_library.gd")
const Studio = preload("res://src/infrastructure/presentation/thing_portrait_studio.gd")
const Balloon = preload("res://src/infrastructure/presentation/thought_balloon.gd")
const STORIES := "res://tools/thought_preview/stories.json"
const OUT := "res://docs/design-reviews/thought-preview"
const GROUND := Color("#D1BFA3")
const MARGIN := 24

var _library := IconLibrary.new()
var _paper := SubViewport.new()


func _initialize() -> void:
	var out := OUT
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--missing="):
			_list_missing(argument.trim_prefix("--missing="))
			return
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	if DisplayServer.get_name() == "headless":
		_stop("The preview needs a renderer: run it without --headless")
		return
	_draw_all(ProjectSettings.globalize_path(out))


func _list_missing(path: String) -> void:
	var loaded = ContentPackLoader.new().load_json(FileAccess.get_file_as_string(path))
	if not loaded.ok:
		_stop("Cannot load %s: %s %s" % [path, loaded.code, loaded.diagnostics])
		return
	var names: Array = _library.missing_for(loaded.value)
	print("%d without a drawing" % names.size())
	for name in names:
		print("  ", name)
	quit(0)


func _draw_all(folder: String) -> void:
	# The tree takes nodes in from the first frame on.
	await process_frame
	var told: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORIES))
	var loaded = ContentPackLoader.new().load_dictionary({"schema_version": 1, "composition": {"uses_core": true, "forms": told.forms},
		"properties": told.properties, "entities": told.objects})
	if not loaded.ok:
		_stop("Cannot load the stories: %s %s" % [loaded.code, loaded.diagnostics])
		return
	DirAccess.make_dir_recursive_absolute(folder)
	var studio := Studio.new(loaded.value, _library)
	root.add_child(studio)
	root.add_child(_paper)
	for story in told.stories:
		var balloons: Array = []
		for index in told.stories[story].size():
			var balloon := Balloon.new(_library, studio)
			_paper.add_child(balloon)
			await balloon.show_thought(told.stories[story][index].merged({"thought_id": str(index)}))
			balloons.append(balloon)
		await _save(balloons, 1, folder.path_join(story + ".png"))
	var drawings: Array = []
	for file in ResourceLoader.list_directory(IconLibrary.FOLDER):
		if file.ends_with(".svg"):
			var picture := TextureRect.new()
			picture.texture = load(IconLibrary.FOLDER + file)
			picture.size = picture.texture.get_size()
			_paper.add_child(picture)
			drawings.append(picture)
	await _save(drawings, 8, folder.path_join("icons.png"))
	for id in _library.missing:
		print("without a drawing: ", id)
	quit(0)


## Lays them out in rows, saves the image and frees them.
func _save(items: Array, columns: int, path: String) -> void:
	var cell := Vector2.ZERO
	for item in items:
		cell = cell.max(item.size)
	for index in items.size():
		items[index].position = Vector2(MARGIN, MARGIN) + Vector2(index % columns, index / columns) * (cell + Vector2(MARGIN, MARGIN))
	var rows := ceili(items.size() / float(columns))
	var ground := ColorRect.new()
	ground.color = GROUND
	_paper.add_child(ground)
	_paper.move_child(ground, 0)
	_paper.size = Vector2i(Vector2(mini(columns, items.size()), rows) * (cell + Vector2(MARGIN, MARGIN)) + Vector2(MARGIN, MARGIN))
	ground.size = _paper.size
	_paper.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	await process_frame
	await RenderingServer.frame_post_draw
	var error := _paper.get_texture().get_image().save_png(path)
	print("saved " if error == OK else "NOT saved ", path)
	for item in items + [ground]:
		item.free()


func _stop(words: String) -> void:
	push_error(words)
	quit(1)
