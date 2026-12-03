extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := DIORAMA.instantiate()
	root.add_child(scene)
	for _i in range(8):
		await process_frame
	var projection = scene.get_node("WorldProjection")
	projection.set_process(false)
	var host := scene.get_node_or_null("GodotSimulationHost")
	if host != null:
		host.set_physics_process(false)
	var body := scene.get_node("Wilson") as CharacterBody3D
	var visual := body.get_node("VisualRoot") as Node3D
	var rig = projection.get_node_or_null("WilsonRigDriver")
	var cot := scene.get_node("RestSpot") as Node3D
	var pose := cot.get_node("PoseCenter") as Marker3D
	var rest := {"id": &"fixture_rest_visual", "kind": &"rest", "target_node": "RestSpot",
		"elapsed": 0.0, "duration": 4.8, "commit_fraction": 0.64, "committed": false}
	body.global_position = cot.get_node("RestApproach").global_position
	var rest_at := body.global_position
	if rig != null:
		projection._project_action({"active_action": rest}, 0.20)
		if projection._gesture != &"sleep" or rig.gesture_time() < 5.8:
			_fail("Grounded rest must start while standing")
			return
		rest.elapsed = 2.4
		projection._project_action({"active_action": rest}, 0.20)
		var skeleton := visual.find_child("Skeleton3D", true, false) as Skeleton3D
		var head := cot.to_local(_bone(skeleton, "Head"))
		var hip := cot.to_local(_bone(skeleton, "Hips"))
		if not is_equal_approx(rig.gesture_time(), rig.SLEEP_POSE) or head.x > -0.53 or absf(head.z) > 0.13:
			_fail("The sleep pose should place Wilson's head on the pillow: %s" % head)
			return
		if hip.y < pose.position.y or hip.y > pose.position.y + 0.15 or absf(hip.z) > 0.12:
			_fail("Wilson's lying pose must sit on the cot without moving the physical actor: %s" % hip)
			return
		rest.elapsed = 4.55
		rest.committed = true
		projection._project_action({"active_action": rest}, 0.20)
		if rig.gesture_time() < 5.1 or body.global_position.distance_to(rest_at) > 0.001:
			_fail("The actor should still be on the approach point after the wake pose")
			return
	else:
		projection._project_wilson({"active_action": rest})
		if visual.global_position.y < 0.5 or not is_equal_approx(visual.rotation_degrees.z, 90.0):
			_fail("The placeholder should also show rest over the cot")
			return

	var shelter := scene.get_node("Shelter") as Node3D
	body.global_position = shelter.get_node("WorkApproach").global_position
	var work_at := body.global_position
	var contact := shelter.get_node("WorkContact") as Marker3D
	var work := {"id": &"fixture_work_visual", "kind": &"contribute_shelter", "target_node": "Shelter",
		"elapsed": 0.22, "duration": 0.8, "commit_fraction": 0.5, "committed": false}
	var player := visual.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null and player.has_animation(&"construct"):
		for _i in range(4):
			projection._project_action({"active_action": work}, 0.12)
		if projection._gesture != &"build" or rig.gesture_time() >= rig.STRIKE:
			_fail("Construction should wind up before its progress checkpoint")
			return
		work.elapsed = 0.4
		work.committed = true
		projection._project_action({"active_action": work}, 0.12)
		var impact: Vector3 = rig.mallet_pose() * Vector3(0, rig.MALLET_HEAD_OFFSET, 0)
		if not is_equal_approx(rig.gesture_time(), rig.STRIKE) or impact.distance_to(contact.global_position) > 0.13:
			_fail("The mallet head should meet the timber at the authoritative checkpoint, miss %.3f" %
				impact.distance_to(contact.global_position))
			return
		if body.global_position.distance_to(work_at) > 0.001:
			_fail("Construction presentation may not move the actor into the shelter")
			return
	projection._project_action({}, 0.15)
	if projection._gesture != &"":
		_fail("Interrupted work or rest must return to locomotion")
		return
	print("Visual fixture: ", "with construct" if player != null and player.has_animation(&"construct") else "without construct")
	print("PASS living_simulation_work_rest_visual_test")
	quit(0)


func _bone(skeleton: Skeleton3D, name: String) -> Vector3:
	return skeleton.to_global(skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + name)).origin)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
