class_name CompositeSelectedIntentionExecutor
extends RefCounted

## Deterministic composition boundary for intention executors.
##
## Delegates own the actual execution semantics and must return a Dictionary with
## `handled`. This compositor owns no gameplay policy: it simply asks authored
## delegates in stable construction order and returns the first handled result.

var _delegates: Array = []


func _init(p_delegates: Array) -> void:
	assert(not p_delegates.is_empty(), "CompositeSelectedIntentionExecutor requires delegates")
	for delegate in p_delegates:
		assert(delegate != null and delegate.has_method("apply"), "Intention executor delegates must implement apply()")
		assert(delegate.has_method("advance"), "Intention executor delegates must implement advance()")
		_delegates.append(delegate)


func apply(current_intention) -> Dictionary:
	return _dispatch(&"apply", current_intention)


func advance(current_intention) -> Dictionary:
	return _dispatch(&"advance", current_intention)


## Timed progression for delegates that need it; others advance as before.
func advance_activity(current_intention, elapsed: float) -> Dictionary:
	return _dispatch(&"advance_activity", current_intention, elapsed)


func commit_rejected(current_intention, execution_id: StringName) -> Dictionary:
	for delegate in _delegates:
		if not delegate.has_method("commit_rejected"):
			continue
		var result: Dictionary = delegate.commit_rejected(current_intention, execution_id)
		if bool(result.get("handled", false)):
			return result
	return {"handled": false}


func _dispatch(method: StringName, current_intention, elapsed: float = 0.0) -> Dictionary:
	for delegate in _delegates:
		var result: Dictionary
		if method == &"advance_activity":
			result = delegate.advance_activity(current_intention, elapsed) if delegate.has_method(method) else delegate.advance(current_intention)
		else:
			result = delegate.call(method, current_intention)
		if bool(result.get("handled", false)):
			return result
	return {
		"handled": false,
		"started": false,
		"reason": &"not_handled",
	}
