extends SceneTree

const DIORAMA = preload("res://tools/living_simulation/living_simulation.tscn")
const Id = preload("res://src/domain/core/domain_id.gd")
const Ref = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Action = preload("res://src/domain/actions/action_definition.gd")
const CurrentIntention = preload("res://src/domain/cognition/current_intention_state.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")

var _scene
var _executor
var _agent: NavigationAgent3D
var _body: CharacterBody3D
var _failure := ""


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_scene = DIORAMA.instantiate()
	root.add_child(_scene)
	for _i in range(120):
		if _scene.is_live():
			break
		await physics_frame
	if not _scene.is_live():
		_finish("Scene did not boot")
		return
	var host = _scene.get_node("GodotSimulationHost")
	host.set_physics_process(false)
	_executor = host._orchestrator._selected_intention_executor
	_body = _scene.get_node("Wilson")
	_agent = _body.get_node("NavigationAgent3D")

	var shelter := _scene.get_node("Shelter") as Node3D
	var work_goal := shelter.get_node("WorkApproach") as Marker3D
	var work_contact := shelter.get_node("WorkContact") as Marker3D
	var gap := work_contact.global_position - work_goal.global_position
	if Vector2(gap.x, gap.z).length() < 0.45 or Vector2(gap.x, gap.z).length() > 0.8:
		_finish("The strike marker should be in front of Wilson, near arm's reach")
		return

	var construction := _intention(&"continue_shelter_project", _scene._shelter_ref, &"fixture_work", {
		&"planks": Ref.entity(Id.entity(&"plank_stack_001")),
		&"fiber": Ref.entity(Id.entity(&"fiber_bundle_001")),
	})
	if not await _arrive_and_start(construction, work_goal, &"contribute_shelter", "Shelter", _scene._shelter_ref):
		_finish(_failure)
		return
	# Cover shares the shelter's semantic target but must not reuse the work arrival.
	var cover := _intention(&"seek_safer_cover", _scene._shelter_ref, &"fixture_cover")
	var route: Dictionary = _executor.apply(cover)
	if route.get("reason") != &"move_requested" or not _agent.target_position.is_equal_approx(shelter.global_position):
		_finish("Rain sheltering must go to the interior, not reuse construction's arrival")
		return

	var wreck := _scene.get_node("CuriositySpot") as Node3D
	var inspect_goal := wreck.get_node("InspectApproach") as Marker3D
	var bare := _intention(&"seek_stimulation", _scene._curiosity_ref, &"fixture_scan")
	if not await _arrive_and_start(bare, inspect_goal, &"inspect_curiosity", "CuriositySpot", _scene._curiosity_ref):
		_finish(_failure)
		return
	# Spyglass inspection approaches the same viewing point, but collecting
	# the tool must still go to the crate instead of the inspection marker.
	var survey := _intention(&"investigate_with_spyglass", _scene._curiosity_ref, &"fixture_scope",
		{&"tool": _scene._spyglass_ref})
	_scene._motion.cancel_move(_scene._wilson_ref)
	route = _executor.apply(survey)
	if route.get("reason") != &"move_requested" or not _agent.target_position.is_equal_approx(inspect_goal.global_position):
		_finish("Spyglass inspection should use the wreck viewing position")
		return
	var pickup := _intention(&"collect_spyglass", _scene._spyglass_ref, &"fixture_pickup",
		{&"tool": _scene._spyglass_ref})
	var crate := _scene.get_node("SpyglassLocation") as Node3D
	route = _executor.apply(pickup)
	if route.get("reason") != &"move_requested" or not _agent.target_position.is_equal_approx(crate.global_position):
		_finish("Spyglass pickup should still target the crate")
		return

	var rest := _scene.get_node("RestSpot") as Node3D
	var pose := rest.get_node("PoseCenter") as Marker3D
	if not pose.position.is_equal_approx(Vector3(0.33, 0.34, 0)) or not pose.basis.z.is_equal_approx(Vector3.RIGHT):
		_finish("The mattress pose must be centered above the cot, feet facing +X")
		return
	var nap := _intention(&"seek_rest", _scene._rest_ref, &"fixture_rest")
	if not await _arrive_and_start(nap, rest.get_node("RestApproach"), &"rest", "RestSpot", _scene._rest_ref):
		_finish(_failure)
		return
	_finish("")


func _intention(id: StringName, target, step: StringName, extras: Dictionary = {}) -> CurrentIntention:
	var roles := RoleBinding.new()
	roles.bind(&"target", target)
	for role in extras:
		roles.bind(role, extras[role])
	return CurrentIntention.new(Id.new(Id.Kind.SEMANTIC_INTENTION, id), roles, step)


func _arrive_and_start(intention: CurrentIntention, marker: Node3D, kind: StringName,
		target_node: String, semantic_ref) -> bool:
	_scene._motion.cancel_move(_scene._wilson_ref)
	_body.global_position = marker.global_position + Vector3(-1.2, 0, -0.4)
	var route: Dictionary = _executor.apply(intention)
	if route.get("reason") != &"move_requested" or not _agent.target_position.is_equal_approx(marker.global_position):
		return _problem("Expected %s to walk to %s" % [kind, marker.name])
	for _i in range(100):
		await physics_frame
		_scene._motion.physics_tick(1.0 / 60.0)
		if _scene._motion.get_status(_scene._wilson_ref) == MotionPort.MotionStatus.ARRIVED:
			break
	if _scene._motion.get_status(_scene._wilson_ref) != MotionPort.MotionStatus.ARRIVED:
		return _problem("Navigation did not reach %s" % marker.name)
	var started: Dictionary = _executor.advance(intention)
	if not started.get("started", false):
		return _problem("Action did not start on arrival: %s" % str(started))
	var execution = _scene._action_execution.get_state(started.execution_id)
	if not semantic_ref.equals(execution.bindings.get_subject(&"target")):
		return _problem("The approach marker leaked into the authoritative action binding")
	var observed: Dictionary = _scene.observation_snapshot().active_action
	if observed.get("kind") != kind or observed.get("target_node") != target_node:
		return _problem("Wrong observed semantic target: %s" % str(observed))
	if kind == &"rest":
		if not is_equal_approx(float(observed.duration), 4.8) or not is_equal_approx(float(observed.commit_fraction), 0.64):
			return _problem("Rest must leave a post-commit phase before resuming movement")
		if execution.action_definition.interruption_class != Action.InterruptionClass.PRE_COMMIT_ONLY:
			return _problem("Committed rest must preserve the wake tail")
	if not _scene._action_execution.interrupt(started.execution_id):
		return _problem("Test could not clean up the active action")
	return true


func _problem(message: String) -> bool:
	_failure = message
	return false


func _finish(error: String) -> void:
	if not error.is_empty():
		push_error(error)
		quit(1)
		return
	print("PASS living_simulation_approach_test")
	quit()
