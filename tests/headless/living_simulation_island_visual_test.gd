extends SceneTree

const SCENE := preload("res://tools/living_simulation/living_simulation.tscn")
const ISLAND := preload("res://tools/living_simulation/living_simulation_island_visual.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var diorama = SCENE.instantiate()
	root.add_child(diorama)
	for _frame in range(8):
		await process_frame
	var island = diorama.get_node("IslandArt")
	var coast := island.get_node_or_null("FacetedShoreline") as MeshInstance3D
	if coast == null or coast.mesh == null or coast.mesh.get_surface_count() != 1:
		_fail("The coastal bands need a visible mesh")
		return
	if not island.find_children("*", "CollisionObject3D", true, false).is_empty():
		_fail("No decoration should add collision to the island")
		return
	var floor_node := diorama.get_node("Ground/CollisionShape3D") as CollisionShape3D
	if not floor_node.shape is BoxShape3D or floor_node.shape.size != Vector3(22.0, 0.2, 16.0):
		_fail("The original floor collision must stay unchanged")
		return
	var shore_ring: PackedVector3Array = island._coast(ISLAND.LAND_RX, ISLAND.LAND_RZ, 0.0, 0.032, 0.58)
	var grass := PackedVector2Array()
	for p in shore_ring:
		grass.append(Vector2(p.x, p.z))
	var nav := diorama.get_node("NavigationRegion3D") as NavigationRegion3D
	for p in nav.navigation_mesh.get_vertices():
		if not Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), grass):
			_fail("The grass shore must contain every original navigable corner")
			return
	var near := diorama.get_node("FoodPatch") as Node3D
	var far := diorama.get_node("FoodPatchFar") as Node3D
	if near.position != Vector3(6, 0, -2) or far.position != Vector3(-7, 0, -4):
		_fail("The fruit visuals must use their original gameplay locations")
		return
	var initial: Dictionary = diorama.observation_snapshot()
	if _visible_fruits(near) != int(initial["near_food_quantity"]) or _visible_fruits(far) != int(initial["far_food_quantity"]):
		_fail("Visible fruit count must reflect both World quantities")
		return
	var delta := -int(initial["near_food_quantity"])
	var result = diorama._owners.entities.change_quantity(diorama._food_ref.id, delta)
	if not result.ok:
		_fail("Fixture could not deplete near food")
		return
	await process_frame
	await process_frame
	if _visible_fruits(near) != 0 or _visible_fruits(far) != int(initial["far_food_quantity"]):
		_fail("Depleting the near patch must remove its fruit, not the other patch's fruit")
		return
	if near.get_node_or_null("FoldedLeaf") == null or not near.get_node("FoldedLeaf").visible:
		_fail("The depleted bush should remain visible")
		return
	print("PASS living_simulation_island_visual_test")
	quit(0)


func _visible_fruits(patch: Node3D) -> int:
	var total := 0
	for child in patch.get_children():
		if child.name.begins_with("Fruit") and child.is_visible_in_tree():
			total += 1
	return total


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
