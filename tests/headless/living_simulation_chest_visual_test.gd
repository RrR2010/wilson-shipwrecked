extends SceneTree

const SCENE = preload("res://tools/living_simulation/living_simulation.tscn")
const VISUAL = preload("res://tools/living_simulation/living_simulation_chest_visual.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var simulation := SCENE.instantiate()
	root.add_child(simulation)
	for i in range(4):
		await process_frame
	var chest := simulation.get_node_or_null("OpaqueChestLocation/SalvageChestVisual")
	if chest == null:
		_fail("The visual must be mounted under the real spatial marker")
		return
	var hinge := chest.find_child("SOCKET_LID", true, false) as Node3D
	var grip := chest.find_child("ANCHOR_GRIP", true, false) as Node3D
	var content := chest.find_child("SOCKET_CONTENT", true, false) as Node3D
	if hinge == null or grip == null or content == null or not hinge.is_ancestor_of(grip):
		_fail("The imported chest is missing its lid, attached grip or content socket")
		return
	var visible_meshes := 0
	for child in chest.find_children("*", "MeshInstance3D", true, false):
		var part := child as MeshInstance3D
		if part.mesh != null and part.mesh.get_surface_count() > 0 and part.is_visible_in_tree():
			visible_meshes += 1
	if visible_meshes < 2 or hinge.find_children("*", "MeshInstance3D", true, false).is_empty():
		_fail("The packed chest must contain visible geometry, including a lid mesh")
		return
	if not is_zero_approx(hinge.rotation.x):
		_fail("The uninspected chest must start closed")
		return
	var closed_grip_y := grip.global_position.y
	var content_position := content.global_position
	chest.project_open_state(true, VISUAL.TRAVEL_SECONDS * 0.5)
	if hinge.rotation.x <= 0.0 or hinge.rotation.x >= VISUAL.OPEN_ANGLE:
		_fail("Opening must have a readable intermediate pose")
		return
	chest.project_open_state(true, VISUAL.TRAVEL_SECONDS)
	if not is_equal_approx(hinge.rotation.x, VISUAL.OPEN_ANGLE) or grip.global_position.y <= closed_grip_y:
		_fail("Opening must lift the grip and reach the authored pose")
		return
	if not content.global_position.is_equal_approx(content_position):
		_fail("Moving the lid must not move the content socket")
		return
	if bool(simulation.observation_snapshot().get("chest_open", true)):
		_fail("Presentation must not change the authoritative chest state")
		return
	chest.project_open_state(false, VISUAL.TRAVEL_SECONDS)
	if not is_zero_approx(hinge.rotation.x):
		_fail("Closing must return to the closed pose")
		return
	var restored := VISUAL.new()
	root.add_child(restored)
	restored.project_open_state(true, 0.0)
	if not is_equal_approx(restored.find_child("SOCKET_LID", true, false).rotation.x, VISUAL.OPEN_ANGLE):
		_fail("The first projection of an already-open snapshot must not replay opening")
		return
	print("PASS living_simulation_chest_visual_test")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
