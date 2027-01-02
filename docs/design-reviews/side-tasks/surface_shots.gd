extends SceneTree

## The review sheet of the surface states: existing models (rows) dry and in each state.
## Needs a renderer:
##   <godot> --path . --rendering-driver vulkan --script res://docs/design-reviews/side-tasks/surface_shots.gd -- <out.png>

const SurfaceState = preload("res://src/infrastructure/presentation/diorama/surface_state.gd")
## model -> scale, so that small and large ones read alike
const MODELS := {"crate/crate": 0.9, "castaway/bench_simple": 0.75, "castaway/garment_cloth_basic": 1.5,
		"castaway/fish_food_small_medium": 2.6, "castaway/tool_head_heavy_stone": 3.2, "castaway/bucket": 1.7}
const NAMES := ["seco", "molhado", "podre", "sujo", "queimado", "gasto"]
const GAP := Vector2(1.25, 1.4)


func _initialize() -> void:
	root.size = Vector2i(1500, 1350)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var stage := Node3D.new()
	root.add_child(stage)
	var row := 0
	for path in MODELS:
		var states: Array = [&""] + SurfaceState.STATES
		for column in states.size():
			var model: Node3D = (load("res://assets/models/drafts/%s.glb" % path) as PackedScene).instantiate()
			model.scale = Vector3.ONE * float(MODELS[path])
			model.position = Vector3((column - 2.5) * GAP.x, 0, (row - 2.5) * GAP.y)
			model.rotation_degrees.y = 160.0
			stage.add_child(model)
			SurfaceState.lay(model, states[column])
			if row == 0:
				var label := Label3D.new()
				label.text = NAMES[column]
				label.font_size = 64
				label.pixel_size = 0.003
				label.modulate = Color("#2b2320")
				label.outline_size = 0
				label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				label.position = Vector3((column - 2.5) * GAP.x, 0.1, -4.85)
				stage.add_child(label)
		row += 1
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 8.2
	eye.position = Vector3(0, sin(deg_to_rad(40)), cos(deg_to_rad(40))) * 20.0 + Vector3(0, 0.1, -0.3)
	eye.rotation_degrees.x = -40.0
	stage.add_child(eye)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("#fff0d2")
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
	var sand := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#DEC690")
	paint.roughness = 1.0
	plane.material = paint
	sand.mesh = plane
	sand.position.y = -0.002
	stage.add_child(sand)
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
