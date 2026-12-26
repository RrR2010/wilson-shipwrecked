extends "res://tests/headless/support/emotion_case.gd"

## Through the real services: repeated misses frustrate him, the outburst is offered,
## strong emotion clears unrelated wants, and a save keeps the next choice.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")


func _run() -> void:
	_misses_frustrate_him()
	_strong_emotion_clears_unrelated_wants()
	_same_choices_after_a_save()
	_completed = true


func _misses_frustrate_him() -> void:
	var angry := false
	for seed in range(1, 12):
		var rig = _rig(seed, {&"thirst": 0.9})
		if rig == null:
			return
		_look(rig)
		_choose(rig, "take stone_1")
		_finish(rig)
		var misses := 0
		for index in range(4):
			if not _acts(rig).has("strike coconut_1 stone_1"):
				break
			_choose(rig, "strike coconut_1 stone_1")
			_finish(rig)
			misses += 1
			if rig.emotions.active().any(func(state): return state.emotion == &"frustration"):
				angry = true
				_expect(_term(_acts(rig)["kick coconut_1"], DecisionRules.Term.EMOTION) > 0.0, "he may kick the thing that will not open")
				return
	_expect(angry, "some seed misses twice and frustrates him")


func _strong_emotion_clears_unrelated_wants() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(rig, "spring_1"))
	rig.owners.current_intention.add_want(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"talk_to"), bindings, &"runner_up", 0.4, [])
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 1.0, 90.0, _ref(rig, "coconut_1"), &"coconut")
	rig.owners.current_intention.drain_events()
	var decision = rig.router.resolve(rig.source.generate())
	_expect(decision.agenda.drops.any(func(drop): return drop[1] == &"overwhelming_emotion"), "the unrelated want goes: %s" % [decision.agenda.drops])


func _same_choices_after_a_save() -> void:
	var rig = _rig(7, {&"hunger": 0.7, &"thirst": 0.7, &"stimulation": 0.6})
	if rig == null:
		return
	for index in range(30):
		rig.step()
	rig.emotions.raise(&"fear", &"harm_expected", 0.8, 180.0, null, &"red_mushroom", &"eat", 0.35)
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored == null:
		return
	_expect_equal(_keys(restored), _keys(rig), "same options and reasons")


func _keys(rig) -> Array:
	var found: Array = []
	var acts := _acts(rig)
	var names: Array = acts.keys()
	names.sort()
	for act in names:
		found.append([act, acts[act].reasons.map(func(reason): return "%d %.4f" % [reason.term, reason.value])])
	return found
