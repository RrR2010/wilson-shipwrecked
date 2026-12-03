extends SceneTree

const SCENE := preload("res://tools/living_simulation/living_simulation.tscn")
const Island = preload("res://tools/living_simulation/living_simulation_island_visual.gd")
const Crab = preload("res://tools/living_simulation/living_simulation_shore_crab.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var diorama := SCENE.instantiate()
	root.add_child(diorama)
	for frame in 120:
		if diorama.is_live():
			break
		await physics_frame
	if not diorama.is_live():
		_fail("The real diorama must boot before testing its scenery")
		return
	diorama.process_mode = Node.PROCESS_MODE_DISABLED
	var island := diorama.get_node("IslandArt") as Island
	var grove := island.get_node("IslandGrove")
	var canopy := grove.get_node("GroveCanopyAndUnderstory") as MeshInstance3D
	var solid := grove.get_node("GroveTrunksAndStones") as MeshInstance3D
	if canopy.mesh.get_surface_count() != 1 or solid.mesh.get_surface_count() != 1:
		_fail("The living backdrop should batch rigid and flexible scenery separately")
		return
	var palm := diorama.get_node("Palm") as Node3D
	var rocks := diorama.get_node("RockCluster") as Node3D
	if palm.position != Vector3(-7.5, 0.0, 3.8) or rocks.position != Vector3(-1.6, 0.15, -5.2):
		_fail("Existing scene anchors must not move when their primitive art is swapped")
		return
	if palm.get_node("LeafA").visible or rocks.get_node("RockA").visible:
		_fail("The original primitive art should not remain visible under the new art")
		return
	if not island.find_children("*", "CollisionObject3D", true, false).is_empty():
		_fail("Backdrop and shore fauna must not acquire collisions or enter navigation")
		return
	var crabs := island._crabs
	if crabs.size() != 2:
		_fail("Two small ambient crabs should mount on the dry inner shoreline")
		return
	var crab := crabs[0] as Crab
	var first_phase := crab._phase
	var start_position := crab.position
	var initial_step := int(diorama.observation_snapshot().get("semantic_step", -1))
	for frame in 110:
		island.project_life(0.0, 1.0 / 30.0)
		for crawler in crabs:
			if crawler.position.y < -0.064 or crawler.position.y > 0.002 					or not crawler.position.is_finite() or crawler.position.distance_to(crawler._home) > crawler._home.distance_to(crawler._far) + 0.001:
				_fail("A crab left its decorative sand patrol")
				return
	if crab.position.is_equal_approx(start_position):
		_fail("The shoreline fauna should visibly change positions")
		return
	var wind := canopy.mesh.surface_get_material(0) as ShaderMaterial
	var before_rain := crab._phase
	var clear_pace := fposmod(before_rain - first_phase, 1.0)
	for frame in 110:
		island.project_life(1.0, 1.0 / 30.0)
	var rain_pace := fposmod(crab._phase - before_rain, 1.0)
	if rain_pace >= clear_pace * 0.35 or rain_pace <= 0.0 or wind.get_shader_parameter("storm") != 1.0:
		_fail("Wet weather should visibly gust through the leaves and slow the shore fauna")
		return
	var still := crab.position
	var paused_wind: float = wind.get_shader_parameter("wind_phase")
	island.project_life(1.0, 0.0)
	if crab.position != still or float(wind.get_shader_parameter("wind_phase")) != paused_wind:
		_fail("Decorative motion must not advance on an idle clock")
		return
	if initial_step < 0 or int(diorama.observation_snapshot().get("semantic_step", -1)) != initial_step:
		_fail("Decorative motion must not step the simulation")
		return
	print("PASS living_simulation_island_life_test")
	quit()


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
