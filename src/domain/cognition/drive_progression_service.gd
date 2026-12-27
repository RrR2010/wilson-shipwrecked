class_name DriveProgressionService
extends RefCounted

## Owner-local drive progression policy. Keeps time-based motivational updates
## outside application orchestration while mutating only the DriveState owner.

const Purpose = preload("res://src/domain/cognition/purpose.gd")

var _drive_state
var _rates_per_second: Dictionary
var _exposure


## `exposure` (rates(base) -> Dictionary) adds what his surroundings make rise.
func _init(drive_state, rates_per_second: Dictionary, exposure = null) -> void:
	assert(drive_state != null, "DriveProgressionService requires DriveState")
	_drive_state = drive_state
	_rates_per_second = rates_per_second.duplicate(true)
	_exposure = exposure


func advance(elapsed: float):
	return _drive_state.advance(elapsed, _rates_per_second if _exposure == null else _exposure.rates(_rates_per_second))


## What he has just decided. An act taken up for a need opens a sitting for it or goes
## on with one; anything else ends it, and keeping to what he does changes nothing.
func took_up(decision_result) -> void:
	if decision_result.regime == &"keep":
		return
	var winner = decision_result.selected_candidate
	var purpose: String = "" if winner == null or not ("reasons" in winner) else Purpose.of(winner.reasons)
	if purpose.begins_with(Purpose.NEED):
		_drive_state.take_up_relief(StringName(purpose.trim_prefix(Purpose.NEED)))
	else:
		_drive_state.end_relief()


func drive_state():
	return _drive_state
