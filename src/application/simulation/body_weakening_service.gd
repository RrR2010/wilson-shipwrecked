class_name BodyWeakeningService
extends RefCounted

## Application boundary weakening Wilson's body from grounded outcomes and from
## needs left at their worst. Weakening is bounded by a floor, so it never kills:
## death needs another grounded cause. The body owner does the mutation.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")
const WeakeningDefinition = preload("res://src/domain/content/weakening_definition.gd")

## Calibration starts.
const VITALITY_FLOOR := 0.2
const WEAK_VITALITY := 0.5

var _body
var _drives
var _definitions: Array
## KnockDefinition, or null where nothing hits him.
var _knocks
var _applied_execution_ids: Dictionary = {}


func _init(body_state, drive_state, definitions: Array, knocks = null) -> void:
	_knocks = knocks
	assert(body_state != null and drive_state != null, "BodyWeakeningService requires body and needs")
	_body = body_state
	_drives = drive_state
	_definitions = definitions.duplicate()


## Returns the vitality this committed outcome took.
func apply_grounded(outcome, world_commit_result) -> float:
	if not world_commit_result.ok or _applied_execution_ids.has(outcome.execution_id):
		return 0.0
	var before: float = _body.vitality
	for definition in _definitions:
		if definition.action_id == outcome.action_id.value and definition.event_id == outcome.event_type.value:
			_body.weaken(definition.amount, VITALITY_FLOOR)
	_applied_execution_ids[outcome.execution_id] = true
	return before - _body.vitality


## Blows that reached him, by their force (KnockDefinition). Returns occurrence id ->
## the vitality each took.
func apply_blows(events: Array) -> Dictionary:
	var result := {}
	for event in events:
		if _knocks == null or event.event_type.value != _knocks.event or not event.bindings.get_subject(&"target").equals(RuntimeWorldRef.wilson()):
			continue
		var before: float = _body.vitality
		_body.weaken(minf(_knocks.most, _knocks.harm * float(event.details.get("force", 0.0))), VITALITY_FLOOR)
		result[event.execution_id] = before - _body.vitality
	return result


## Hurts and sickness an interaction rule did to him. Returns the vitality they took.
func apply_felt(felt: Array) -> float:
	var before: float = _body.vitality
	for one in felt:
		var harm := BodyEffect.harm(one)
		if harm > 0.0:
			_body.weaken(harm, VITALITY_FLOOR)
	return before - _body.vitality


func advance(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	var worn := 0.0
	var pressing := false
	for definition in _definitions:
		if definition.need_id == &"":
			continue
		var value: float = _drives.value(definition.need_id)
		if value >= definition.at:
			worn = maxf(worn, definition.per_second)
		pressing = pressing or value >= DriveState.PRESSING_ENTER
	if worn > 0.0:
		_body.weaken(worn * elapsed, VITALITY_FLOOR)
	elif not pressing:
		_body.recover(recovery_per_second() * elapsed)


## The slowest recovery any declared weakening allows; the default with none declared.
func recovery_per_second() -> float:
	if _definitions.is_empty():
		return WeakeningDefinition.DEFAULT_RECOVERY_PER_SECOND
	return _definitions.map(func(definition): return definition.recovery_per_second).min()


func is_weak() -> bool:
	return _body.vitality <= WEAK_VITALITY
