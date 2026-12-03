extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")
const CAMERA = preload("res://tools/living_simulation/living_simulation_camera.gd")
const SHELTER = preload("res://tools/living_simulation/living_simulation_shelter_visual.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := DIORAMA.instantiate()
	root.add_child(scene)
	for _i in range(6):
		await process_frame
	var shelter = scene.get_node("Shelter/ShelterArt")
	var art := shelter.get_child(0)
	var dressing := art.find_child("CampDressing", true, false) as Node3D
	if dressing == null or not dressing.visible or dressing.find_children("*", "MeshInstance3D", true, false).is_empty():
		_fail("Camp dressing must be present from the beginning")
		return
	if not art.find_children("*", "CollisionObject3D", true, false).is_empty():
		_fail("Visual campsite cannot alter collision")
		return
	for key in SHELTER.MILESTONES:
		var piece := art.find_child(key, true, false) as Node3D
		if piece == null or piece.visible or piece.find_children("*", "MeshInstance3D", true, false).is_empty():
			_fail("Every construction stage needs geometry and must start unbuilt: " + key)
			return
		var threshold: int = SHELTER.MILESTONES[key]
		shelter.project_contributions(threshold - 1)
		if piece.visible:
			_fail("Stage appeared before its existing threshold: " + key)
			return
		shelter.project_contributions(threshold)
		if not piece.visible:
			_fail("Stage did not appear at its existing threshold: " + key)
			return
		shelter.project_contributions(0)
	var snapshot: Dictionary = scene.observation_snapshot()
	if int(snapshot["project_contributions"]) != 0:
		_fail("Presentation must not write back to construction progress")
		return
	var camera: Camera3D = scene.get_node("Camera3D")
	var wilson: CharacterBody3D = scene.get_node("Wilson")
	if not camera.is_current() or not camera.is_following() or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		_fail("Start in the orthographic tracking view on the existing active camera")
		return
	if not is_equal_approx(camera.size, CAMERA.FOLLOW_SIZE):
		_fail("The default tracking view must be closer")
		return
	var displacement := camera.global_position
	var start_world := wilson.global_position
	wilson.global_position += Vector3(3.0, 0.0, 2.0)
	camera.advance_view(0.016)
	var one_frame := camera.global_position.distance_to(displacement)
	if one_frame <= 0.0 or one_frame >= 0.7:
		_fail("Following must respond without snapping")
		return
	for _i in range(180):
		camera.advance_view(0.016)
	if camera.global_position.distance_to(displacement) < 2.5:
		_fail("Camera did not move with Wilson")
		return
	wilson.global_position = start_world
	camera.toggle_view()
	for _i in range(180):
		camera.advance_view(0.016)
	if camera.is_following() or absf(camera.size - 20.5) > 0.01 or camera.position.distance_to(Vector3(0, 17.8, 14.8)) > 0.02:
		_fail("Wide view must restore the original inspection framing")
		return
	print("PASS living_simulation_shelter_camera_test")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
