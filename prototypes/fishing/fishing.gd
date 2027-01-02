extends Node3D
## Fishing prototype, presentation only: Wilson casts, waits, gets a bite and pulls, on a loop.
## Nothing here reads or changes the simulation.
##
## How it works and how it was kept compact (step by step):
## 1. one clock drives everything; `PHASES` says which clip plays from which second;
## 2. the pole follows the right hand through its ANCHOR_GRIP, so any clip can hold it;
## 3. the line is not a model: a ribbon rebuilt every frame from the pole tip to the float, on a curve that sags;
## 4. the float is a function of the clock: held, flying on an arc, bobbing, dipping, pulled back.
##
## Example (record 11 seconds to a video):
##     godot --path prototypes/fishing --write-movie fishing.avi --fixed-fps 30 --quit-after 330

## [start second, clip] in order; the loop restarts at LOOP.
const PHASES: Array = [[0.0, "fish_wait"], [0.8, "fish_cast"], [2.4, "fish_wait"], [6.4, "fish_bite"], [7.2, "fish_pull"], [9.6, "fish_wait"]]
const LOOP: float = 11.0
const RELEASE: float = 0.8 + 1.6 * 0.54  # The pole flicks forward.
const LANDED: float = RELEASE + 0.75
const BITE: float = 6.4
const PULL: float = 7.2
const BACK: float = 9.6  # The float is out of the water again, by the pole tip.
const WATER: float = -0.05
const TARGET: Vector3 = Vector3(0.0, WATER, 3.7)

var _clock: float = 0.0
var _playing: String = ""
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _hand: int
## The right hand's grip frame at rest, in skeleton space.
var _rest_grip: Transform3D
var _rod: Node3D
var _float: Node3D
var _line := ImmediateMesh.new()
var _rings: Array[MeshInstance3D] = []
var _camera := Camera3D.new()


func _ready() -> void:
	_stage()
	var wilson: Node3D = _model("wilson_fishing")
	_skeleton = wilson.find_children("*", "Skeleton3D", true, false)[0]
	_player = wilson.find_children("*", "AnimationPlayer", true, false)[0]
	_player.get_animation("fish_wait").loop_mode = Animation.LOOP_LINEAR
	_hand = _skeleton.find_bone("RightHand")
	# Palm centre from the model's own socket; fingers point to -X and the thumb to +Z at rest.
	var socket: Node3D = wilson.find_child("SOCKET_HAND_R", true, false)
	_skeleton.reset_bone_poses()
	var palm: Vector3 = _skeleton.global_transform.affine_inverse() * socket.global_position
	_rest_grip = _frame(palm, Vector3.BACK, Vector3.LEFT)
	_rod = _model("fishing_rod")
	_float = _model("fishing_float")
	# A bit bigger than the model, so it still reads when Wilson is small on a phone.
	_float.scale = Vector3.ONE * 1.6
	var line := MeshInstance3D.new()
	line.mesh = _line
	line.material_override = _flat(Color("#4d3d24"))
	add_child(line)


func _process(delta: float) -> void:
	_clock = fmod(_clock + delta, LOOP)
	var phase: Array = PHASES.filter(func(entry: Array) -> bool: return entry[0] <= _clock).back()
	if phase[1] != _playing:
		_playing = phase[1]
		_player.play(_playing, 0.2)
	_player.advance(0.0)
	_hold_rod()
	var tip: Vector3 = (_rod.find_child("SOCKET_ATTACHMENT_01", true, false) as Node3D).global_position
	var sag: float = _move_float(tip)
	_draw_line(tip, (_float.find_child("SOCKET_ATTACHMENT_01", true, false) as Node3D).global_position, sag)
	_splash()


## A frame whose Y is the working face (fingers) and whose Z is the handle towards its tip (thumb).
func _frame(at: Vector3, tip: Vector3, face: Vector3) -> Transform3D:
	return Transform3D(Basis(face.cross(tip), face, tip).orthonormalized(), at)


## Puts the pole's ANCHOR_GRIP on the hand. Blender's local +Z and +Y arrive in Godot as +Y and -Z.
func _hold_rod() -> void:
	var anchor: Node3D = _rod.find_child("ANCHOR_GRIP", true, false)
	var local: Transform3D = _rod.global_transform.affine_inverse() * anchor.global_transform
	var grip: Transform3D = _frame(local.origin, local.basis.y, -local.basis.z)
	var moved: Transform3D = _skeleton.get_bone_global_pose(_hand) * _skeleton.get_bone_global_rest(_hand).affine_inverse()
	_rod.global_transform = _skeleton.global_transform * moved * _rest_grip * grip.affine_inverse()


## Places the float for this instant and returns how much the line hangs, in metres.
func _move_float(tip: Vector3) -> float:
	# Hanging under the pole tip before the cast and after it comes back.
	var hanging: Vector3 = tip + Vector3(0.0, -0.55, 0.02 * sin(_clock * 3.0))
	var at: Vector3 = hanging
	var sag: float = 0.0
	if _clock >= RELEASE and _clock < LANDED:
		var share: float = (_clock - RELEASE) / (LANDED - RELEASE)
		at = hanging.lerp(TARGET, share) + Vector3.UP * sin(share * PI) * 1.1
		sag = 0.15
	elif _clock >= LANDED and _clock < PULL:
		at = TARGET + Vector3.UP * (0.012 * sin((_clock - LANDED) * 3.4) - 0.015)
		sag = lerpf(0.15, 0.55, smoothstep(LANDED, LANDED + 0.8, _clock))
		if _clock >= BITE:
			# Two sharp dips, then held under.
			at.y -= 0.11 * maxf(absf(sin((_clock - BITE) * 11.0)), smoothstep(BITE + 0.5, PULL, _clock))
			sag = 0.04
	elif _clock >= PULL and _clock < BACK:
		var share: float = smoothstep(PULL, BACK, _clock)
		# Dragged towards the shore, then lifted out of the water.
		at = TARGET.lerp(Vector3(0.0, WATER, 1.6), minf(share * 1.6, 1.0)).lerp(hanging, smoothstep(0.6, 1.0, share))
		sag = 0.02
	_float.global_position = at - Vector3(0.0, 0.06, 0.0)
	_float.rotation.z = 0.12 * sin(_clock * 2.7)
	return sag


## Rebuilds the line as a thin ribbon facing the camera, along a curve whose middle hangs `sag` metres.
func _draw_line(from: Vector3, to: Vector3, sag: float) -> void:
	var middle: Vector3 = from.lerp(to, 0.5) + Vector3.DOWN * sag * 2.0
	_line.clear_surfaces()
	_line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var last: Vector3 = from
	for step: int in range(1, 25):
		var share: float = step / 24.0
		var point: Vector3 = from.lerp(middle, share).lerp(middle.lerp(to, share), share)
		# Slack line lies on the water instead of going under it.
		if to.y > WATER - 0.02:
			point.y = maxf(point.y, WATER + 0.008)
		var side: Vector3 = (point - last).cross(_camera.global_position - point).normalized() * 0.007
		if step == 1:
			_line.surface_add_vertex(from - side)
			_line.surface_add_vertex(from + side)
		_line.surface_add_vertex(point - side)
		_line.surface_add_vertex(point + side)
		last = point
	_line.surface_end()


## Three rings that open on the water when the float lands, on each dip and when it leaves.
func _splash() -> void:
	var starts: Array = [LANDED, BITE, PULL]
	for index: int in 3:
		var age: float = _clock - starts[index]
		var ring: MeshInstance3D = _rings[index]
		ring.visible = age >= 0.0 and age < 0.9
		ring.scale = Vector3(1.0, 0.15, 1.0) * (0.3 + age * 1.6)
		ring.transparency = clampf(age / 0.9, 0.0, 1.0)


func _model(file: String) -> Node3D:
	var made: Node3D = (load("res://models/%s.glb" % file) as PackedScene).instantiate()
	add_child(made)
	return made


func _flat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material


## Sand, sea, the game's day light, the camera and the splash rings.
func _stage() -> void:
	var sand := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(30.0, 0.4, 16.0)
	sand.mesh = box
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#d9bd82")
	paint.roughness = 1.0
	sand.material_override = paint
	sand.position = Vector3(0.0, -0.2, -7.0)
	add_child(sand)
	# The sea is a grid whose red channel grows with the distance from the shore, as its shader expects.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array[float] = [0.85, 1.3, 1.9, 2.8, 4.0, 6.0, 10.0, 24.0]
	for row: int in rows.size() - 1:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			var z: float = rows[row + corner.y]
			surface.set_color(Color(clampf((z - 0.85) / 7.0, 0.0, 1.0), 0.0, 0.0))
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(-20.0 + 40.0 * corner.x, WATER, z))
	var sea := MeshInstance3D.new()
	sea.mesh = surface.commit()
	var water := ShaderMaterial.new()
	water.shader = load("res://sea.gdshader")
	sea.material_override = water
	add_child(sea)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#12475c")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#cfe0f2")
	sky.ambient_light_energy = 0.27
	sky.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#fff0d2")
	sun.light_energy = 0.42
	sun.rotation_degrees = Vector3(-52.0, -38.0, 0.0)
	sun.shadow_enabled = true
	add_child(sun)
	# Side on and a little from above, so the cast crosses the screen.
	_camera.fov = 42.0
	add_child(_camera)
	_camera.look_at_from_position(Vector3(-5.6, 4.1, 4.4), Vector3(0.0, 0.8, 1.6))
	for index: int in 3:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.2
		torus.outer_radius = 0.24
		ring.mesh = torus
		ring.material_override = _flat(Color("#eef9f6"))
		(ring.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ring.position = Vector3(TARGET.x, WATER + 0.01, TARGET.z if index < 2 else 2.9)
		add_child(ring)
		_rings.append(ring)
