class_name ActorActWorldAdvance
extends RefCounted

## Composition boundary: the wrapped World advance, plus what other actors do. Their
## committed events enter perception like any other.

const WorldAdvanceResult = preload("res://src/application/simulation/world_advance_result.gd")

var _inner
var _acts


func _init(inner, actor_acts) -> void:
	assert(inner != null and inner.has_method("advance"), "ActorActWorldAdvance requires World advance service")
	assert(actor_acts != null, "ActorActWorldAdvance requires ActorActService")
	_inner = inner
	_acts = actor_acts


## A commit by someone else, as far as it touches the actors.
func apply_grounded(commit_result) -> void:
	_acts.apply_grounded(commit_result)


func react(committed_events: Array) -> WorldAdvanceResult:
	return _inner.react(committed_events) if _inner.has_method("react") else WorldAdvanceResult.new()


func advance(elapsed: float, step):
	var result = _inner.advance(elapsed, step)
	var acted: Dictionary = _acts.advance(elapsed)
	var changes = result.change_set.duplicate_set()
	for change in acted["change_set"].changes:
		changes.add(change)
	var set_off := react(acted["events"])
	changes.append_set(set_off.change_set)
	var combined = WorldAdvanceResult.new(result.events + acted["events"] + set_off.events, result.diagnostics, changes)
	combined.felt_harm = result.felt_harm
	combined.regrown_units = result.regrown_units
	return combined
