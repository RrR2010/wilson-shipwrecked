class_name ChangeLog
extends RefCounted

## Which things changed lately, for a cache that would rather not start over. Not
## saved. A reader keeps the cursor it read up to; one that fell too far behind is
## told so and starts over.

## Changes remembered: more than a busy step makes, and few enough to go through.
const LENGTH := 256

var _entries: Array = []
## Cursor of the first entry still held.
var _first := 0


func note(subject) -> void:
	_entries.append(subject)
	if _entries.size() > LENGTH * 2:
		_first += LENGTH
		_entries = _entries.slice(LENGTH)


func cursor() -> int:
	return _first + _entries.size()


## What was noted after `since`, or null when that is no longer known.
func after(since: int) -> Variant:
	if since < _first or cursor() - since > LENGTH:
		return null
	return _entries.slice(since - _first)
