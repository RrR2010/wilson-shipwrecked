extends Control

## Asset check screen (side task 9.2): which objects have no model, no icon or no
## attachment point. Read only; everything is computed from the files each time it opens.
##
## How it works and how it was kept compact (step by step):
## 1. `collect` makes one row per object from two sources: the game pack and the content pack sheets;
## 2. a model is the first GLB the look file (or the drafts folder) has for it, an icon is its SVG,
##    and an attachment point is any node named ANCHOR_* or SOCKET_* read from the GLB itself;
## 3. the screen is one Tree with four filter buttons, so a new column is one more line.
##
## Run: godot --path . res://tools/asset_check/asset_check.tscn
## Example: AssetCheck.collect().filter(func(row): return row.model == "")

## The game packs are the content files that set a scenario.
const CONTENT := "res://content/"
const LOOK := "res://content/diorama_look.json"
const ICON_MAP := "res://assets/icons/thought/icon_map.json"
const ICONS := "res://assets/icons/objects/"
const SHEETS := "res://docs/design-reviews/content-pack/"
const DRAFTS := "res://assets/models/drafts/content_pack/"
const Loader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")

## Filter label -> what a row must lack to be listed.
const FILTERS := {"Todos": "", "Sem modelo": "model", "Sem ícone": "icon", "Sem encaixe": "anchors"}

var _tree := Tree.new()
var _count := Label.new()
var _rows: Array = []


## Rows {group, id, model, icon, anchors}; "" or an empty list means missing.
static func collect() -> Array:
	var look: Dictionary = _json(LOOK).kinds
	var pictured: Dictionary = _json(ICON_MAP).object_models
	var rows: Array = []
	var seen := {}
	for pack in DirAccess.get_files_at(CONTENT):
		if not pack.ends_with(".json") or not _json(CONTENT + pack).has("scenario"):
			continue
		for entity: Dictionary in Loader.read(CONTENT + pack).entities:
			var id: String = entity.id
			if seen.has(id):
				continue
			seen[id] = true
			var paths: Array = look.get(id, {}).get("models", [])
			rows.append(_row("no jogo", id, paths[0] if not paths.is_empty() else "", pictured.has(id)))
	# Content pack sheets: one JSON object a line; works have a "structure" and are not objects.
	for file in DirAccess.get_files_at(SHEETS):
		if not file.ends_with(".md"):
			continue
		for line in FileAccess.get_file_as_string(SHEETS + file).split("\n"):
			if not line.begins_with("{\"id\""):
				continue
			var sheet: Dictionary = JSON.parse_string(line)
			if sheet.has("structure") or not sheet.has("model"):
				continue
			var path := ""
			if sheet.model.has("new"):
				path = DRAFTS + sheet.id + ".glb"
			else:
				var base: String = sheet.model.reuse
				var paths: Array = look.get(base, {}).get("models", [])
				path = paths[0] if not paths.is_empty() else DRAFTS + base + ".glb"
			rows.append(_row("content pack", sheet.id, path if FileAccess.file_exists(path) else "", false))
	return rows


static func _row(group: String, id: String, model: String, pictured: bool) -> Dictionary:
	var icon := "svg" if FileAccess.file_exists(ICONS + id + ".svg") else "retrato do modelo" if pictured else ""
	return {"group": group, "id": id, "model": model, "icon": icon, "anchors": anchors_of(model)}


## Names of the attachment nodes of a binary glTF, read from its JSON chunk.
static func anchors_of(path: String) -> Array:
	var file := FileAccess.open(path, FileAccess.READ) if path != "" else null
	if file == null:
		return []
	# 12 bytes of header, then the length and type of the first chunk, which is the JSON.
	file.seek(12)
	var length := file.get_32()
	file.get_32()
	var document: Dictionary = JSON.parse_string(file.get_buffer(length).get_string_from_utf8())
	return document.get("nodes", []).map(func(node): return String(node.get("name", ""))).filter(
		func(name: String): return name.begins_with("ANCHOR_") or name.begins_with("SOCKET_"))


static func _json(path: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _ready() -> void:
	_rows = collect()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
	add_child(column)
	var bar := HBoxContainer.new()
	column.add_child(bar)
	for label: String in FILTERS:
		var button := Button.new()
		button.text = "%s (%d)" % [label, _missing(FILTERS[label]).size()]
		button.pressed.connect(show_missing.bind(FILTERS[label]))
		bar.add_child(button)
	bar.add_child(_count)
	_tree.size_flags_vertical = SIZE_EXPAND_FILL
	_tree.columns = 5
	_tree.hide_root = true
	_tree.column_titles_visible = true
	var titles := ["objeto", "grupo", "modelo", "ícone", "pontos de encaixe"]
	for index in titles.size():
		_tree.set_column_title(index, titles[index])
		_tree.set_column_expand_ratio(index, [2, 1, 3, 2, 3][index])
		_tree.set_column_clip_content(index, true)
	column.add_child(_tree)
	show_missing("")


func _missing(what: String) -> Array:
	return _rows.filter(func(row: Dictionary): return what == "" or row[what].is_empty())


## Lists the rows lacking `what` ("" for all); what is missing shows in red.
func show_missing(what: String) -> void:
	_tree.clear()
	var root := _tree.create_item()
	var shown := _missing(what)
	for row: Dictionary in shown:
		var item := _tree.create_item(root)
		var cells := [row.id, row.group, row.model.get_file(), row.icon, ", ".join(row.anchors)]
		for index in cells.size():
			item.set_text(index, cells[index] if cells[index] != "" else "falta")
			if cells[index] == "":
				item.set_custom_color(index, Color("#E0705A"))
	_count.text = "%d de %d objetos" % [shown.size(), _rows.size()]
