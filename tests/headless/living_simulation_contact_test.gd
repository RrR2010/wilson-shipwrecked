extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")
const Id = preload("res://src/domain/core/domain_id.gd")
const Action = preload("res://src/domain/actions/action_definition.gd")
const Resolution = preload("res://src/domain/actions/action_resolution_definition.gd")
const Effect = preload("res://src/domain/actions/action_effect.gd")
const Predicate = preload("res://src/domain/actions/requirement_predicate.gd")
const Command = preload("res://src/domain/world/default_world_command_port.gd")
const Binding = preload("res://src/domain/actions/role_binding.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene = DIORAMA.instantiate()
	root.add_child(scene)
	for i in range(120):
		if scene.is_live():
			break
		await physics_frame
	if not scene.is_live():
		_fail("Diorama did not start")
		return
	var host = scene.get_node("GodotSimulationHost")
	var command = Command.new(scene._owners.entities, scene._owners.relations)
	var projection = scene.get_node("WorldProjection")
	host.set_physics_process(false)
	projection.set_process(false)
	projection._process(0.0)
	var rig = projection._wilson_rig
	var wilson := scene.get_node("Wilson") as CharacterBody3D
	var near := scene.get_node("FoodPatch") as Node3D
	wilson.global_position = near.global_position + Vector3(0, 0, 0.58)
	var count := int(scene.observation_snapshot().near_food_quantity)
	var action = Id.action(&"consume_food")
	var bindings = Binding.new()
	bindings.bind(&"actor", scene._wilson_ref)
	bindings.bind(&"target", scene._food_ref)
	var definition = Action.new(action, [&"actor", &"target"] as Array[StringName],
		Predicate.quantity_at_least(&"target", 1), Action.InterruptionClass.PRE_COMMIT_ONLY)
	var resolution = Resolution.new(action, 3.2, 0.3125,
		[Effect.change_quantity(&"target", -1)], Id.event_definition(&"food_consumed"), &"fixture_meal")
	var aborted_id := &"fixture_aborted_reach"
	if scene._action_execution.start(aborted_id, definition, resolution, bindings) == null:
		_fail("Could not start an interruptible test reach")
		return
	projection._process(0.10)
	_advance(scene, command)
	if not scene._action_execution.interrupt(aborted_id):
		_fail("The approach to a fruit should be interruptible before contact")
		return
	projection._process(0.10)
	if int(scene.observation_snapshot().near_food_quantity) != count or projection._meal_prop != null:
		_fail("An interrupted reach must not remove or duplicate fruit")
		return

	var meal_id := &"fixture_contact_meal"
	if scene._action_execution.start(meal_id, definition, resolution, bindings) == null:
		_fail("Could not start the test meal")
		return
	projection._process(0.10)
	for i in range(7):
		_advance(scene, command)
		projection._process(0.10)
	var source: MeshInstance3D = projection._meal_source
	if (int(scene.observation_snapshot().near_food_quantity) != count or projection._meal_prop != null
			or (rig != null and (source == null or not source.visible or rig.gesture_time() <= 0.0))):
		_fail("The fruit must stay visibly on the bush until the World commits the grab")
		return
	for i in range(6):
		_advance(scene, command)
		projection._process(0.10)
		if int(scene.observation_snapshot().near_food_quantity) < count:
			break
	if int(scene.observation_snapshot().near_food_quantity) != count - 1:
		_fail("The authoritative meal did not remove exactly one fruit")
		return
	if rig != null:
		var prop: MeshInstance3D = projection._meal_prop
		if source.visible or prop == null or not is_equal_approx(rig.gesture_time(), 1.42):
			_fail("A committed fruit must transfer on the grab frame, with no visible duplicate")
			return
		var distance := source.global_position.distance_to(prop.global_position)
		if distance > 0.15:
			_fail("The hand missed the fruit at contact: %s" % distance)
			return
		var paused_pose: float = rig.gesture_time()
		projection._process(0.0)
		if not is_equal_approx(rig.gesture_time(), paused_pose):
			_fail("A paused semantic clock must keep the contact pose")
			return
	for i in range(22):
		_advance(scene, command)
		projection._process(0.10)
	if projection._meal_prop != null:
		_fail("The fruit must disappear by the end of the eating gesture")
		return


	action = Id.action(&"inspect_curiosity")
	bindings = Binding.new()
	bindings.bind(&"actor", scene._wilson_ref)
	bindings.bind(&"target", scene._curiosity_ref)
	definition = Action.new(action, [&"actor", &"target"] as Array[StringName],
		Predicate.all_of([]), Action.InterruptionClass.ANYTIME)
	resolution = Resolution.new(action, 1.8, 0.6, [], Id.event_definition(&"curiosity_inspected"), &"fixture_scan")
	if scene._action_execution.start(&"fixture_scan", definition, resolution, bindings) == null:
		_fail("Could not start inspection")
		return
	projection._process(0.10)
	for i in range(9):
		_advance(scene, command)
		projection._process(0.10)
	if rig != null and (projection._gesture != &"scan" or rig.gesture_time() < 0.8):
		_fail("A grounded inspection without the spyglass should animate the scan")
		return
	for i in range(10):
		_advance(scene, command)
		projection._process(0.10)

	var stand := scene.get_node("SpyglassLocation/SpyglassRestAnchor") as Marker3D
	var carry := scene.get_node("Wilson/VisualRoot/SpyglassCarryAnchor") as Marker3D
	var tool := stand.get_node("SpyglassModel") as Node3D
	wilson.global_position = stand.global_position * Vector3(1, 0, 1) + Vector3(0, 0, 0.52)
	action = Id.action(&"pick_up_tool")
	bindings = Binding.new()
	bindings.bind(&"actor", scene._wilson_ref)
	bindings.bind(&"target", scene._spyglass_ref)
	bindings.bind(&"tool", scene._spyglass_ref)
	var held_by = Id.relation_type(&"held_by")
	definition = Action.new(action, [&"actor", &"target", &"tool"] as Array[StringName],
		Predicate.negate(Predicate.has_relation(&"tool", held_by, &"actor")), Action.InterruptionClass.PRE_COMMIT_ONLY)
	resolution = Resolution.new(action, 2.1, 0.48,
		[Effect.new(Effect.Kind.CREATE_RELATION, &"tool", held_by, null, &"actor")],
		Id.event_definition(&"tool_picked_up"), &"fixture_pickup")
	if scene._action_execution.start(&"fixture_contact_pickup", definition, resolution, bindings) == null:
		_fail("Could not start the test pickup")
		return
	projection._process(0.10)
	for i in range(8):
		_advance(scene, command)
		projection._process(0.10)
	if tool.get_parent() != stand or scene.observation_snapshot().spyglass_held:
		_fail("The original spyglass must stay on the crate before contact")
		return
	for i in range(6):
		_advance(scene, command)
		projection._process(0.10)
		if scene.observation_snapshot().spyglass_held:
			break
	if not scene.observation_snapshot().spyglass_held or tool.get_parent() != carry:
		_fail("Pickup must move the same spyglass instance after World possession changes")
		return
	if rig != null and (not is_equal_approx(rig.gesture_time(), 1.04) or (tool.find_child("ANCHOR_GRIP", true, false) as Node3D).global_position.distance_to(projection._spyglass_visual.home_position()) > 0.15):
		_fail("Spyglass transfer should occur when the hand is at the crate")
		return
	print("Visual fixture: ", "animated" if rig != null else "placeholder")
	print("PASS living_simulation_contact_test")
	quit(0)


func _advance(scene, command) -> void:
	var id: StringName = scene._activity_query.active_execution_id()
	if id == &"":
		return
	var progress = scene._action_execution.advance(id, 0.10)
	if progress.new_outcome != null and not command.apply_outcome(progress.new_outcome).ok:
		_fail("The fixture could not apply the committed outcome")


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
