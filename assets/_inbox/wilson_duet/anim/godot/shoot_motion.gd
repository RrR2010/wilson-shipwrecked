extends SceneTree
## Real time frames of every clip as Godot plays it, 18 clips to a page, to check the motion itself.
## Run from the project root with a display:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1320x860 \
##       --script assets/_inbox/wilson_duet/anim/godot/shoot_motion.gd -- <output folder>
##
## Step by step and how it was kept compact:
## 1. one orthographic camera looks down at the game's tilt over a 6 x 3 grid, so no SubViewport is needed;
## 2. each cell holds its own copy of the model and seeks its clip by hand (frame / FPS modulo length + pause);
## 3. a page is saved as `p<page>_<frame>.png`; ffmpeg or Pillow turns a page into a GIF.

const MODEL := "res://assets/models/characters/wilson/wilson.glb"
const COLUMNS: int = 6
const PER_PAGE: int = 18
const FPS: float = 12.0
## Seconds recorded per page and the rest between two repeats of a clip.
const SECONDS: float = 4.0
const REST: float = 0.4


func _initialize() -> void:
	_run.call_deferred()


## Build the grid once per page, then seek and save every frame.
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	_stage()
	var probe: Node = (load(MODEL) as PackedScene).instantiate()
	var names: PackedStringArray = (probe.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).get_animation_list()
	probe.free()
	for page: int in ceili(names.size() / float(PER_PAGE)):
		var holder := Node3D.new()
		root.add_child(holder)
		var cells: Array = []
		for index: int in mini(PER_PAGE, names.size() - page * PER_PAGE):
			# Cells are 2.2 m wide and 2.6 m apart in depth.
			var at := Vector3((index % COLUMNS - 2.5) * 2.2, 0, (index / COLUMNS - 1) * 4.4)
			var model: Node3D = (load(MODEL) as PackedScene).instantiate()
			model.position = at
			model.rotation_degrees.y = 35.0
			holder.add_child(model)
			var tag := Label3D.new()
			tag.text = names[page * PER_PAGE + index]
			tag.position = at + Vector3(0, 0, 0.9)
			tag.pixel_size = 0.007
			tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			tag.no_depth_test = true
			tag.modulate = Color(0.12, 0.08, 0.05)
			tag.outline_size = 0
			holder.add_child(tag)
			cells.append([model.find_children("*", "AnimationPlayer", true, false)[0], names[page * PER_PAGE + index]])
		for frame: int in int(SECONDS * FPS):
			for cell: Array in cells:
				var player: AnimationPlayer = cell[0]
				var length: float = player.get_animation(cell[1]).length
				player.play(cell[1])
				player.seek(minf(fmod(frame / FPS, length + REST), length), true)
				player.pause()
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/p%d_%03d.png" % [out, page, frame])
		print("page %d" % page)
		holder.free()
	quit()


## Sand floor, sun, ambient light and the camera.
func _stage() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(40, 40)
	var sand := StandardMaterial3D.new()
	sand.albedo_color = Color(0.68, 0.57, 0.40)
	plane.material = sand
	ground.mesh = plane
	root.add_child(ground)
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
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 8.6
	var facing := Basis.from_euler(Vector3(deg_to_rad(-30), 0, 0))
	camera.transform = Transform3D(facing, Vector3(0, 0.7, 0.2) + facing.z * 30.0)
	root.add_child(camera)
