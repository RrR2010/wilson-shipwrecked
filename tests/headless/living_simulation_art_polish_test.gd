extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var island := DIORAMA.instantiate()
	root.add_child(island)
	for _frame in range(8):
		await process_frame
	var shelter := island.get_node("Shelter") as Node3D
	var rest := island.get_node("RestSpot") as Node3D
	var wreck := island.get_node("CuriositySpot") as Node3D
	var bush := island.get_node("FoodPatchFar") as Node3D
	var crate := wreck.get_node("WreckCrateVisual") as Node3D
	var bed := rest.get_node("BedArt") as Node3D
	var gerald := island.get_node("Gerald/GeraldArt") as Node3D
	var relic := wreck.get_node("WreckArt") as Node3D
	var nav := island.get_node("NavigationRegion3D") as NavigationRegion3D
	if not nav.navigation_mesh.get_vertices()[0].is_equal_approx(Vector3(-10, 0, -7)):
		_fail("Decorative dressing should not reshape the authored navigation area")
		return
	if wreck.global_position.distance_to(bush.global_position) < 2.0 or crate.global_position.distance_to(bush.global_position) < 2.2:
		_fail("The wreck and its crate must read separately from the fruit bush")
		return
	if rest.global_position.distance_to(shelter.global_position) < 3.0:
		_fail("The enlarged shelter and the cot need separate footprints")
		return
	for art in [bed, gerald, relic]:
		if art.find_children("*", "MeshInstance3D", true, false).is_empty() or not art.find_children("*", "CollisionObject3D", true, false).is_empty():
			_fail("Each new visual needs visible geometry, without a gameplay collider")
			return
	if island.get_node("RestSpot/Mat").visible or island.get_node("Gerald/Body").visible or island.get_node("CuriositySpot/SailScrap").visible:
		_fail("The old primitives cannot overlap their replacement art")
		return

	var shelter_art = shelter.get_node("ShelterArt")
	shelter_art.project_contributions(100)
	for tween in shelter_art._tweens.values():
		tween.custom_step(1.0)
	for key in ["RoofA", "RoofB", "RoofC", "CrossBeam"]:
		var elevated := shelter_art.find_child(key, true, false) as Node3D
		for mesh: MeshInstance3D in elevated.find_children("*", "MeshInstance3D", true, false):
			var bounds: AABB = mesh.global_transform * mesh.get_aabb()
			if bounds.position.y - shelter.global_position.y <= 1.95:
				_fail("A roof beam or leaf is too low for the standing Wilson")
				return
	print("PASS living_simulation_art_polish_test")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
