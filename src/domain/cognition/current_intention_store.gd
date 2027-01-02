class_name CurrentIntentionStore
extends "res://src/domain/core/state_owner.gd"

const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const CurrentIntentionState = preload("res://src/domain/cognition/current_intention_state.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")
const Pursuit = preload("res://src/domain/cognition/pursuit.gd")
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
## Pursuit, or null.
var _pursuit = null
## He let go of what he was after in this step.
var _let_go := false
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


## What he is after, or null. Read-only use.
func pursuit():
	return _pursuit


## What he has just chosen is for this (Pursuit.served_by), or for nothing when empty.
## What he was after waits with its clock stopped, in place of whatever waited before.
func pursue(served: Dictionary) -> void:
	if served.is_empty():
		if _pursuit != null:
			_pursuit.act = &""
			_pursuit.sought = []
		return
	if _pursuit == null or _pursuit.condition != served["condition"]:
		var before = _pursuit
		_pursuit = Pursuit.new(served["condition"], served["source"])
		if before != null:
			if before.returns_to != null and before.returns_to["condition"] == _pursuit.condition:
				_pursuit.age = Pursuit.LASTS - before.returns_to["left"]
			_pursuit.returns_to = {"condition": before.condition, "source": before.source, "left": before.left()}
	_pursuit.act = served["act"]
	_pursuit.sought = served["sought"].duplicate()


## Puts back a saved one as it was.
func restore_pursuit(held):
	var before = held.returns_to
	if not is_finite(held.age) or held.age < 0.0 or held.left() <= 0.0 or held.failures < 0 or held.failures >= Pursuit.MAX_FAILURES \
			or before != null and (not is_finite(before["left"]) or before["left"] <= 0.0 or before["left"] > Pursuit.LASTS or before["condition"] == held.condition):
		return MutationResult.failure(&"invalid_pursuit", ["Invalid pursuit: %s" % held.condition])
	_pursuit = held
	return MutationResult.success(&"pursuit_restored", held)


## What is no longer wanted (`wanted`: condition -> true) is over, reached or calmed.
func review_pursuit(wanted: Dictionary) -> void:
	if _pursuit == null:
		return
	if _pursuit.returns_to != null and not wanted.has(_pursuit.returns_to["condition"]):
		_pursuit.returns_to = null
	if not wanted.has(_pursuit.condition):
		_end_pursuit()


func advance_pursuit(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	if _pursuit == null:
		return
	_pursuit.age += elapsed
	if _pursuit.left() <= 0.0:
		# At it to the end, he has nothing to let go of.
		_let_go = _let_go or _pursuit.act == &""
		_end_pursuit()


## A try for what he is after that led nowhere.
func pursuit_failed() -> void:
	if _pursuit == null:
		return
	_pursuit.failures += 1
	if _pursuit.failures >= Pursuit.MAX_FAILURES:
		_let_go = true
		_end_pursuit()


## Whether he let go of what he was after since the last call.
func take_let_go() -> bool:
	var result := _let_go
	_let_go = false
	return result


## What waited takes its place again, for the time it had left.
func _end_pursuit() -> void:
	var before = _pursuit.returns_to
	_pursuit = null
	if before != null:
		_pursuit = Pursuit.new(before["condition"], before["source"])
		_pursuit.age = Pursuit.LASTS - before["left"]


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
