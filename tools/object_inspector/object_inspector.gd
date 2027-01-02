extends Control

## Object inspector (side task 9.1): pick a thing and read its form, material, state and properties.
## Read only. The layout follows the data instead of a fixed list of fields.
##
## How it works and how it was kept compact (step by step):
## 1. `describe` merges a kind with its materials, so `state` is what the object really starts with;
## 2. the headline is made of the keys in HEADLINE, each drawn by the shape of its value
##    (number with a range = bar, boolean = yes/no, anything else = text);
## 3. a property is "own" when it differs from what the material alone would give: it comes first;
## 4. every other key, including ones added to content later, falls into a folded Tree built by
##    one recursive function, so a new field needs no code here;
## 5. the model turns in a SubViewport, found the same way the asset check screen finds it.
##
## Run: godot --path . res://tools/object_inspector/object_inspector.tscn
## Example: ObjectInspector.describe("green_coconut").state.hardness

const CONTENT := "res://content/"
const WORDS := "res://content/words_pt.json"
const Loader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const AssetCheck = preload("res://tools/asset_check/asset_check.gd")

## Keys drawn in the headline; anything else is complementary and starts folded.
const HEADLINE: Array[String] = ["parts", "categories", "capabilities", "base_properties"]
## Portuguese titles for the keys and values people read; unknown ones show as they are.
const TITLES := {
	"form": "forma", "material": "material", "size": "tamanho", "role": "parte", "closed": "fechada",
	"within": "dentro de", "capabilities": "serve para", "categories": "tipo", "colour": "cor",
	"hardness": "dureza", "texture": "textura", "integrity": "inteireza", "breaks": "quebra",
	"shine": "brilha", "rattles": "chocalha", "sound": "som", "perceivable": "o que se percebe",
	"remove_capabilities": "deixa de servir para", "remove_perceivable": "deixa de se perceber",
	"animal": "animal", "binding_component": "amarrar", "black": "preto", "bleached": "desbotado de sol",
	"block": "bloco", "blue": "azul", "body": "corpo", "bowl": "tigela", "box": "caixa", "brass": "latão",
	"bronze": "bronze", "brown": "marrom", "chunk": "pedaço", "clang": "estrondo metálico",
	"clear": "transparente", "clink": "tilintar", "cloth": "pano", "coarse": "grosseiro", "coconut": "coco",
	"cold": "fria", "container": "guardar coisas", "cord": "cordão", "covering": "cobrir", "cream": "creme",
	"crown": "copa", "drift": "à deriva", "drinkable": "beber", "dry": "seco", "edible": "comer",
	"faded": "desbotado", "feather": "pena", "fiber": "fibra", "fibrous": "fibroso", "flask": "cantil",
	"flat": "chato", "flesh": "polpa", "flint": "sílex", "frond": "folha de palmeira", "fungus": "fungo",
	"glass": "vidro", "gold": "dourado", "green": "verde", "green_husk": "casca verde", "grey": "cinza",
	"growth_substrate": "brotar coisas", "harvestable": "colher", "hum": "zumbido", "husk": "casca",
	"impact_surface": "bater com", "iron": "ferro", "ivory": "marfim", "leaf": "folha", "leather": "couro",
	"log": "tora", "muddy": "barrento", "mushroom": "cogumelo", "ochre": "ocre", "orange": "laranja",
	"paper": "papel", "pink": "rosa", "plate": "placa", "pulp": "polpa", "purple": "roxo",
	"receives_impact": "levar pancada", "red": "vermelho", "red_mushroom": "cogumelo vermelho",
	"ridged": "estriado", "ring": "argola", "roar": "rugido", "rod": "vara", "rough": "áspero",
	"rubber": "borracha", "rust": "ferrugem", "shard": "caco", "sheet": "folha fina", "shell": "casca",
	"silver": "prata", "slick": "escorregadio", "smooth": "liso", "soft": "macio", "speckled": "pintado",
	"sphere": "esfera", "stone": "pedra", "straw": "palha", "stringy": "em fios", "tan": "bege", "thud": "baque",
	"ting": "tinido", "trunk": "tronco", "tube": "tubo", "white": "branco", "wood": "madeira",
	"yellow": "amarelo", "materials": "materiais", "base_properties": "propriedades", "property": "propriedade",
	"how": "como", "look": "olhando", "handle": "mexendo", "capability": "serventia", "S": "pequeno",
	"M": "médio", "L": "grande",
}
const ACCENT := Color("#E9B44C")
const MUTED := Color("#9AA5A0")

var _list := ItemList.new()
var _search := LineEdit.new()
var _title := Label.new()
var _headline := VBoxContainer.new()
var _more := Tree.new()
var _stage := Node3D.new()
var _camera := Camera3D.new()
var _data: Dictionary = {}


## Content of every scenario pack, indexed: {entities, materials, ranges, models, names}.
static func load_data() -> Dictionary:
	var data := {"entities": {}, "materials": {}, "ranges": {}, "models": {}, "names": {}}
	for pack in DirAccess.get_files_at(CONTENT):
		if not pack.ends_with(".json"):
			continue
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(CONTENT + pack))
		if not raw is Dictionary or not raw.has("scenario"):
			continue
		var content: Dictionary = Loader.read(CONTENT + pack)
		for entity: Dictionary in content.entities:
			data.entities[entity.id] = entity
		for material: Dictionary in content.get("materials", []):
			data.materials[material.id] = material
		for property: Dictionary in content.get("properties", []):
			if property.has("max"):
				data.ranges[property.id] = float(property.max)
	for row: Dictionary in AssetCheck.collect():
		data.models[row.id] = row.model
	data.names = JSON.parse_string(FileAccess.get_file_as_string(WORDS)).things
	return data


## {entity, parts, state, own, rest} for one kind; `own` lists the state keys the material does not explain.
static func describe(id: String, data: Dictionary = load_data()) -> Dictionary:
	var entity: Dictionary = data.entities[id]
	var inherited := {}
	for part: Dictionary in entity.get("parts", []):
		var material: Dictionary = data.materials.get(part.get("material", ""), {})
		# The first part is the outer one: what it is made of is what one meets first.
		inherited.merge(material.get("base_properties", {}))
	var state: Dictionary = entity.get("base_properties", {}).duplicate()
	var own: Array = state.keys().filter(func(key): return state[key] != inherited.get(key))
	state.merge(inherited)
	var rest := {}
	for key: String in entity:
		if key != "id" and not HEADLINE.has(key):
			rest[key] = entity[key]
	var materials := {}
	for part: Dictionary in entity.get("parts", []):
		if data.materials.has(part.get("material", "")):
			materials[part.material] = data.materials[part.material]
	if not materials.is_empty():
		rest["materials"] = materials
	return {"entity": entity, "parts": entity.get("parts", []), "state": state, "own": own, "rest": rest}


static func word(key: Variant) -> String:
	return TITLES.get(str(key), str(key).replace("_", " "))


func _ready() -> void:
	_data = load_data()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color("#1F2A2C")
	backdrop.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(backdrop)
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	row.add_theme_constant_override("separation", 16)
	add_child(row)
	var left := _column(row, 0.7)
	_search.placeholder_text = "Procurar objeto"
	_search.text_changed.connect(_fill)
	left.add_child(_search)
	_list.size_flags_vertical = SIZE_EXPAND_FILL
	_list.item_selected.connect(func(index: int): show_object(_list.get_item_metadata(index)))
	left.add_child(_list)
	var middle := _column(row, 1.3)
	_title.add_theme_font_size_override("font_size", 30)
	middle.add_child(_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_headline.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(_headline)
	middle.add_child(scroll)
	var right := _column(row, 1.0)
	right.add_child(_viewport())
	_more.size_flags_vertical = SIZE_EXPAND_FILL
	_more.columns = 2
	_more.hide_root = true
	right.add_child(_text("Mais detalhes", MUTED))
	right.add_child(_more)
	_fill("")
	show_object("green_coconut" if _data.entities.has("green_coconut") else _data.entities.keys()[0])


func _process(delta: float) -> void:
	_stage.rotate_y(delta * 0.6)


func _column(into: Control, weight: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = weight
	into.add_child(column)
	return column


func _viewport() -> SubViewportContainer:
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size_flags_vertical = SIZE_EXPAND_FILL
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	holder.add_child(view)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 35, 0)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#D9C7A3")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#BFC8D6")
	world.environment.ambient_light_energy = 0.55
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	for node: Node in [sun, world, _camera, _stage]:
		view.add_child(node)
	return holder


func _fill(filter: String) -> void:
	_list.clear()
	var ids: Array = _data.entities.keys()
	ids.sort_custom(func(a, b): return _name(a).naturalnocasecmp_to(_name(b)) < 0)
	for id: String in ids:
		if filter == "" or (id + " " + _name(id)).containsn(filter):
			_list.set_item_metadata(_list.add_item(_name(id)), id)


func _name(id: String) -> String:
	return _data.names.get(id, id.replace("_", " "))


func _text(text: String, colour: Color = Color.WHITE, size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color", colour)
	label.add_theme_font_size_override("font_size", size)
	return label


## A titled block of the headline; blocks with nothing to say are not made.
func _block(title: String) -> void:
	var label := _text(title.to_upper(), MUTED, 13)
	label.custom_minimum_size.y = 30
	label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_headline.add_child(label)


## One property, drawn by the shape of its value.
func _property(key: String, value: Variant, own: bool) -> void:
	var line := HBoxContainer.new()
	var name_label := _text(("● " if own else "   ") + word(key), ACCENT if own else Color.WHITE)
	name_label.custom_minimum_size.x = 190
	line.add_child(name_label)
	if value is float and _data.ranges.has(key):
		var bar := ProgressBar.new()
		bar.max_value = _data.ranges[key]
		bar.step = 0.01
		bar.value = value
		bar.custom_minimum_size = Vector2(180, 16)
		bar.size_flags_vertical = SIZE_SHRINK_CENTER
		line.add_child(bar)
	else:
		var shown := Label.new()
		shown.text = ("sim" if value else "não") if value is bool else word(value)
		line.add_child(shown)
	_headline.add_child(line)


## Shows one kind of thing.
func show_object(id: String) -> void:
	var object := describe(id, _data)
	_title.text = _name(id)
	for child in _headline.get_children():
		_headline.remove_child(child)
		child.queue_free()
	var entity: Dictionary = object.entity
	for key: String in ["categories", "capabilities"]:
		if not entity.get(key, []).is_empty():
			_block(word(key))
			_headline.add_child(_text(" · ".join(entity[key].map(word)), ACCENT, 18))
	if not object.parts.is_empty():
		_block("Forma e material")
		for part: Dictionary in object.parts:
			var facts: Array = ["form", "material", "size"].filter(func(k): return part.has(k)).map(func(k): return "%s %s" % [word(k), word(part[k])])
			_headline.add_child(_text("%s:  %s" % [word(part.get("role", "parte")), "  ·  ".join(facts)]))
	if not object.state.is_empty():
		_block("Estado e propriedades")
		# What is particular to this object first, then what its material brings.
		var keys: Array = object.state.keys()
		keys.sort_custom(func(a, b): return int(object.own.has(a)) > int(object.own.has(b)))
		for key: String in keys:
			_property(key, object.state[key], object.own.has(key))
		if not object.own.is_empty():
			_headline.add_child(_text("● próprio deste objeto; o resto vem do material", MUTED, 13))
	if _headline.get_child_count() == 0:
		_headline.add_child(_text("Este objeto ainda não tem forma, material nem propriedades no conteúdo.", MUTED))
	_more.clear()
	var root := _more.create_item()
	_branch(root, object.rest)
	# Names of files and ids are shown as written, never translated.
	for pair: Array in [["id", id], ["modelo", str(_data.models.get(id, "")).get_file()]]:
		var item := _more.create_item(root)
		item.set_text(0, pair[0])
		item.set_text(1, pair[1])
	_show_model(str(_data.models.get(id, "")))


## Any value as tree rows; containers start folded.
func _branch(parent: TreeItem, value: Variant) -> void:
	var pairs: Array = value.keys().map(func(k): return [word(k), value[k]]) if value is Dictionary \
			else range(value.size()).map(func(i): return [str(i + 1), value[i]])
	for pair: Array in pairs:
		var item := _more.create_item(parent)
		item.set_text(0, pair[0])
		if pair[1] is Dictionary or pair[1] is Array:
			item.set_text(1, "%d %s" % [pair[1].size(), "item" if pair[1].size() == 1 else "itens"])
			item.collapsed = true
			_branch(item, pair[1])
		else:
			item.set_text(1, word(pair[1]))


## Puts the model on the turning stage and frames it.
func _show_model(path: String) -> void:
	for child in _stage.get_children():
		_stage.remove_child(child)
		child.queue_free()
	if path == "" or not ResourceLoader.exists(path):
		return
	var model: Node3D = load(path).instantiate()
	_stage.add_child(model)
	var bounds := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = _stage.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	model.position = -bounds.get_center()
	_camera.size = maxf(bounds.size.length() * 1.15, 0.2)
	_camera.position = Vector3(0, 0.6, 1).normalized() * 10.0
	_camera.look_at(Vector3.ZERO)
