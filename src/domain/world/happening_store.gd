class_name HappeningStore
extends "res://src/domain/core/state_owner.gd"

## World owner of what is still going on: an event that takes time to play out, such
## as something falling. Its outcome is World truth from the start; how long it takes
## comes from the event's definition (HappeningService), never from a picture. Until it ends the things
## it happens to cannot be used, and whoever draws it has the same time to show it.

const MAX_HAPPENINGS := 16

## Oldest first: {event, subject, elapsed, seconds, from: Vector2 or null}.
var _happenings: Array = []


func happenings() -> Array:
	return _happenings


## `from` is where the thing was as it began, when it goes somewhere.
func begin(event: StringName, subject, seconds: float, from = null) -> void:
	assert(event != &"" and subject != null, "A happening has an event and a subject")
	assert(is_finite(seconds) and seconds > 0.0, "A happening takes time")
	_happenings = _happenings.filter(func(held): return not held.subject.equals(subject))
	_happenings.append({"event": event, "subject": subject, "elapsed": 0.0, "seconds": seconds, "from": from})
	if _happenings.size() > MAX_HAPPENINGS:
		_happenings.pop_front()


func advance(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	for held in _happenings:
		held.elapsed += elapsed
	_happenings = _happenings.filter(func(held): return held.elapsed < held.seconds - 0.00001)


## Seconds until nothing is happening to it any more.
func left(subject) -> float:
	for held in _happenings:
		if held.subject.equals(subject):
			return held.seconds - held.elapsed
	return 0.0


func snapshot_entries() -> Array:
	return _happenings.duplicate(true)


func restore(entries: Array) -> void:
	assert(entries.size() <= MAX_HAPPENINGS, "Saved happenings exceed their bounds")
	_happenings = entries
