extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")
const RigDriver = preload("res://tools/living_simulation/living_simulation_wilson_rig.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := DIORAMA.instantiate()
	root.add_child(scene)
	for _i in range(7):
		await process_frame
	var actor := scene.get_node("Wilson") as CharacterBody3D
	var visual := actor.get_node("VisualRoot") as Node3D
	var rig = scene.get_node_or_null("WorldProjection/WilsonRigDriver")
	if not ResourceLoader.exists(RigDriver.MODEL_PATH):
		if rig != null or not visual.get_node("Body").visible:
			_fail("Without the private model the placeholder must still work")
			return
		print("Visual fixture: placeholder")
		print("PASS living_simulation_wilson_rig_test")
		quit(0)
		return
	if rig == null or visual.get_node("Body").visible or not rig.has_grip():
		_fail("The skinned rig must replace the placeholder and expose its right hand")
		return
	var player := visual.find_children("*","AnimationPlayer",true,false)[0] as AnimationPlayer
	if player.current_animation != "idle" or player.get_animation("idle").loop_mode != Animation.LOOP_LINEAR:
		_fail("The rig must start in looping idle")
		return
	var start := actor.global_position
	var starting_rotation := visual.rotation.y
	actor.velocity = Vector3(2.4, 0, 0)
	rig.advance_pose(0.10)
	if player.current_animation != "walk" or player.get_animation("walk").loop_mode != Animation.LOOP_LINEAR:
		_fail("Actual actor velocity must switch to a looping in-place walk")
		return
	if not is_equal_approx(player.speed_scale, 2.4 / RigDriver.DEFAULT_WALK_RATE) or is_equal_approx(starting_rotation, visual.rotation.y):
		_fail("The walk cadence and visual facing need to follow physical motion")
		return
	var grip: Vector3 = rig.right_grip_position() - actor.global_position
	if grip.y < 0.3 or grip.y > 1.4 or grip.length() > 1.6:
		_fail("Hand anchor not in the model's expected size/orientation range: " + str(grip))
		return
	if not actor.global_position.is_equal_approx(start):
		_fail("Animation must not move the simulation body")
		return
	actor.velocity = Vector3.ZERO
	rig.advance_pose(0.10)
	if player.current_animation != "idle":
		_fail("A stopped actor should return to idle without a T-pose")
		return
	print("Visual fixture: animated")
	print("PASS living_simulation_wilson_rig_test")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
