extends "res://tests/headless/support/emotion_case.gd"

## Emotions are few, bounded, about a subject and gone when faded; they survive a save.

const EmotionStore = preload("res://src/domain/cognition/emotion_store.gd")


func _run() -> void:
	_bounded_and_fading()
	_persisted()
	_completed = true


func _bounded_and_fading() -> void:
	var store = EmotionStore.new()
	store.raise(&"fear", &"harm_expected", 0.6, 100.0, null, &"toad")
	store.raise(&"fear", &"harm_expected", 0.6, 100.0, null, &"toad")
	_expect_equal(store.active().size(), 1, "one per emotion and subject")
	_expect_equal(store.active()[0].intensity(), 0.6, "a repeat does not fill a reservoir")
	store.advance(50.0)
	_expect(absf(store.active()[0].intensity() - 0.3) < 0.0001, "fades: %s" % store.active()[0].intensity())
	store.raise(&"fear", &"harm_expected", 0.5, 100.0, null, &"toad")
	_expect_equal(store.active()[0].intensity(), 0.5, "a new cause refreshes it")
	for index in range(6):
		store.raise(&"anger", &"goal_blocked_by_actor", 0.2 + 0.1 * index, 100.0, null, StringName("thing_%d" % index))
	_expect_equal(store.active().size(), 4, "at most four")
	_expect(store.active().all(func(state): return state.intensity() >= 0.45), "the weakest give way")
	store.raise(&"joy", &"better_than_expected", 7.0, 10.0, null, &"toad")
	_expect(store.strongest() <= 1.0, "intensity stays within 1")
	store.advance(1000.0)
	_expect_equal(store.active().size(), 0, "nothing outlives its fade")


func _persisted() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 0.7, 90.0, _ref(rig, "coconut_1"), &"coconut")
	rig.emotions.raise(&"fear", &"harm_expected", 0.8, 180.0, null, &"red_mushroom", &"eat", 0.35)
	rig.emotions.advance(9.0)
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored == null:
		return
	_expect_equal(_describe(restored.emotions), _describe(rig.emotions), "same emotions after a save")


func _describe(store) -> Array:
	return store.active().map(func(state): return [state.key(), String(state.appraisal), snappedf(state.intensity(), 0.0001), state.answered, state.harm])
