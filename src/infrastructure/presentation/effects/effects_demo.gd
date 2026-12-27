extends Node3D

## Every effect side by side: the water, the fire, a thing that keeps falling and, on
## demand, rain. Which models it shows is in the "demo" block of effects.json. Keys: R rain, F fire, Space drop. With `-- --out=<folder>` it
## takes the pictures itself and quits:
##   <godot> --path . --fixed-fps 60 res://src/infrastructure/presentation/effects/effects_demo.tscn -- --out=temp/vfx

const Effects = preload("res://src/infrastructure/presentation/effects/diorama_effects.gd")
const Fire = preload("res://src/infrastructure/presentation/effects/fire.tscn")

const FALL_FROM := 2.4
const FALL_EVERY := 1.6

var effects := Effects.new()
var fire: Node3D
var raining := false
var _faller: Node3D
var _eye := Camera3D.new()
var _clock := 0.0


func _ready() -> void:
	_set_stage()
	add_child(effects)
	# The water's model at the scale the game gives it, dressed as the game dresses it.
	var water: Dictionary = effects.data["demo"]["water"]
	var source: Node3D = load(water["model"]).instantiate()
	source.position = Vector3(-2.4, 0, 0)
	source.scale = Vector3.ONE * float(water["scale"])
	source.rotation_degrees.y = float(water["facing"])
	add_child(source)
	effects.dress(source, water["kind"], 1.0)
	fire = Fire.instantiate()
	add_child(fire)
	_faller = load(effects.data["demo"]["faller"]).instantiate()
	_faller.position = Vector3(2.3, FALL_FROM, 0.3)
	add_child(_faller)
	_look_from(Vector3(0, 0.5, 0), 6.2)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			_take(argument.trim_prefix("--out="))


func _process(delta: float) -> void:
	# The thing drops under gravity, lands, rests and starts again from above.
	var before := _clock
	_clock = fmod(_clock + delta, FALL_EVERY)
	var height := maxf(FALL_FROM - 4.9 * _clock * _clock, 0.0)
	if height == 0.0 and (_faller.position.y > 0.0 or _clock < before):
		effects.land(_faller.position * Vector3(1, 0, 1), "sand")
	_faller.position.y = height
	effects.weather(raining, 0.7, Vector3.ZERO, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_R:
				raining = not raining
			KEY_F:
				fire.set_lit(not fire.lit)
			KEY_SPACE:
				_clock = 0.0
				_faller.position.y = FALL_FROM


## Sand, sun and sky like the island by day, dimmer so that pale effects read.
func _set_stage() -> void:
	var world := WorldEnvironment.new()
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color("#9fd3d8")
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color("#cfe0f2")
	sky.ambient_light_energy = 0.3
	sky.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = sky
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color("#fff0d2")
	sun.shadow_enabled = true
	sun.light_energy = 0.6
	add_child(sun)
	var sand := MeshInstance3D.new()
	sand.mesh = PlaneMesh.new()
	sand.mesh.size = Vector2(40, 40)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("#8F7648")
	sand.material_override = paint
	add_child(sand)
	add_child(_eye)


## The game's kind of view: from above, at `distance` from `at`.
func _look_from(at: Vector3, distance: float) -> void:
	_eye.fov = 45.0
	_eye.position = at + Vector3(0, 0.55, 0.83).normalized() * distance
	_eye.look_at(at)


func _take(folder: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	get_window().size = Vector2i(1280, 720)
	# [name, looked at, distance, raining, seconds since the drop]
	for shot in [["demo_day", Vector3(0, 0.5, 0), 6.2, false, 0.9], ["water", Vector3(-2.4, 0.4, 0), 2.6, false, 0.3],
			["fire", Vector3(0, 0.7, 0), 3.0, false, 0.3], ["dust", Vector3(2.3, 0.2, 0.3), 2.8, false, 0.88],
			["demo_rain", Vector3(0, 0.5, 0), 6.2, true, 0.9]]:
		_look_from(shot[1], shot[2])
		raining = shot[3]
		# Let the particles fill the air, then wait for the moment of the fall.
		await get_tree().create_timer(2.5).timeout
		_clock = 0.0
		_faller.position.y = FALL_FROM
		await get_tree().create_timer(shot[4]).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, shot[0]])
	get_tree().quit()
