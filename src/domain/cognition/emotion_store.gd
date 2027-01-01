class_name EmotionStore
extends "res://src/domain/core/state_owner.gd"

## Wilson cognition owner of his emotions (GUARDS_AND_CALIBRATION.md §8): at most
## MAX_ACTIVE, intensity within [0,1], each about one subject and fading to
## nothing. A repeat refreshes and never accumulates.

const EmotionState = preload("res://src/domain/cognition/emotion_state.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")

const MAX_ACTIVE := 4
const EVENT_LIMIT := 32

var _states: Dictionary = {}
var _events: Array = []


func raise(emotion: StringName, appraisal: StringName, intensity: float, fade: float, subject = null, kind: StringName = &"", action: StringName = &"", harm: float = 0.0):
	assert(emotion != &"" and appraisal != &"", "An emotion requires an id and a cause")
	assert(subject != null or kind != &"", "An emotion is about something")
	assert(is_finite(intensity) and is_finite(fade) and fade > 0.0, "Emotion values must be finite and fade")
	var state = EmotionState.new()
	state.emotion = emotion
	state.appraisal = appraisal
	state.peak = clampf(intensity, 0.0, 1.0)
	state.fade = fade
	state.subject = subject
	state.kind = kind
	state.action = action
	state.harm = clampf(harm, 0.0, 1.0)
	var held = _states.get(state.key())
	if held != null:
		state.harm = maxf(state.harm, held.harm)
		if state.peak < held.intensity():
			held.harm = state.harm
			return held
		if not held.answered:
			state.blows = held.blows
	_states[state.key()] = state
	_record(&"raised", state)
	while _states.size() > MAX_ACTIVE:
		var weakest = null
		for other in active():
			if weakest == null or other.intensity() < weakest.intensity():
				weakest = other
		_states.erase(weakest.key())
		_record(&"displaced", weakest)
	return state


## Stable key order. Read-only use.
func active() -> Array:
	var keys: Array = _states.keys()
	keys.sort()
	return keys.map(func(key): return _states[key])


func strongest() -> float:
	var result := 0.0
	for state in _states.values():
		result = maxf(result, state.intensity())
	return result


## `content` answers `get_emotion_definition(id)`.
func reach_shift(content) -> float:
	var result := 0.0
	for state in _states.values():
		var definition = content.get_emotion_definition(state.emotion)
		if definition != null:
			result = maxf(result, definition.reach_shift * state.intensity())
	return minf(Rules.JOY_SHIFT_CAP, result)


## The strongest emotion that does not widen reach: what presses on him.
func distress(content) -> float:
	var result := 0.0
	for state in _states.values():
		var definition = content.get_emotion_definition(state.emotion)
		if definition != null and definition.reach_shift <= 0.0:
			result = maxf(result, state.intensity())
	return result


func advance(elapsed: float) -> void:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	for state in active():
		state.age += elapsed
		if state.age >= state.fade:
			_states.erase(state.key())
			_record(&"faded", state)


func mark_answered(state) -> void:
	if not state.answered:
		state.answered = true
		_record(&"answered", state)


## A reason to feel it less: half of what is left of it goes, and it fades as it did.
func halve(state) -> void:
	state.peak *= 0.5
	_record(&"eased", state)


## Returns how often he has now confronted it in vain.
func count_blow(state) -> int:
	state.blows += 1
	return state.blows


func clear() -> void:
	_states.clear()


## Puts back a saved emotion exactly, without recording a change.
func restore_entry(state) -> void:
	assert(_states.size() < MAX_ACTIVE and not _states.has(state.key()), "Saved emotions exceed their bounds")
	_states[state.key()] = state


## Changes since the last call, oldest first; diagnostics, not state.
func drain_events() -> Array:
	var result := _events
	_events = []
	return result


func _record(change: StringName, state) -> void:
	_events.append({
		"change": change, "emotion": state.emotion, "appraisal": state.appraisal,
		"subject": state.subject, "kind": state.kind, "intensity": state.intensity(),
	})
	if _events.size() > EVENT_LIMIT:
		_events.pop_front()


func snapshot_entries() -> Array:
	return active()
