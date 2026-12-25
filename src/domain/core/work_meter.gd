class_name WorkMeter
extends RefCounted

## Counts units of work done, so step cost can be measured and budgeted without
## depending on machine speed. Off unless a measurement starts it; nothing in the
## simulation reads the counts.

## Dictionary of name -> count while a measurement runs.
static var _counts = null


static func start() -> void:
	_counts = {}


static func stop() -> Dictionary:
	var result: Dictionary = {} if _counts == null else _counts
	_counts = null
	return result


static func add(counter: StringName, amount: int = 1) -> void:
	if _counts != null:
		_counts[counter] = _counts.get(counter, 0) + amount
