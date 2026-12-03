extends SceneTree

const Atmosphere = preload("res://tools/living_simulation/living_simulation_atmosphere.gd")
const Scene = preload("res://tools/living_simulation/living_simulation.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := Scene.instantiate()
	root.add_child(scene)
	# Render deterministic observations without advancing the simulation clock.
	var projection := scene.get_node("WorldProjection")
	projection.set_process(false)
	await process_frame
	var atmosphere := scene.get_node_or_null("DioramaAtmosphere") as Node3D
	if atmosphere == null:
		_fail("The real F6 scene must mount the weather presentation")
		return
	var light := scene.get_node("DirectionalLight3D") as DirectionalLight3D
	var environment := (scene.get_node("WorldEnvironment") as WorldEnvironment).environment
	var shelter := scene.get_node("Shelter") as Node3D
	var streaks := atmosphere.get_node("RainStreaks") as MultiMeshInstance3D
	var ripples := atmosphere.get_node("RainWaterRipples") as MultiMeshInstance3D
	var flecks := atmosphere.get_node("ShelterFinishFlecks") as MultiMeshInstance3D
	var ring := atmosphere.get_node("ShelterFinishDustRing") as MeshInstance3D
	atmosphere.project({"weather": &"clear", "project_contributions": 99}, 0.06, shelter.global_position)
	var sunlit := light.light_energy
	if streaks.visible or ripples.visible or ring.visible or sunlit < 1.0:
		_fail("A clear scene should be warm and dry without a finish effect")
		return
	atmosphere.project({"weather": &"rain", "project_contributions": 99}, 0.06, shelter.global_position)
	if light.light_energy < 0.85 or light.light_energy >= sunlit:
		_fail("Lighting must crossfade rather than snap at the weather boundary")
		return
	for _i in range(22):
		atmosphere.project({"weather": &"rain", "project_contributions": 99}, 0.06, shelter.global_position)
	if not streaks.visible or not ripples.visible or light.light_energy > 0.6 or environment.fog_density < 0.005:
		_fail("Rain should produce visible precipitation and cooler diffuse light")
		return
	if streaks.multimesh.instance_count < 100:
		_fail("Rain should visibly cover the island rather than a few marked spots")
		return
	atmosphere.project({"weather": &"rain", "project_contributions": 100}, 0.06, shelter.global_position)
	if not flecks.visible or not ring.visible or not is_equal_approx(ring.global_position.x, shelter.global_position.x):
		_fail("The shelter completion beat should start at the shelter anchor")
		return
	for _i in range(30):
		atmosphere.project({"weather": &"rain", "project_contributions": 100}, 0.06, shelter.global_position)
	if flecks.visible or ring.visible:
		_fail("A completed shelter cannot repeatedly fire the same burst")
		return
	for _i in range(32):
		atmosphere.project({"weather": &"clear", "project_contributions": 100}, 0.06, shelter.global_position)
	if streaks.visible or ripples.visible or not is_equal_approx(light.light_energy, sunlit):
		_fail("Returning to clear must clear rain and restore the light")
		return

	# A scene restored after completion must not pretend it finished just now.
	var restored := Atmosphere.new()
	scene.add_child(restored)
	restored.mount(null, null)
	restored.project({"weather": &"clear", "project_contributions": 100}, 0.06, shelter.global_position)
	if restored.get_node("ShelterFinishDustRing").visible:
		_fail("An already complete initial snapshot must not emit a new finish effect")
		return
	print("PASS living_simulation_atmosphere_test")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
