extends SceneTree

const SCENE := preload("res://tools/living_simulation/living_simulation.tscn")
const Atmosphere = preload("res://tools/living_simulation/living_simulation_atmosphere.gd")
const IslandArt = preload("res://tools/living_simulation/living_simulation_island_visual.gd")
const ShelterArt = preload("res://tools/living_simulation/living_simulation_shelter_visual.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var diorama := SCENE.instantiate()
	root.add_child(diorama)
	diorama.process_mode = Node.PROCESS_MODE_DISABLED
	var island := diorama.get_node("IslandArt") as IslandArt
	var atmosphere := diorama.get_node("DioramaAtmosphere") as Atmosphere
	var shelter := diorama.get_node("Shelter") as Node3D
	var art := shelter.get_node("ShelterArt") as ShelterArt
	var material := (island.get_node("FacetedShoreline") as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	var drip := atmosphere.get_node("ShelterEaveRunoff") as MultiMeshInstance3D
	var splash := atmosphere.get_node("ShelterEaveSplashes") as MultiMeshInstance3D
	if island.get_node_or_null("BeachTrailVerges") == null or island.get_node_or_null("ShallowReefSilhouettes") == null:
		_fail("The beach route needs its composed foreground and reef layers")
		return
	if not island.find_children("*", "CollisionObject3D", true, false).is_empty():
		_fail("Shore dressing is one decorative only, without collision")
		return
	art.project_contributions(48)
	if not (art._stages["CrossBeam"] as Node3D).get_node("BeamLashings").is_visible_in_tree():
		_fail("Frame lashings should be visible with the installed beam")
		return
	art.project_contributions(65)
	if not (art._stages["RoofA"] as Node3D).get_node("HandCutEave").is_visible_in_tree() 			or (art._stages["RoofB"] as Node3D).get_node("HandCutEave").is_visible_in_tree():
		_fail("The new fringe must only appear on the panels that were built")
		return
	_drive_weather(island, atmosphere, shelter.position, &"rain", 65, 80)
	if drip.visible or splash.visible or (material.get_shader_parameter("roof_complete") == true):
		_fail("An incomplete roof must not imply full cover or completed runoff")
		return
	var soaked := float(material.get_shader_parameter("surface_wetness"))
	if soaked < 0.99:
		_fail("Rain should gradually darken the exposed path")
		return
	art.project_contributions(100)
	_drive_weather(island, atmosphere, shelter.position, &"rain", 100, 3)
	if not drip.visible or not splash.visible or not (material.get_shader_parameter("roof_complete") == true):
		_fail("Completion should mask shelter ground and enable the eave runoff in rain")
		return
	if material.get_shader_parameter("roof_min") != Vector2(Atmosphere.ROOF_WEST, Atmosphere.ROOF_BACK) 			or material.get_shader_parameter("roof_max") != Vector2(Atmosphere.ROOF_EAST, Atmosphere.ROOF_FRONT):
		_fail("Dry-ground protection and rain occlusion must share the same visual roof bounds")
		return
	_drive_weather(island, atmosphere, shelter.position, &"clear", 100, 60)
	var drying := float(material.get_shader_parameter("surface_wetness"))
	if drip.visible or splash.visible or drying <= 0.25 or drying >= soaked:
		_fail("Runoff should stop while the exposed ground is still drying")
		return
	_drive_weather(island, atmosphere, shelter.position, &"clear", 100, 180)
	if not is_zero_approx(float(material.get_shader_parameter("surface_wetness"))):
		_fail("The path should return all the way to its dry color")
		return
	print("PASS living_simulation_shore_weather_test")
	quit()


func _drive_weather(island: IslandArt, atmosphere: Atmosphere, center: Vector3, weather: StringName, progress: int, frames: int) -> void:
	for frame in frames:
		atmosphere.project({"weather": weather, "project_contributions": progress}, 1.0 / 30.0, center)
		island.project_surface(atmosphere.rain_strength(), 1.0 / 30.0, center, progress >= 100)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
