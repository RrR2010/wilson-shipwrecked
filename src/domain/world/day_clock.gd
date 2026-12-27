class_name DayClock
extends RefCounted

## Moves the World's day on: the time lived so far is state, its phase follows from it.
## Mutates EnvironmentState only.

var _environment
var _day


func _init(environment, day) -> void:
	assert(environment != null and day != null, "DayClock requires EnvironmentState and the content's day")
	_environment = environment
	_day = day


func advance(elapsed: float) -> void:
	_environment.pass_time(elapsed)
	_environment.set_daylight_phase(_day.phase_at(_environment.day_elapsed))
