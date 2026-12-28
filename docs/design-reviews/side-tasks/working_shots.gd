extends SceneTree

## Renders one working thing frame by frame, for the review GIFs. Needs a renderer:
##   <godot> --path . --rendering-driver vulkan --script res://docs/design-reviews/side-tasks/working_shots.gd -- <kind> <folder>

const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const Working = preload("res://src/infrastructure/presentation/diorama/diorama_working.gd")
const FPS := 15
const FRAMES := 66
## kind -> [act, pose, in hand, walking, raining, from second, to second, camera distance]
const SCRIPTS := {
	"suitcase_luggage": ["look_into", &"lean_in", false, false, false, 0.6, 2.8, 1.25],
	"umbrella_found": ["", &"stand", true, false, true, 0.6, 2.9, 1.8],
	"bucket": ["", &"stand", true, true, false, 0.5, 2.4, 1.05],
	"hammock": ["sleep", &"sit", false, false, false, 0.8, 3.0, 3.5],
}


func _initialize() -> void:
	var kind: String = OS.get_cmdline_user_args()[0]
	var folder: String = OS.get_cmdline_user_args()[1]
	var said: Array = SCRIPTS[kind]
	var look := Look.new(JSON.parse_string(FileAccess.get_file_as_string("res://content/diorama_look.json")), null)
	root.size = Vector2i(480, 360)
	var stage := Node3D.new()
	root.add_child(stage)
	var thing: Node3D = look.build(kind, 0)
	thing.rotation_degrees.y = {"hammock": 0.0, "bucket": 115.0}.get(kind, 160.0)
	stage.add_child(thing)
	_light(stage)
	var eye := Camera3D.new()
	eye.fov = 45.0
	var height := 0.45 if kind == "hammock" else (0.3 if kind == "umbrella_found" else 0.18)
	eye.position = Vector3(0, height, 0) + Vector3(0, sin(deg_to_rad(34)), cos(deg_to_rad(34))) * float(said[7])
	eye.rotation_degrees.x = -34.0
	stage.add_child(eye)
	var sitter: Node3D = null
	if kind == "hammock":
		sitter = (load("res://assets/models/characters/wilson/wilson.glb") as PackedScene).instantiate()
		stage.add_child(sitter)
		var player: AnimationPlayer = sitter.find_children("*", "AnimationPlayer", true, false)[0]
		player.get_animation("sit_idle").loop_mode = Animation.LOOP_LINEAR
		player.play("sit_idle")
	var works = Working.new(thing.get_meta("joints"), thing)
	DirAccess.make_dir_recursive_absolute(folder)
	for frame in FRAMES:
		var second := frame / float(FPS)
		var active: bool = second >= said[5] and second < said[6]
		works.drive(active, said[0] if active else "", said[1] if active else &"stand", said[2] and active, said[3] and active,
				said[4] and active, false)
		works.advance(1.0 / FPS)
		if sitter != null:
			sitter.visible = active
			var seat: Vector3 = thing.transform * (look.seat(kind, 0) as Vector3)
			sitter.position = seat - Vector3(0, works.seat_drop(seat.y), 0)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%03d.png" % [folder, frame])
	quit()


## The game's day: sand, a warm sun and blue light from the sky.
func _light(stage: Node3D) -> void:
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
