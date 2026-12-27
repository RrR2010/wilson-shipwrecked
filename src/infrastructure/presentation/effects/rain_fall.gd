extends Node3D

## Rain around one point: slanted streaks from above and, where they reach the ground,
## opening rings and jumping beads. 580 particles at most, fewer than the 700 drops of
## the rain it replaces.
##
## Example:
##   var rain := RainFall.new()
##   add_child(rain)
##   rain.fall(true, 0.7)      # raining, storm strength 0..1
##   rain.follow(Vector3.ZERO) # call every frame with what the camera watches

const Kit = preload("res://src/infrastructure/presentation/effects/effects_kit.gd")

const HEIGHT := 11.0
const REACH := 14.0
const SPLASH_REACH := 10.0
## Splashes are laid again once the watched point has moved this far.
const RELAY := 2.0

## Height of what rain lands on at a point of the plane; flat ground without one.
var ground_at := Callable()

var _drops: CPUParticles3D
var _rings: CPUParticles3D
var _beads: CPUParticles3D
var _laid := Vector2.INF


func _init() -> void:
	_drops = Kit.particles(Kit.streak(0.015, 0.45), {
		"amount": 440, "lifetime": 0.85, "preprocess": 0.85, "local_coords": false, "particle_flag_align_y": true,
		"emission_shape": CPUParticles3D.EMISSION_SHAPE_BOX, "emission_box_extents": Vector3(REACH, 0.5, REACH),
		"initial_velocity_min": 12.5, "initial_velocity_max": 14.0, "color": Color(0.85, 0.93, 1.0, 0.5)})
	# Splashes are born on points given by follow(), so they stay where they landed.
	var on_points := {"local_coords": false, "emission_shape": CPUParticles3D.EMISSION_SHAPE_POINTS,
		"emission_points": PackedVector3Array([Vector3.ZERO]), "randomness": 1.0}
	_rings = Kit.particles(Kit.ring(0.2), on_points.merged({
		"amount": 100, "lifetime": 0.34, "scale_amount_min": 0.09, "scale_amount_max": 0.17,
		"scale_amount_curve": Kit.grow(0.25, 1.0), "color_ramp": Kit.fade([Color(0.93, 0.98, 1.0, 0.85), Color(0.93, 0.98, 1.0, 0.0)])}))
	_beads = Kit.particles(Kit.puff(0.018), on_points.merged({
		"amount": 40, "lifetime": 0.25, "direction": Vector3.UP, "spread": 40.0,
		"initial_velocity_min": 0.7, "initial_velocity_max": 1.3, "gravity": Vector3(0, -9.0, 0), "color": Color(0.9, 0.97, 1.0, 0.8)}))
	for node in [_drops, _rings, _beads]:
		node.emitting = false
		add_child(node)
	_slant(0.0)


## Starts or stops the rain; `strength` 0..1 leans and hastens it.
func fall(raining: bool, strength := 0.0) -> void:
	_slant(strength)
	for node in [_drops, _rings, _beads]:
		if node.emitting != raining:
			node.emitting = raining


## Keeps the clouds over `at` and the splashes on the ground around it.
func follow(at: Vector3) -> void:
	_drops.position = at + Vector3(0, HEIGHT, 0)
	var flat := Vector2(at.x, at.z)
	if flat.distance_to(_laid) < RELAY:
		return
	_laid = flat
	# A sunflower spiral covers the disc evenly without any random numbers.
	var points := PackedVector3Array()
	for index in 220:
		var point := flat + Vector2.from_angle(index * 2.39996) * SPLASH_REACH * sqrt(index / 220.0)
		var height: float = ground_at.call(point) if ground_at.is_valid() else 0.0
		points.append(Vector3(point.x, height + 0.015, point.y))
	_rings.emission_points = points
	_beads.emission_points = points


## Zero stops it in the air, as in a paused game.
func set_time(scale: float) -> void:
	for node in [_drops, _rings, _beads]:
		node.speed_scale = scale


func _slant(strength: float) -> void:
	_drops.direction = Vector3(0.08 + 0.2 * strength, -1.0, 0.04 * strength).normalized()
