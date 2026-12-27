extends SceneTree

## Pictures of the content pack as the game draws it: its camera, day light and paint.
##   <godot> --path . --script res://tools/content_pack/shots.gd -- --out=<folder> [--jobs=catalogue,works,game] [--layouts=off]
## Needs a Forward+ renderer (under Linux without a GPU: mesa-vulkan-drivers and xvfb-run). `--only=a,b` renders
## just those works. The compatibility renderer (opengl3) washes the colours out.
##
## catalogue.png: the 39 models. works.png: the 30 works assembled on their moulds. game.png and game_near.png: works
## standing on the first island, in the game's running scene.

# 1. Models are built by DioramaLook from a look made of the pack, so they are painted exactly as in the game.
# 2. Sheets are cells rendered one by one and pasted into one image; no tool outside Godot is needed.
# 3. Parts from batches without a runtime copy are read from the inbox and saved under user://.

const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const Eye = preload("res://src/infrastructure/presentation/diorama/diorama_camera.gd")
const Assembly = preload("res://tools/content_pack/work_assembly.gd")

const DRAFTS := "res://assets/models/drafts/"
const PACK := DRAFTS + "content_pack/"
const SHEETS := "res://docs/design-reviews/content-pack/"

## Which model stands for each slot need, the game scene and the works put on it: preview data, not game content.
const PREVIEW := "res://tools/content_pack/shots.json"

var _preview: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PREVIEW))
var _options := {"out": "", "jobs": "catalogue,works,game", "layouts": "on"}
var _look
var _sheets: Array = []
var _layouts := {}


func _initialize() -> void:
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() == 2:
			_options[pair[0]] = pair[1]
	if DisplayServer.get_name() == "headless" or _options.out == "":
		push_error("Needs a renderer and --out")
		quit(1)
		return
	_run()


func _run() -> void:
	await process_frame
	DirAccess.make_dir_recursive_absolute(_options.out)
	_read()
	for job in _options.jobs.split(","):
		await call("_" + job)
	quit(0)


## The work sheets of the catalogue, the hand placements and a look that knows every model needed.
func _read() -> void:
	for file in DirAccess.get_files_at(SHEETS):
		if file.ends_with(".md"):
			for line in FileAccess.get_file_as_string(SHEETS + file).split("\n"):
				if line.begins_with("{\"id\""):
					var sheet: Dictionary = JSON.parse_string(line)
					if sheet.has("structure"):
						_sheets.append(sheet)
	if _options.layouts == "on":
		_layouts = JSON.parse_string(FileAccess.get_file_as_string(PACK + "work_layouts.json"))
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/diorama_look.json"))
	var wanted: Array = Array(_pack())
	for entry in _preview.pick.values() + _flat(_preview.needs.values()):
		wanted.append(entry[0])
	data["kinds"] = {}
	for name in wanted:
		data["kinds"][name] = {"models": [_path(name)]}
	_look = Look.new(data, null)


func _flat(lists: Array) -> Array:
	var out: Array = []
	for list in lists:
		out.append_array(list)
	return out


## The names of the pack's models.
func _pack() -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(PACK):
		if file.ends_with(".glb"):
			out.append(file.get_basename())
	return out


## The runtime copy of a model, or else its inbox file read and saved for this run.
func _path(name: String) -> String:
	for folder in DirAccess.get_directories_at(DRAFTS):
		for file in [name + ".glb", name + "_a.glb"]:
			if FileAccess.file_exists(DRAFTS + folder + "/" + file):
				return DRAFTS + folder + "/" + file
	var inbox := ProjectSettings.globalize_path("res://assets/_inbox")
	for folder in DirAccess.get_directories_at(inbox):
		for file in [name + ".glb", name + "_a.glb"]:
			var from: String = inbox.path_join(folder).path_join("glb").path_join(file)
			if FileAccess.file_exists(from):
				var document := GLTFDocument.new()
				var state := GLTFState.new()
				document.append_from_file(from, state)
				var scene := document.generate_scene(state)
				var packed := PackedScene.new()
				packed.pack(scene)
				scene.free()
				ResourceSaver.save(packed, "user://%s.scn" % name)
				return "user://%s.scn" % name
	push_error("No model " + name)
	return ""


func _build(name: String) -> Node3D:
	var node: Node3D = _look.build(name, 0)
	# The mould's sockets are not meshes, so the look does not keep them as nodes.
	for anchor in _look._anchors_of(name, 0):
		var socket := Node3D.new()
		socket.name = anchor.name
		socket.transform = anchor.at
		node.add_child(socket)
	return node


func _work(sheet: Dictionary) -> Node3D:
	return Assembly.assemble(sheet, _layouts, _build, func(slot: Dictionary, index: int) -> Array:
		var meets: Array = _preview.needs[slot.needs.values()[0]]
		return _preview.pick.get("%s/%s" % [sheet.id, slot.id], meets[index % meets.size()]))


## A view of its own with the game's day light over plain sand, and the game's eye on `subject`.
func _stage(subject: Node3D, size: Vector2i, caption: String) -> Image:
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var world := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#9fd3d8")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#cfe0f2")
	sky.ambient_light_energy = 0.55
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = sky
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("#fff0d2")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.directional_shadow_max_distance = 30.0
	view.add_child(sun)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(60, 60)
	ground.position.y = -0.002
	ground.material_override = _look.paint(Color(_look.data["ground"]["sand"]))
	view.add_child(ground)
	view.add_child(subject)
	# Front (-Z) towards the eye, a little turned to show depth.
	subject.rotation_degrees.y = 200.0
	var box: AABB = Transform3D(subject.basis, Vector3.ZERO) * Assembly.bounds(subject)
	var eye := Eye.new()
	eye.watched = box.get_center()
	eye.height = maxf(box.size.x * size.y / size.x, box.size.y * 0.8 + box.size.z * 0.62) * 1.3
	eye.home_height = eye.height
	view.add_child(eye)
	eye.set_process(false)
	eye.place_now()
	eye.current = true
	var label := Label.new()
	label.text = caption
	label.position = Vector2(8, size.y - 28)
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#2e261e"))
	view.add_child(label)
	for frame in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var image := view.get_texture().get_image()
	view.queue_free()
	return image


func _sheet(cells: Array, columns: int, file: String) -> void:
	var size: Vector2i = cells[0].get_size()
	var page := Image.create(columns * (size.x + 4) + 4, ceili(cells.size() / float(columns)) * (size.y + 4) + 4, false, cells[0].get_format())
	page.fill(Color("#3a3026"))
	for index in cells.size():
		page.blit_rect(cells[index], Rect2i(Vector2i.ZERO, size), Vector2i(4 + index % columns * (size.x + 4), 4 + index / columns * (size.y + 4)))
	page.save_png(_options.out.path_join(file))
	print("saved ", file)


func _catalogue() -> void:
	var cells: Array = []
	for name in _pack():
		cells.append(await _stage(_look.build(name, 0), Vector2i(320, 240), name))
	_sheet(cells, 7, "catalogue.png")


func _works() -> void:
	var cells: Array = []
	for sheet in _sheets:
		if not _options.has("only") or _options.only.split(",").has(sheet.id):
			cells.append(await _stage(_work(sheet), Vector2i(420, 315), "%s · %s" % [sheet.id, sheet.name_pt]))
	_sheet(cells, mini(5, cells.size()), "works.png")


## Works on the island of the running game, at its starting framing and at its near one.
func _game() -> void:
	root.size = Vector2i(1600, 900)
	var scene = load(_preview.scene).instantiate()
	root.add_child(scene)
	scene.set_process(false)
	for more in 40:
		scene.step_now()
	var spot: Array = _preview.spot
	var middle: Vector3 = scene.eye.watched + Vector3(spot[0], spot[1], spot[2])
	for entry: Array in _preview.placed:
		var sheet: Dictionary = _sheets.filter(func(one: Dictionary) -> bool: return one.id == entry[0])[0]
		var work := _work(sheet)
		var at := Vector2(middle.x + entry[1], middle.z + entry[2])
		work.position = Vector3(at.x, scene.plan.height_at(at), at.y)
		work.rotation_degrees.y = 190.0
		scene.add_child(work)
	scene.panel.visible = false
	# Held by hand: the scene keeps telling the eye where Wilson is.
	scene.eye.following = false
	scene.eye._focus = Vector3(middle.x, scene.plan.height_at(Vector2(middle.x, middle.z)), middle.z)
	for shot in [["game.png", 17.0, 38.0], ["game_near.png", 10.0, 38.0]]:
		scene.eye.height = shot[1]
		scene.eye.tilt = shot[2]
		scene.eye.place_now()
		for frame in 10:
			scene._draw_between(1.0, 0.05)
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_options.out.path_join(shot[0]))
		print("saved ", shot[0])
