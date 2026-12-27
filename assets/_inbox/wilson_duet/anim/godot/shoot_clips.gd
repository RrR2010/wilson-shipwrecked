extends SceneTree
## Sheet of the second batch as the game shows it: the model that the game loads, the game's tilt, distance and light
## level, with Wilson about 150 px tall. Run from the project root, with a display (xvfb-run on a server):
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 230x230 \
##       --script assets/_inbox/wilson_duet/anim/godot/shoot_clips.gd -- <output.png>
##
## Step by step: one camera at the game's distance (10 m picture, lens 55) narrowed to a 2.6 m tall picture, so the
## perspective is the game's; for every clip seek four moments, grab the window and paste it in a row of the sheet.

const MODEL := "res://assets/models/characters/wilson/wilson.glb"
const CELL: int = 230
## Metres of one cell, tilt and lens of the game camera (diorama_camera.gd and diorama_look.json).
const PICTURE: float = 2.6
const TILT: float = 30.0
const GAME_PICTURE: float = 10.0
const GAME_LENS: float = 55.0
## Clip -> the four normalised moments shown.
const SHOTS: Dictionary[String, Array] = {
	"shrug": [0.0, 0.32, 0.5, 0.64], "laugh_short": [0.1, 0.22, 0.32, 0.82], "laugh_long": [0.13, 0.45, 0.63, 0.85],
	"hit_head": [0.07, 0.28, 0.5, 0.8], "tumble": [0.1, 0.19, 0.3, 0.55], "throw": [0.22, 0.36, 0.5, 0.64],
	"embarrassed": [0.14, 0.34, 0.55, 0.75], "relief": [0.22, 0.5, 0.7, 0.82], "sniff": [0.22, 0.34, 0.5, 0.82],
	"touch": [0.22, 0.5, 0.62, 0.74], "slam": [0.14, 0.4, 0.5, 0.82], "dance": [0.0, 0.125, 0.25, 0.625],
	"stand_up": [0.0, 0.42, 0.66, 0.85], "get_up": [0.0, 0.18, 0.52, 0.86], "walk_neutral": [0.0, 0.25, 0.5, 0.75],
}


func _initialize() -> void:
	_run.call_deferred()


## Build the little stage, shoot every clip and save the sheet.
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(CELL, CELL)
	var model: Node3D = (load(MODEL) as PackedScene).instantiate()
	model.rotation_degrees.y = 30.0
	root.add_child(model)
	_stage()
	var player: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	var label := Label.new()
	label.position = Vector2(8, 6)
	label.add_theme_color_override("font_color", Color(0.12, 0.08, 0.05))
	root.add_child(label)
	# Two clips to a row, four moments each.
	var sheet := Image.create(CELL * 8, CELL * ceili(SHOTS.size() / 2.0), false, Image.FORMAT_RGB8)
	sheet.fill(Color(0.91, 0.76, 0.52))
	var index: int = 0
	for clip: String in SHOTS:
		for column: int in 4:
			player.play(clip)
			player.seek(float(SHOTS[clip][column]) * player.get_animation(clip).length, true)
			player.pause()
			label.text = clip if column == 0 else ""
			await process_frame
			await RenderingServer.frame_post_draw
			var shot: Image = root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(shot, Rect2i(0, 0, CELL, CELL), Vector2i((index % 2 * 4 + column) * CELL, index / 2 * CELL))
		print("shot %s" % clip)
		index += 1
	sheet.save_png(out)
	quit()


## Sand floor, one sun, soft ambient light and the camera.
func _stage() -> void:
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(12, 12)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.68, 0.57, 0.40)
	plane.material = sand
	floor_mesh.mesh = plane
	root.add_child(floor_mesh)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.8
	root.add_child(sun)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.62, 0.78, 0.82)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.8, 0.78, 0.72)
	world.environment.ambient_light_energy = 0.4
	root.add_child(world)
	var camera := Camera3D.new()
	var away: float = GAME_PICTURE * 0.5 / tan(deg_to_rad(GAME_LENS * 0.5))
	camera.fov = rad_to_deg(2.0 * atan(PICTURE * 0.5 / away))
	var facing := Basis.from_euler(Vector3(deg_to_rad(-TILT), 0, 0))
	camera.transform = Transform3D(facing, Vector3(0, 0.85, 0) + facing.z * away)
	root.add_child(camera)
