extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")
const Id = preload("res://src/domain/core/domain_id.gd")
const Action = preload("res://src/domain/actions/action_definition.gd")
const Resolution = preload("res://src/domain/actions/action_resolution_definition.gd")
const Outcome = preload("res://src/domain/actions/action_outcome.gd")
const Effect = preload("res://src/domain/actions/action_effect.gd")
const Predicate = preload("res://src/domain/actions/requirement_predicate.gd")
const Binding = preload("res://src/domain/actions/role_binding.gd")
const World = preload("res://src/domain/world/default_world_command_port.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene = DIORAMA.instantiate()
	root.add_child(scene)
	for frame in 120:
		if scene.is_live():
			break
		await physics_frame
	if not scene.is_live():
		_fail("The living diorama must boot")
		return
	await process_frame
	await process_frame
	scene.get_node("GodotSimulationHost").set_physics_process(false)
	var projection = scene.get_node("WorldProjection")
	projection.set_process(false)
	var body := scene.get_node("Wilson") as CharacterBody3D
	var wreck := scene.get_node("CuriositySpot") as Node3D
	var sight := wreck.get_node("SightFocus") as Marker3D
	body.global_position = wreck.get_node("InspectApproach").global_position
	var arrival := body.global_transform
	var rig = projection._wilson_rig
	if rig != null:
		var direction := sight.global_position - body.global_position
		rig._facing = atan2(direction.x, direction.z)
		rig._visual.rotation.y = rig._facing
	var command = World.new(scene._owners.entities, scene._owners.relations)
	var binds = Binding.new()
	binds.bind(&"actor", scene._wilson_ref)
	binds.bind(&"target", scene._curiosity_ref)
	binds.bind(&"tool", scene._spyglass_ref)
	var held = Id.relation_type(&"held_by")
	var receipt = Id.relation_type(&"tool_exploration_receipt")
	var use_scope = Id.action(&"use_spyglass")
	var event = Id.event_definition(&"tool_inspected")
	var driver = scene._action_execution
	var definition = Action.new(use_scope, [&"actor", &"target", &"tool"] as Array[StringName],
		Predicate.has_relation(&"tool", held, &"actor"), Action.InterruptionClass.ANYTIME)
	var resolution = Resolution.new(use_scope, 2.0, 0.65,
		[Effect.record_execution_receipt(&"target", receipt)], event, &"inspect_with_spyglass")
	var view = projection._spyglass_visual
	var model := view._item as Node3D
	var original_id := model.get_instance_id()

	# Establish possession through an admitted World outcome, as a completed
	# pickup would. The use action below has to commit through the same port.
	var started = command.apply_outcome(Outcome.new(&"fixture_scope_pickup", Id.action(&"pick_up_tool"), binds,
		[Effect.new(Effect.Kind.CREATE_RELATION, &"tool", held, null, &"actor")], Id.event_definition(&"tool_picked_up")))
	if not started.ok:
		_fail("Could not commit fixture pickup")
		return
	view.project_possession(true, true)
	var execution_id := &"fixture_scope_look"
	var execution = driver.start(execution_id, definition, resolution, binds)
	if execution == null:
		_fail("Could not schedule use_spyglass")
		return
	var action := {"id":execution_id, "kind":&"use_spyglass", "target_node":"CuriositySpot",
		"elapsed":0.0, "duration":2.0, "commit_fraction":0.65, "committed":false}
	var shot := {"active_action":action, "spyglass_held":true}
	projection._project_action(shot, 0.0)
	projection._project_spyglass(true)
	var at_rest := model.global_transform
	var step = driver.advance(execution_id, 1.2)
	if step.new_outcome != null:
		_fail("No exploration receipt is allowed before the checkpoint")
		return
	action.elapsed = 1.20
	projection._project_action(shot, 0.0)
	projection._project_spyglass(true)
	var raised := model.global_transform
	if not scene._tool_world_query.find_relations(receipt, scene._curiosity_ref, scene._curiosity_ref).is_empty():
		_fail("Raising the visual prop cannot create a World receipt")
		return
	if rig != null:
		if projection._gesture != &"spyglass" or raised.origin.y < at_rest.origin.y + 0.50:
			_fail("The real carried model must rise to the eye before the effect")
			return
		if not _aligned(raised, view.eyepiece_offset(), rig, sight.global_position):
			return
	projection._project_action(shot, 0.0)
	projection._project_spyglass(true)
	if not raised.is_equal_approx(model.global_transform):
		_fail("Repeating a paused action sample must not move the prop")
		return

	step = driver.advance(execution_id, 0.11)
	if step.new_outcome == null or not command.apply_outcome(step.new_outcome).ok:
		_fail("The real action checkpoint must commit the exploration receipt")
		return
	action.committed = true
	action.elapsed = 1.31
	projection._project_action(shot, 0.0)
	projection._project_spyglass(true)
	if rig != null and not _aligned(model.global_transform, view.eyepiece_offset(), rig, sight.global_position):
		return
	action.elapsed = 1.99
	projection._project_action(shot, 0.0)
	projection._project_spyglass(true)
	if rig != null and model.global_position.y > at_rest.origin.y + 0.09:
		_fail("The prop should return to the carry pose after the effect")
		return
	projection._project_action({}, 0.0)
	projection._project_spyglass(true)
	if projection._gesture != &"" or model.get_instance_id() != original_id or model.get_parent() != view._carry 			or not body.global_transform.is_equal_approx(arrival):
		_fail("Recovering from the look must preserve prop identity, possession and actor placement")
		return
	var results: Array = scene._tool_world_query.find_relations(receipt, scene._curiosity_ref, scene._curiosity_ref)
	if results.size() != 1:
		_fail("The scan should create exactly one authoritative exploration receipt")
		return
	print("Visual fixture: ", "with optional rig" if rig != null else "placeholder")
	print("PASS living_simulation_spyglass_scan_test")
	quit(0)


func _aligned(pose: Transform3D, eyepiece: Vector3, rig, focus: Vector3) -> bool:
	var lens := pose * eyepiece
	var to_eye := lens - (rig.scope_eye() as Vector3)
	var support := pose * (rig.SCOPE_LEFT_CONTACT as Vector3)
	if to_eye.length() > 0.095 or to_eye.slide(pose.basis.x).length() > 0.045 			or pose.basis.x.dot(lens.direction_to(focus)) < 0.98:
		_fail("The aligned eyepiece should sit at the right eye and aim at the wreck")
		return false
	if support.distance_to(rig.scope_support_palm()) > 0.115:
		_fail("The left hand should arrive under the same barrel")
		return false
	return true


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
