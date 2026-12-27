extends Node3D

## Running water of a spring, in the model's own units: drops falling from the spout,
## rings spreading on the pool and beads jumping where they meet. 23 particles.
##
## Example: add_child(SpringWater.new(Vector3(0, 0.345, 0.32), Vector3(0, 0.128, 0.2)))

const Kit = preload("res://src/infrastructure/presentation/effects/effects_kit.gd")


func _init(spout := Vector3(0, 0.345, 0.32), pool := Vector3(0, 0.128, 0.2), water := Color("#BFEAF2")) -> void:
	# Whoever runs the clock finds every water by this group.
	add_to_group(&"water_effects")
	# Time and reach of the fall from the spout to the pool under a gentle gravity.
	var pull := 2.0
	var time := sqrt(2.0 * maxf(spout.y - pool.y, 0.01) / pull)
	var across := Vector3(pool.x - spout.x, 0, pool.z - spout.z) / time
	# The stream: small drops that keep leaving the spout.
	add_child(Kit.particles(Kit.puff(0.016), {
		"position": spout, "amount": 14, "lifetime": time, "preprocess": time,
		"direction": across.normalized(), "initial_velocity_min": across.length(), "initial_velocity_max": across.length(),
		"gravity": Vector3(0, -pull, 0), "scale_amount_min": 0.7, "scale_amount_max": 1.2, "color": water}))
	# Rings that open and vanish on the still surface.
	add_child(Kit.particles(Kit.ring(0.12), {
		"position": pool, "amount": 3, "lifetime": 1.5, "preprocess": 1.5,
		"scale_amount_min": 0.24, "scale_amount_max": 0.24, "scale_amount_curve": Kit.grow(0.25, 1.0),
		"color_ramp": Kit.fade([water.darkened(0.3), Color(water.darkened(0.15), 0.0)])}))
	# Beads thrown up where the stream lands.
	add_child(Kit.particles(Kit.puff(0.012), {
		"position": pool, "amount": 6, "lifetime": 0.32, "randomness": 0.6,
		"direction": Vector3.UP, "spread": 55.0, "initial_velocity_min": 0.25, "initial_velocity_max": 0.5,
		"gravity": Vector3(0, -2.6, 0), "color": water}))
