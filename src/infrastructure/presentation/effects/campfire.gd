extends Node3D

## A camp fire with its smoke, standing on its own: the game does not use it yet.
## Logs and stones (optional), flames, embers, smoke and one flickering light without
## shadows. 52 particles.
##
## Example:
##   var fire := preload("res://src/infrastructure/presentation/effects/campfire.tscn").instantiate()
##   add_child(fire)
##   fire.set_lit(false)  # put it out; what is in the air fades by itself

const Kit = preload("res://src/infrastructure/presentation/effects/effects_kit.gd")

const LIGHT := 1.6

## Draw the logs and stones too; off when the fire sits on a model of its own.
@export var with_base := true
@export var lit := true

var _flames: CPUParticles3D
var _embers: CPUParticles3D
var _smoke: CPUParticles3D
var _light := OmniLight3D.new()
var _time := 0.0


func _ready() -> void:
	if with_base:
		_base()
	var sphere := {"emission_shape": CPUParticles3D.EMISSION_SHAPE_SPHERE, "direction": Vector3.UP}
	_flames = Kit.particles(Kit.tongue(0.1, 0.3), sphere.merged({
		"position": Vector3(0, 0.2, 0), "amount": 26, "lifetime": 0.65, "preprocess": 0.65, "emission_sphere_radius": 0.14,
		"spread": 7.0, "initial_velocity_min": 0.3, "initial_velocity_max": 0.65, "gravity": Vector3(0, 0.6, 0),
		"scale_amount_min": 0.8, "scale_amount_max": 1.35, "scale_amount_curve": Kit.grow(1.0, 0.15),
		"color_ramp": Kit.fade([Color("#FFF3AE"), Color("#FFB02E"), Color("#F0621F"), Color(0.7, 0.15, 0.08, 0.0)])}))
	_embers = Kit.particles(Kit.puff(0.018), sphere.merged({
		"position": Vector3(0, 0.3, 0), "amount": 10, "lifetime": 1.5, "randomness": 1.0, "emission_sphere_radius": 0.1,
		"spread": 25.0, "initial_velocity_min": 0.5, "initial_velocity_max": 1.2, "gravity": Vector3(0.1, 0.1, 0),
		"color_ramp": Kit.fade([Color("#FFD45C"), Color("#FF6A21"), Color(1.0, 0.3, 0.1, 0.0)])}))
	_smoke = Kit.particles(Kit.puff(0.17, 6, 3), sphere.merged({
		"position": Vector3(0, 0.75, 0), "amount": 16, "lifetime": 3.4, "preprocess": 3.4, "emission_sphere_radius": 0.08,
		"spread": 9.0, "initial_velocity_min": 0.35, "initial_velocity_max": 0.55, "gravity": Vector3(0.11, 0.04, 0.03),
		"scale_amount_min": 0.8, "scale_amount_max": 1.5, "scale_amount_curve": Kit.grow(0.3, 1.0),
		"color_ramp": Kit.fade([Color(0.38, 0.36, 0.36, 0.0), Color(0.5, 0.49, 0.5, 0.5), Color(0.72, 0.73, 0.76, 0.0)])}))
	for node in [_flames, _embers, _smoke]:
		add_child(node)
	_light.position.y = 0.55
	_light.light_color = Color("#FF9A3C")
	_light.omni_range = 4.0
	add_child(_light)
	set_lit(lit)


func set_lit(value: bool) -> void:
	lit = value
	for node in [_flames, _embers, _smoke]:
		if node != null:
			node.emitting = lit
	_light.visible = lit


func _process(delta: float) -> void:
	# Two sines of unrelated periods read as a flicker.
	_time += delta
	_light.light_energy = LIGHT * (1.0 + 0.16 * sin(_time * 11.3) + 0.1 * sin(_time * 23.7))


## Five logs leaning together inside a ring of eight stones.
func _base() -> void:
	var log_mesh := CylinderMesh.new()
	log_mesh.top_radius = 0.05
	log_mesh.bottom_radius = 0.065
	log_mesh.height = 0.55
	log_mesh.radial_segments = 6
	log_mesh.rings = 0
	var stone := SphereMesh.new()
	stone.radius = 0.11
	stone.height = 0.16
	stone.radial_segments = 6
	stone.rings = 2
	for index in 5:
		var turn := Basis(Vector3.UP, index * TAU / 5.0)
		_solid(log_mesh, Color("#7A5232"), Transform3D(turn * Basis(Vector3.RIGHT, -0.95), turn * Vector3(0, 0.17, 0.17)))
	for index in 8:
		var turn := Basis(Vector3.UP, index * TAU / 8.0)
		_solid(stone, Color("#8E8B86"), Transform3D(turn.scaled(Vector3.ONE * (0.85 + 0.3 * (index % 3) / 2.0)), turn * Vector3(0, 0.05, 0.42)))


func _solid(mesh: Mesh, colour: Color, at: Transform3D) -> void:
	var shown := MeshInstance3D.new()
	shown.mesh = mesh
	shown.transform = at
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 1.0
	shown.material_override = paint
	add_child(shown)
