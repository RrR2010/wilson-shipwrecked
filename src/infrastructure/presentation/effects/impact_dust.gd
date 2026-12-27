extends Node3D

## What rises when something hits the ground: a burst of faceted puffs and a ring
## running outwards. A small pool of bursts is reused, so nothing is made while the
## game runs. Each burst is 11 particles.
##
## Example:
##   var dust := ImpactDust.new()
##   add_child(dust)
##   dust.burst(Vector3(1, 0, 2), Color("#E3CC97"), 1.0)

const Kit = preload("res://src/infrastructure/presentation/effects/effects_kit.gd")

const POOL := 4

## [{"puffs", "ring"}], used in turn.
var _bursts: Array[Dictionary] = []
var _next := 0


func _init() -> void:
	for index in POOL:
		var once := {"one_shot": true, "emitting": false, "explosiveness": 1.0, "local_coords": false}
		var puffs := Kit.particles(Kit.puff(0.13, 6, 3), once.merged({
			"amount": 10, "lifetime": 0.75, "emission_shape": CPUParticles3D.EMISSION_SHAPE_SPHERE, "emission_sphere_radius": 0.12,
			"direction": Vector3.UP, "spread": 85.0, "flatness": 0.75, "initial_velocity_min": 0.9, "initial_velocity_max": 1.9,
			"damping_min": 2.5, "damping_max": 3.5, "gravity": Vector3(0, 0.35, 0), "scale_amount_min": 0.7, "scale_amount_max": 1.3,
			"scale_amount_curve": Kit.grow(1.0, 0.25)}))
		var ring := Kit.particles(Kit.ring(0.14), once.merged({"amount": 1, "lifetime": 0.4, "scale_amount_curve": Kit.grow(0.2, 1.0)}))
		add_child(puffs)
		add_child(ring)
		_bursts.append({"puffs": puffs, "ring": ring})


## A burst on the ground at `at`; `size` 1 is a coconut.
func burst(at: Vector3, colour: Color, size := 1.0) -> void:
	var held := _bursts[_next]
	_next = (_next + 1) % POOL
	var puffs: CPUParticles3D = held.puffs
	var ring: CPUParticles3D = held.ring
	puffs.position = at + Vector3(0, 0.08 * size, 0)
	puffs.scale_amount_min = 0.7 * size
	puffs.scale_amount_max = 1.3 * size
	puffs.color_ramp = Kit.fade([Color(colour, 0.9), Color(colour, 0.0)])
	ring.position = at + Vector3(0, 0.03, 0)
	ring.scale_amount_min = 0.85 * size
	ring.scale_amount_max = 0.85 * size
	ring.color_ramp = Kit.fade([Color(colour.lightened(0.3), 0.8), Color(colour, 0.0)])
	puffs.restart()
	ring.restart()


## Zero stops it in the air, as in a paused game.
func set_time(scale: float) -> void:
	for held in _bursts:
		held.puffs.speed_scale = scale
		held.ring.speed_scale = scale
