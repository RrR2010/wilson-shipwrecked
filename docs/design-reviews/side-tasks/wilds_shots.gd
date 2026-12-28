extends SceneTree

## Pictures of side tasks 3.2 to 3.4: a sheet of the new models and four places of the island.
##
## Run: godot --path . --script res://docs/design-reviews/side-tasks/wilds_shots.gd -- <out folder>

const GROUPS := {
	"modelos_vegetacao": ["fern_a", "fern_b", "flowers_white", "flowers_coral", "flowers_yellow", "bush_bloom", "broadleaf", "mushroom_cluster", "shelf_fungus"],
	"modelos_caverna_ninhal": ["cliff_wall", "rock_pillar", "stalagmites", "glow_fungus", "old_bones", "sea_stack_a", "sea_stack_b", "nest_ledge", "guano_rock", "feather_litter"],
	"modelos_marcas": ["ash_ring", "food_scraps", "sand_scratches", "gull_tracks", "crab_tracks"],
}
const PLACES := {"ilha_clareira": [Vector3(-4, 0, 3), 17.0], "ilha_caverna": [Vector3(13.5, 0, -21), 15.0], "ilha_ninhal": [Vector3(31, 0, -4), 20.0]}
## Width of a cell of the sheet and models in a row.
const CELL := 1.9
const ROW := 5


func _initialize() -> void:
	_take()


func _take() -> void:
	await process_frame
	var out: String = OS.get_cmdline_user_args()[0]
	for name: String in GROUPS:
		var stage := Node3D.new()
		root.add_child(stage)
		_light(stage)
		var ids: Array = GROUPS[name]
		for index in ids.size():
			var model: Node3D = load("res://assets/models/drafts/wilds/%s.glb" % ids[index]).instantiate()
			# Big rocks are shrunk to sit in their cell.
			model.scale = Vector3.ONE * (0.6 if ids[index] in ["cliff_wall", "sea_stack_a", "sea_stack_b", "rock_pillar"] else 1.0 if name != "modelos_vegetacao" else 1.3)
			model.position = Vector3((index % ROW) * CELL, 0, (index / ROW) * CELL * 1.25)
			stage.add_child(model)
			var label := Label3D.new()
			label.text = ids[index]
			label.font_size = 40
			label.pixel_size = 0.0035
			label.modulate = Color("#2B2320")
			label.outline_size = 0
			label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			label.no_depth_test = true
			label.position = model.position + Vector3(0, 0.02, 0.85)
			stage.add_child(label)
		var rows := ceili(ids.size() / float(ROW))
		_view(stage, Vector3(CELL * (ROW - 1) * 0.5, 0.3, CELL * 1.25 * (rows - 1) * 0.5), 9.5, 34.0)
		await _save(out, name)
		stage.free()
	var scene = load("res://scenes/first_island.tscn").instantiate()
	root.add_child(scene)
	scene.set_process(false)
	for step in 700:
		scene.step_now()
	scene.view.weather = &"clear"
	scene.view.daylight = &"day"
	scene._stand(scene.view)
	for frame in 100:
		scene._gloom = 0.0
		scene._draw_between(1.0, 0.2)
		await process_frame
	for layer in scene.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	for name: String in PLACES:
		_view(scene, PLACES[name][0], PLACES[name][1], 40.0)
		await _save(out, name)
	# Footprints: walk him, drawing every step, until a good line of them lies on soft ground.
	for step in 600:
		scene.step_now()
		scene.view.weather = &"clear"
		scene.view.daylight = &"day"
		for part in 4:
			scene._gloom = 0.0
			scene._draw_between((part + 1) / 4.0, 0.125)
		if step > 40 and scene.marks.count().x > 14 and scene.ground.surface_at(Vector2(scene.figure.position.x, scene.figure.position.z)) in ["sand", "trail"]:
			break
	print("marks: ", scene.marks.count())
	# The camera aims at the middle of the line of prints.
	var middle := Vector3.ZERO
	for mark in scene.marks._prints:
		middle += mark.at.origin / scene.marks._prints.size()
	_view(scene, middle, 7.0, 40.0)
	await _save(out, "ilha_pegadas")
	quit(0)


func _light(stage: Node3D) -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color("#DEC690")
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color("#cfe0f2")
	sky.environment.ambient_light_energy = 0.55
	stage.add_child(sky)
	var floor := MeshInstance3D.new()
	floor.mesh = PlaneMesh.new()
	floor.mesh.size = Vector2(60, 60)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color("#DEC690")
	floor.material_override = sand
	stage.add_child(floor)


func _view(parent: Node, at: Vector3, distance: float, lens: float) -> void:
	var camera := Camera3D.new()
	camera.fov = lens
	parent.add_child(camera)
	camera.position = at + Vector3(0, 0.62, 0.78) * distance
	camera.look_at(at)
	camera.current = true


func _save(out: String, name: String) -> void:
	for frame in 5:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
