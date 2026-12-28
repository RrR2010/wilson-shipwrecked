extends SceneTree
## Frames of the motions that need no skeleton, driven through the game's own DioramaThings: creatures
## walking, flying and pecking, a palm in calm then storm wind, a falling leaf, floating and bouncing things.
## Run from the project root with a display:
##   xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1100x620 \
##       --script docs/design-reviews/side-tasks/motion_shots.gd -- <output folder>
##
## Step by step and how it was kept compact:
## 1. views are written by hand, one each simulation step, exactly as RunView would give them;
## 2. every mover is one entry of MOVERS (kind, start, end, going and resting seconds), no code per creature;
## 3. falls and hops are "happenings" that start at a given second; the sea is everything right of SHORE.

const Things = preload("res://src/infrastructure/presentation/diorama/diorama_things.gd")
const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const FPS: float = 12.0
const SECONDS: float = 10.0
const SHORE: float = 3.4
## kind -> [from, to, seconds it takes, seconds it waits before going]
const MOVERS: Dictionary = {
	"gull": [Vector2(-5.2, -1.6), Vector2(0.4, -1.6), 3.0, 4.0],
	"gerald": [Vector2(-5.0, 0.5), Vector2(-1.8, 0.5), 4.0, 0.5],
	"crab": [Vector2(-4.8, 2.3), Vector2(-2.0, 2.3), 5.0, 1.5],
	"coconut_palm": [Vector2(2.3, 1.6), Vector2(2.3, 1.6), 0.0, 0.0],
	"green_coconut": [Vector2(4.6, -0.4), Vector2(4.6, -0.4), 0.0, 0.0],
	"crate": [Vector2(4.9, 2.4), Vector2(4.9, 2.4), 0.0, 0.0],
}
## kind -> [where it was, where it ends, second it starts, seconds it takes]
const FALLS: Dictionary = {
	"palm_frond": [Vector2(1.0, 0.2), Vector2(0.4, 0.9), 1.0, 3.0],
	"leather_ball": [Vector2(-0.6, 2.2), Vector2(0.8, 2.4), 5.0, 1.6],
}


## The only two things DioramaThings asks of the ground.
class Flat:
	func height_at(_point: Vector2) -> float:
		return 0.0


func _initialize() -> void:
	_run.call_deferred()


## The views of every step, then one picture per frame.
func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	var look := Look.new(JSON.parse_string(FileAccess.get_file_as_string("res://content/diorama_look.json")), null)
	var things := Things.new()
	things.build(look, Flat.new(), [Node3D.new(), Node3D.new()] as Array[Node3D])
	things.surface = func(point: Vector2) -> String: return "sea" if point.x > SHORE else "sand"
	root.add_child(things)
	_stage()
	var step: float = Things.STEP
	var shown: int = -1
	for frame: int in int(SECONDS * FPS):
		var time: float = frame / FPS
		if int(time / step) != shown:
			shown = int(time / step)
			things.show_view(_view(shown * step), _view((shown + 1) * step))
		things.show_between(fmod(time, step) / step, 1.0 / FPS)
		# Calm for the first half, storm for the second.
		look.blow(1.0 if time < SECONDS * 0.5 else 3.6)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/m_%03d.png" % [out, frame])
	quit()


## What a RunView would hold at `time`.
func _view(time: float) -> Dictionary:
	var things: Dictionary = {}
	var happenings: Dictionary = {}
	for kind: String in MOVERS:
		var way: Array = MOVERS[kind]
		var share: float = 0.0 if way[2] == 0.0 else clampf((time - way[3]) / way[2], 0.0, 1.0)
		things[kind] = _thing(kind, (way[0] as Vector2).lerp(way[1], share))
	for kind: String in FALLS:
		var fall: Array = FALLS[kind]
		if time < fall[2]:
			continue
		var done: float = (time - fall[2]) / fall[3]
		things[kind] = _thing(kind, fall[1])
		if done < 1.0:
			happenings[kind] = {"from": fall[0], "share": done, "seconds": fall[3]}
	return {"things": things, "happenings": happenings, "doing": {}}


func _thing(kind: String, at: Vector2) -> Dictionary:
	return {"kind": kind, "at": at, "quantity": null, "shows": RunView.GROUND, "host": ""}


## Sand, a strip of sea, sun and a camera at the game's tilt.
func _stage() -> void:
	for patch: Array in [[Vector3(-8.3, -0.01, 0), Vector2(23.4, 30), Color(0.68, 0.57, 0.40)],
			[Vector3(13.4, Things.SEA_LEVEL, 0), Vector2(20, 30), Color(0.16, 0.55, 0.66)]]:
		var ground := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = patch[1]
		var paint := StandardMaterial3D.new()
		paint.albedo_color = patch[2]
		plane.material = paint
		ground.mesh = plane
		ground.position = patch[0]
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
	camera.size = 7.0
	var facing := Basis.from_euler(Vector3(deg_to_rad(-30), 0, 0))
	camera.transform = Transform3D(facing, Vector3(0, 1.5, 0) + facing.z * 30.0)
	root.add_child(camera)
