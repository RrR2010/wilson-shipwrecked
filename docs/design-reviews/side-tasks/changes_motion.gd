extends SceneTree

## Frames of the three change marks (broke, dried, sprouted), side by side, for the review GIF.
##   <godot> --path . --rendering-driver vulkan --script res://docs/design-reviews/side-tasks/changes_motion.gd -- <folder>

const Effects = preload("res://src/infrastructure/presentation/effects/diorama_effects.gd")
const FPS := 15
const FRAMES := 36


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	var stage := Node3D.new()
	root.add_child(stage)
	var effects := Effects.new()
	stage.add_child(effects)
	effects.air.set_process(false)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	eye.size = 2.6
	eye.position = Vector3(0, 0.35, 0) + Vector3(0, sin(deg_to_rad(34)), cos(deg_to_rad(34))) * 8.0
	eye.rotation_degrees.x = -34.0
	stage.add_child(eye)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	stage.add_child(sun)
	var sand := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#C9B27C")
	plane.material = paint
	sand.mesh = plane
	stage.add_child(sand)
	var marks := {"quebrou": "broke", "secou": "dried", "brotou": "sprouted"}
	var x := -1.5
	for name in marks:
		var label := Label3D.new()
		label.text = name
		label.font_size = 48
		label.pixel_size = 0.0035
		label.modulate = Color("#2b2320")
		label.outline_size = 0
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = Vector3(x, 0.16, 0.75)
		stage.add_child(label)
		x += 1.5
	DirAccess.make_dir_recursive_absolute(folder)
	for frame in FRAMES:
		if frame == 3:
			x = -1.5
			for name in marks:
				effects.air.change(marks[name], Vector3(x, 0, 0))
				x += 1.5
		effects.air.advance(1.0 / FPS)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%03d.png" % [folder, frame])
	quit()
