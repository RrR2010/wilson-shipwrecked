class_name ActivityStepExecutor
extends RefCounted

const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

## The one executor for activities: it advances the current step of the current
## intention (move, fetch, act) from data. It holds no state of its own, so a
## restored run continues from the intention, the action executions and the motion
## port. Every way an activity can fail ends it with ACTION_INVALIDATION and a
## reason, and every step has a time limit, so it never waits silently. World
## changes only through ActionExecution outcomes. An act that is refused at start
## or at commit is reported in `events`, so Wilson can perceive that it failed.

const NO_TRIGGER := -1

var _motion
var _action_execution
var _intention_store
var _content
var _actor_ref
var _actor_role: StringName


func _init(motion, action_execution, intention_store, content, actor_ref, actor_role: StringName = &"actor") -> void:
	assert(motion != null, "ActivityStepExecutor requires MotionPort")
	assert(action_execution != null, "ActivityStepExecutor requires ActionExecutionService")
	assert(intention_store != null, "ActivityStepExecutor requires CurrentIntentionStore")
	assert(content != null, "ActivityStepExecutor requires ContentRegistry")
	assert(actor_ref != null, "ActivityStepExecutor requires actor RuntimeWorldRef")
	assert(actor_role != &"", "actor role cannot be empty")
	_motion = motion
	_action_execution = action_execution
	_intention_store = intention_store
	_content = content
	_actor_ref = actor_ref
	_actor_role = actor_role


## Begins the current step right after a commit or restore. It never ends the
## activity: a failure is reported by the next advance.
func apply(current) -> Dictionary:
	return _drive(current, 0.0, false)


func advance(current) -> Dictionary:
	return _drive(current, 0.0, true)


func advance_activity(current, elapsed: float) -> Dictionary:
	return _drive(current, elapsed, true)


## The World refused the current step's committed outcome: nothing happened.
func commit_rejected(current, execution_id: StringName) -> Dictionary:
	if current == null or current.steps.is_empty() or _execution_id(current) != execution_id:
		return {"handled": false}
	var result := _fail(&"world_commit_rejected")
	_report_rejection(result, current, current.steps[0], execution_id)
	return result


func _drive(current, elapsed: float, may_finish: bool) -> Dictionary:
	if current == null or current.steps.is_empty():
		return _result(false, &"not_handled")
	var step = current.steps[0]
	var execution_id := _execution_id(current)
	var state = null if execution_id == &"" else _action_execution.get_state(execution_id)
	if state != null:
		if state.is_active():
			return _result(true, &"action_running")
		if not may_finish:
			return _result(true, &"action_ended")
		return _finish_step() if state.completed else _fail(&"action_interrupted")
	if _actor_is_busy():
		# Another execution is still the actor's; its own duration bounds this wait.
		return _result(true, &"actor_busy")

	_intention_store.add_step_time(elapsed)
	if may_finish and current.step_elapsed > step.time_limit:
		return _fail(&"step_timed_out")

	if step.role_name != &"" and not _from_afar(step):
		if not current.bindings.has(step.role_name):
			return _fail(&"missing_participant") if may_finish else _result(true, &"missing_participant")
		var target_ref = current.bindings.get_subject(step.role_name)
		var status: int = _motion.get_status(_actor_ref)
		var motion_target = _motion.get_target(_actor_ref)
		var on_target: bool = motion_target != null and motion_target.equals(target_ref)
		if on_target and status == MotionPort.MotionStatus.MOVING:
			return _result(true, &"moving", true)
		if on_target and (status == MotionPort.MotionStatus.BLOCKED or status == MotionPort.MotionStatus.ROUTE_INVALID):
			var reason: StringName = &"route_blocked" if status == MotionPort.MotionStatus.BLOCKED else &"route_invalid"
			return _fail(reason) if may_finish else _result(true, reason)
		if not (on_target and status == MotionPort.MotionStatus.ARRIVED):
			if status == MotionPort.MotionStatus.MOVING:
				_motion.cancel_move(_actor_ref)
			if not _motion.request_move(_actor_ref, target_ref):
				return _fail(&"move_rejected") if may_finish else _result(true, &"move_rejected")
			return _result(true, &"move_requested", true)

	if step.kind == ActivityStep.Kind.MOVE:
		return _finish_step() if may_finish else _result(true, &"arrived")
	return _start_action(current, step, execution_id, may_finish)


func _from_afar(step) -> bool:
	if step.kind != ActivityStep.Kind.ACT:
		return false
	var resolution = _content.get_action_resolution_definition(step.resolution_id)
	var definition = null if resolution == null else _content.get_action_definition(resolution.action_id)
	return definition != null and definition.at_range


func _start_action(current, step, execution_id: StringName, may_finish: bool) -> Dictionary:
	var resolution = _content.get_action_resolution_definition(step.resolution_id)
	var definition = null if resolution == null else _content.get_action_definition(resolution.action_id)
	var bindings = RoleBinding.new()
	if step.kind == ActivityStep.Kind.FETCH:
		bindings.bind(&"target", current.bindings.get_subject(step.role_name))
	else:
		bindings = current.bindings.duplicate_binding()
	bindings.bind(_actor_role, _actor_ref)
	if definition == null or _action_execution.start(execution_id, definition, resolution, bindings) == null:
		var reason: StringName = &"unknown_action" if definition == null else &"action_start_rejected"
		if not may_finish:
			return _result(true, reason)
		var failed := _fail(reason)
		if definition != null:
			failed["events"] = [_rejection(definition.id, bindings, execution_id)]
		return failed
	var result := _result(true, &"action_started")
	result["started"] = true
	result["execution_id"] = execution_id
	return result


func _finish_step() -> Dictionary:
	var remaining: int = _intention_store.complete_step().value.steps.size()
	if remaining > 0:
		var next := _result(true, &"step_completed")
		next["continuing"] = true
		return next
	_intention_store.clear(&"completed")
	var result := _result(true, &"activity_completed")
	result["trigger"] = ReconsiderationGate.Trigger.ACTION_OR_INTENTION_COMPLETION
	return result


func _fail(reason: StringName) -> Dictionary:
	_motion.cancel_move(_actor_ref)
	_intention_store.clear(reason)
	var result := _result(true, reason)
	result["trigger"] = ReconsiderationGate.Trigger.ACTION_INVALIDATION
	return result


func _actor_is_busy() -> bool:
	for state in _action_execution.active_states():
		if state.bindings.has(_actor_role) and state.bindings.get_subject(_actor_role).equals(_actor_ref):
			return true
	return false


func _report_rejection(result: Dictionary, current, step, execution_id: StringName) -> void:
	var resolution = _content.get_action_resolution_definition(step.resolution_id)
	if resolution == null:
		return
	var bindings = RoleBinding.new()
	if step.kind == ActivityStep.Kind.FETCH:
		bindings.bind(&"target", current.bindings.get_subject(step.role_name))
	else:
		bindings = current.bindings.duplicate_binding()
	bindings.bind(_actor_role, _actor_ref)
	result["events"] = [_rejection(resolution.action_id, bindings, execution_id)]


func _rejection(action_id, bindings, execution_id: StringName):
	return WorldEvent.new(DomainId.event_definition(ContentRegistry.ATTEMPT_REJECTED_EVENT), action_id, bindings, execution_id)


## Unique per commitment and step, and derived, so restore finds the execution.
func _execution_id(current) -> StringName:
	var step = current.steps[0]
	if step.kind == ActivityStep.Kind.MOVE:
		return &""
	return StringName("activity_%s_%d_%s" % [String(current.selected_step_id), current.steps.size(), String(step.resolution_id)])


func _result(handled: bool, reason: StringName, moving: bool = false) -> Dictionary:
	return {
		"handled": handled,
		"started": false,
		"moving": moving,
		"continuing": false,
		"trigger": NO_TRIGGER,
		"reason": reason,
	}
