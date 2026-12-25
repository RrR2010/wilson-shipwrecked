class_name CurrentIntentionStore
extends "res://src/domain/core/state_owner.gd"

const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const CurrentIntentionState = preload("res://src/domain/cognition/current_intention_state.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")

## Wilson cognition owner of the agenda: the currently committed intention, the
## single suspended one (a temporary authored interruption such as an immediate
## defensive response) and up to MAX_WANTS loose wants. A want never becomes
## current from here; it has to be chosen again. Every exit is recorded with its
## reason for diagnostics; that record is not state and is not saved.

const EVENT_LIMIT := 32

var _current = null
var _suspended = null
var _wants: Array = []
var _events: Array = []


func current():
	return _current


func has_current() -> bool:
	return _current != null


func suspended():
	return _suspended


func has_suspended() -> bool:
	return _suspended != null


## Oldest first. Read-only use.
func wants() -> Array:
	return _wants.duplicate()


## A full agenda keeps the strongest; what he jumped from is always kept.
func add_want(intention_id, bindings, reason: StringName, strength: float, facts: Array, age: float = 0.0):
	var want = AgendaWant.new(intention_id, bindings, reason, strength, facts, age)
	if _find_want(want.key()) != null:
		return MutationResult.failure(&"want_exists", [want.key()])
	if _wants.size() >= Rules.MAX_WANTS:
		var weakest = _wants[0]
		for held in _wants:
			if held.strength < weakest.strength:
				weakest = held
		if reason != AgendaWant.JUMPED_FROM and strength <= weakest.strength:
			return MutationResult.failure(&"want_too_weak", [want.key()])
		drop_want(weakest.key(), &"displaced")
	_wants.append(want)
	_record(&"want_added", reason, want)
	return MutationResult.success(&"want_added", want)


func drop_want(key: String, reason: StringName):
	assert(reason != &"", "A want leaves only with a reason")
	var want = _find_want(key)
	if want == null:
		return MutationResult.failure(&"no_such_want", [key])
	_wants.erase(want)
	_record(&"want_dropped", reason, want)
	return MutationResult.success(&"want_dropped", want)


func advance_wants(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	for want in wants():
		want.age += elapsed
		if want.age >= Rules.WANT_LIFETIME:
			drop_want(want.key(), &"expired")


## Agenda changes since the last call, oldest first.
func drain_events() -> Array:
	var result := _events
	_events = []
	return result


func select(intention_id, bindings, selected_step_id: StringName, steps: Array = []):
	if _current != null:
		_record(&"current_left", &"replaced", _current)
	_current = CurrentIntentionState.new(intention_id, bindings, selected_step_id, steps)
	return MutationResult.success(&"current_intention_selected", _current)


## Records time the current activity step has waited to start.
func add_step_time(elapsed: float):
	assert(is_finite(elapsed) and elapsed >= 0.0, "Step time must be finite and non-negative")
	if _current == null or _current.steps.is_empty():
		return MutationResult.failure(&"no_current_activity", ["No activity step is current"])
	_current.step_elapsed += elapsed
	return MutationResult.success(&"activity_step_time_added", _current)


## Drops the finished step; the next one becomes current.
func complete_step():
	if _current == null or _current.steps.is_empty():
		return MutationResult.failure(&"no_current_activity", ["No activity step is current"])
	_current.steps.remove_at(0)
	_current.step_elapsed = 0.0
	return MutationResult.success(&"activity_step_completed", _current)


func suspend_current():
	if _current == null:
		return MutationResult.failure(&"no_current_intention", ["No current intention is available to suspend"])
	if _suspended != null:
		return MutationResult.failure(&"suspended_intention_occupied", ["A suspended intention already exists"])
	_suspended = _current
	_current = null
	_record(&"current_left", &"threat", _suspended)
	return MutationResult.success(&"current_intention_suspended", _suspended)


func resume_suspended():
	if _current != null:
		return MutationResult.failure(&"current_intention_occupied", ["Current intention must be empty before resuming"])
	if _suspended == null:
		return MutationResult.failure(&"no_suspended_intention", ["No suspended intention is available to resume"])
	_current = _suspended
	_suspended = null
	return MutationResult.success(&"suspended_intention_resumed", _current)


func clear(reason: StringName):
	assert(reason != &"", "An activity leaves only with a reason")
	var previous = _current
	_current = null
	if previous != null:
		_record(&"current_left", reason, previous)
	return MutationResult.success(&"current_intention_cleared", previous)


func clear_suspended(reason: StringName):
	assert(reason != &"", "An activity leaves only with a reason")
	var previous = _suspended
	_suspended = null
	if previous != null:
		_record(&"suspended_left", reason, previous)
	return MutationResult.success(&"suspended_intention_cleared", previous)


func _find_want(key: String):
	for want in _wants:
		if want.key() == key:
			return want
	return null


func _record(change: StringName, reason: StringName, entry) -> void:
	_events.append({
		"change": change, "reason": reason,
		"intention": entry.intention_id.value, "bindings": entry.bindings,
	})
	if _events.size() > EVENT_LIMIT:
		_events.pop_front()


func snapshot_entries() -> Dictionary:
	return {"current": _current, "wants": wants()}
