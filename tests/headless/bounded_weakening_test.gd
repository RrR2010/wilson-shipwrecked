extends "res://tests/headless/support/emotion_case.gd"

## A bad experiment weakens Wilson and frightens him but never kills him; long
## hunger weakens him visibly after about one game day and he recovers when fed.

const WilsonBodyState = preload("res://src/domain/world/wilson_body_state.gd")
const BodyWeakeningService = preload("res://src/application/simulation/body_weakening_service.gd")


func _run() -> void:
	_one_experiment_never_kills()
	_long_hunger_weakens_and_passes()
	_completed = true


func _one_experiment_never_kills() -> void:
	var rig = _rig(5, {&"hunger": 0.7})
	if rig == null:
		return
	_look(rig)
	_choose(rig, "eat mushroom_1")
	_finish(rig)
	var body = rig.owners.wilson_body_state
	_expect(absf(body.vitality - 0.65) < 0.0001 and body.alive, "weakened: %s" % body.vitality)
	_expect_equal(rig.emotions.active().map(func(state): return String(state.emotion)), ["fear"], "and afraid")
	_expect(_term(_acts(rig)["eat mushroom_1"], DecisionRules.Term.DANGER) > 0.0, "he believes it harms")
	for index in range(10):
		body.weaken(0.35, BodyWeakeningService.VITALITY_FLOOR)
	_expect(body.alive and body.vitality == BodyWeakeningService.VITALITY_FLOOR, "no number of bad bites kills: %s" % body.vitality)
	var worn = WilsonBodyState.new(0.05)
	worn.weaken(0.35, BodyWeakeningService.VITALITY_FLOOR)
	_expect_equal(worn.vitality, 0.05, "weakening never heals an injury")
	var restored = rig.restored_copy()
	_expect(restored != null and restored.owners.wilson_body.vitality == body.vitality, "weakness is saved")


func _long_hunger_weakens_and_passes() -> void:
	var rig = _rig(5, {&"hunger": 1.0})
	if rig == null:
		return
	var body = rig.owners.wilson_body_state
	var service = BodyWeakeningService.new(body, rig.owners.drives, rig.content.weakening_definitions())
	for index in range(120):
		service.advance(5.0)
	_expect(service.is_weak() and body.vitality > BodyWeakeningService.VITALITY_FLOOR, "weak after one game day: %s" % body.vitality)
	for index in range(1000):
		service.advance(5.0)
	_expect(body.alive and body.vitality == BodyWeakeningService.VITALITY_FLOOR, "weakening alone never kills")
	rig.owners.drives.set_value(&"hunger", 0.1)
	for index in range(240):
		service.advance(5.0)
	_expect(not service.is_weak(), "fed, he recovers: %s" % body.vitality)
