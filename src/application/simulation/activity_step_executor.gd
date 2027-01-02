class_name ActivityStepExecutor
extends RefCounted

const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const HandRoom = preload("res://src/domain/world/hand_room.gd")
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
## HappeningStore, read only; null where nothing takes time.
var _happenings
## WorldQuery and AttentionStore, read only: what he holds and what he has lately been
## busy with. Null runs never put anything down.
var _world
var _attention
## [resolution, action, role] of the content's way to put a thing down, or null.
var _letting_go = null

## Things of this many activities back may yet be of use.
const KEPT_ACTIVITIES := 2


func _init(motion, action_execution, intention_store, content, actor_ref, actor_role: StringName = &"actor", happenings = null, world = null, attention = null) -> void:
	_happenings = happenings
	_world = world
	_attention = attention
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
	_letting_go = _find_letting_go()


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

	var spare = _to_put_down(current, step)
	if spare != null:
		return _put_down(current, spare)

	_intention_store.add_step_time(elapsed)
	if may_finish and current.step_elapsed > step.time_limit:
		return _fail(&"step_timed_out")

	if step.role_name != &"" and not _from_afar(current, step):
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
	if step.role_name != &"" and _motion.get_status(_actor_ref) == MotionPort.MotionStatus.MOVING:
		# Near enough to see it well.
		_motion.cancel_move(_actor_ref)
	return _start_action(current, step, execution_id, may_finish)


func _find_letting_go():
	if _world == null or _attention == null or _content.hands <= 0:
		return null
	for resolution in _content.action_resolution_definitions():
		var action = _content.get_action_definition(resolution.action_id)
		if action.aside and resolution.effects.any(func(effect): return effect.kind == ActionEffect.Kind.REMOVE_RELATION \
				and effect.object_role == _actor_role and HandRoom.names().has(effect.semantic_id.value)):
			return [resolution, action, resolution.effects[0].subject_role]
	return null


## What he puts down before going on: what he is done with, and whatever leaves no
## hand for what this step takes up. Null for nothing.
func _to_put_down(current, step):
	if _letting_go == null:
		return null
	var held: Array = HandRoom.held(_world, _actor_ref)
	if held.is_empty():
		return null
	var bound: Array = current.bindings.role_names().map(func(role): return current.bindings.get_subject(role))
	var spare: Array = held.filter(func(subject): return not _has(bound, subject))
	var act = _act_of(step)
	if act != null and act.empty_handed and not spare.is_empty():
		return spare[0]
	var lately: Array = _attention.trail().slice(0, KEPT_ACTIVITIES)
	for subject in spare:
		if not lately.any(func(done): return _has(done.subjects, subject)):
			return subject
	var taken = _taken_up(current, step)
	if taken == null or _has(held, taken) or HandRoom.taken_by(_world, held + [taken]) <= _content.hands:
		return null
	if not spare.is_empty():
		# What he used longest ago goes first.
		spare.reverse()
		var trail: Array = _attention.trail()
		spare.sort_custom(func(a, b): return _last_used(trail, a) > _last_used(trail, b))
		return spare[0]
	# Something of this very activity that can wait beside him.
	for role in current.bindings.role_names():
		var subject = current.bindings.get_subject(role)
		if _has(held, subject) and not _needed_in_hand(current, role):
			return subject
	return null


static func _has(subjects: Array, wanted) -> bool:
	return subjects.any(func(subject): return subject.equals(wanted))


static func _last_used(trail: Array, subject) -> int:
	for index in range(trail.size()):
		if _has(trail[index].subjects, subject):
			return index
	return trail.size()


func _needed_in_hand(current, role: StringName) -> bool:
	var act = _content.get_action_resolution_definition(current.steps[-1].resolution_id)
	return act != null and _asks_to_hold(_content.get_action_definition(act.action_id).requirements, role)


func _asks_to_hold(predicate, role: StringName) -> bool:
	return (predicate.role_name == role and predicate.other_role_name == _actor_role) \
			or predicate.children.any(func(child): return _asks_to_hold(child, role))


## The thing this step would put in his hands, or null.
func _taken_up(current, step):
	var resolution = null if step.kind == ActivityStep.Kind.MOVE else _content.get_action_resolution_definition(step.resolution_id)
	if resolution == null:
		return null
	for effect in resolution.effects:
		if effect.kind == ActionEffect.Kind.CREATE_RELATION and effect.object_role == _actor_role and HandRoom.names().has(effect.semantic_id.value):
			var role: StringName = step.role_name if step.kind == ActivityStep.Kind.FETCH else effect.subject_role
			return current.bindings.get_subject(role) if current.bindings.has(role) else null
	return null


## Whatever comes of it, he does not try the same one twice in one step.
func _put_down(current, subject) -> Dictionary:
	var id := StringName("put_down_%s_%d_%s" % [current.selected_step_id, current.steps.size(), subject.sort_key()])
	var bindings = RoleBinding.new()
	bindings.bind(_letting_go[2], subject)
	bindings.bind(_actor_role, _actor_ref)
	_motion.cancel_move(_actor_ref)
	if _action_execution.get_state(id) != null or _action_execution.start(id, _letting_go[1], _letting_go[0], bindings) == null:
		return _fail(&"hands_full")
	var result := _result(true, &"putting_down")
	result["started"] = true
	result["execution_id"] = id
	return result


func _from_afar(current, step) -> bool:
	var definition = _act_of(step)
	if definition == null or not definition.at_range:
		return false
	if definition.reads_from <= 0.0 or _world == null or not current.bindings.has(step.role_name):
		return true
	var here = _motion.get_point(_actor_ref) if _motion.get_status(_actor_ref) == MotionPort.MotionStatus.MOVING else null
	if here == null:
		here = _world.get_runtime_point(_actor_ref)
	var there = _world.get_runtime_point(current.bindings.get_subject(step.role_name))
	return here == null or there == null or here.distance_to(there) <= definition.reads_from


## The action of an ACT step, or null.
func _act_of(step):
	var resolution = _content.get_action_resolution_definition(step.resolution_id) if step.kind == ActivityStep.Kind.ACT else null
	return null if resolution == null else _content.get_action_definition(resolution.action_id)


func _start_action(current, step, execution_id: StringName, may_finish: bool) -> Dictionary:
	var resolution = _content.get_action_resolution_definition(step.resolution_id)
	var definition = null if resolution == null else _content.get_action_definition(resolution.action_id)
	var bindings = RoleBinding.new()
	if step.kind == ActivityStep.Kind.FETCH:
		bindings.bind(&"target", current.bindings.get_subject(step.role_name))
	else:
		# What he only walked to has no part in the act.
		for role in current.bindings.role_names():
			if definition == null or definition.roles.has(role):
				bindings.bind(role, current.bindings.get_subject(role))
	bindings.bind(_actor_role, _actor_ref)
	# Nothing is done with what is still falling or rolling.
	if _happenings != null and bindings.role_names().any(func(role): return _happenings.left(bindings.get_subject(role)) > 0.0):
		return _result(true, &"still_happening")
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


## He stops where he is; the step goes on with a new walk when he takes it up again.
func pause() -> void:
	_motion.cancel_move(_actor_ref)


func is_acting() -> bool:
	return _actor_is_busy()


## The act he is in the middle of, or empty.
func acting() -> StringName:
	for state in _action_execution.active_states():
		if state.bindings.has(_actor_role) and state.bindings.get_subject(_actor_role).equals(_actor_ref):
			return state.action_definition.id.value
	return &""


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
