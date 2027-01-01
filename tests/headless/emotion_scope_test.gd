extends "res://tests/headless/support/emotion_case.gd"

## Fear stays on its subject; outbursts are offered in extreme states only, compete
## like any option and are answered once.

const DecisionCore = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")


func _run() -> void:
	_fear_stays_on_its_subject()
	_an_outburst_needs_an_extreme_state_and_competes()
	_joy_repeats_and_widens_reach()
	_completed = true


func _fear_stays_on_its_subject() -> void:
	var rig = _rig(5, {&"hunger": 0.7})
	if rig == null:
		return
	_look(rig)
	var calm := _acts(rig)
	rig.emotions.raise(&"fear", &"harm_expected", 0.8, 180.0, null, &"red_mushroom", &"eat", 0.35)
	var afraid := _acts(rig)
	_expect(_term(afraid["eat mushroom_1"], DecisionRules.Term.DANGER) > 0.0, "the feared thing looks dangerous")
	for act in calm:
		if not act.ends_with("mushroom_1"):
			_expect_equal(_worth_terms(afraid[act], true), _worth_terms(calm[act], true), "fear leaves %s alone, but for what is new" % act)
	_expect(_term(afraid["back_away mushroom_1"], DecisionRules.Term.EMOTION) > 0.0, "he may back away from it")
	_expect_equal(_term(afraid["back_away mushroom_1"], DecisionRules.Term.DANGER), 0.0, "backing away is not dangerous")
	_expect_equal(_term(afraid["back_away spring_1"], DecisionRules.Term.EMOTION), 0.0, "not from the spring")
	rig.emotions.advance(200.0)
	_expect_equal(_worth_terms(_acts(rig)["eat mushroom_1"]), _worth_terms(calm["eat mushroom_1"]), "faded fear changes nothing")


func _an_outburst_needs_an_extreme_state_and_competes() -> void:
	var rig = _rig(5, {&"thirst": 0.95})
	if rig == null:
		return
	_look(rig)
	var coconut = _ref(rig, "coconut_1")
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 0.2, 90.0, coconut, &"coconut")
	_expect_equal(_term(_acts(rig)["kick coconut_1"], DecisionRules.Term.EMOTION), 0.0, "mild anger is no outburst")
	rig.emotions.raise(&"anger", &"goal_blocked_by_actor", 1.0, 90.0, coconut, &"coconut")
	var offered := _acts(rig)
	var kick = offered["kick coconut_1"]
	_expect(_term(kick, DecisionRules.Term.EMOTION) > 0.5, "furious, kicking it pulls")
	_expect_equal(kick.rung, DecisionRules.Rung.ROUTINE, "an outburst needs no reach")
	_expect_equal(_term(offered["kick stone_1"], DecisionRules.Term.EMOTION), 0.0, "only the thing that frustrates him")
	var mind = DecisionMind.derive({&"thirst": rig.owners.drives.urgency(&"thirst")}, 0.85, 0.0, [])
	var record = DecisionCore.new().what_now(rig.offers(rig.source.generate()), mind, rig.owners.run_random)
	var kicked = record.entry(kick.stable_key())
	var drink = record.entry(offered["drink spring_1"].stable_key())
	_expect(drink.exclusion == &"" and drink.worth > kicked.worth, "urgent thirst outweighs the outburst: %s %s" % [drink.worth, kicked.worth])
	# Three kicks in vain are enough; it may give way sooner.
	for index in range(3):
		if _term(_acts(rig)["kick coconut_1"], DecisionRules.Term.EMOTION) > 0.0:
			_choose(rig, "kick coconut_1")
			_finish(rig)
	_expect_equal(_term(_acts(rig)["kick coconut_1"], DecisionRules.Term.EMOTION), 0.0, "vented, not again")
	_expect(rig.emotions.strongest() > 0.0, "he is still angry until it fades")


func _joy_repeats_and_widens_reach() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var calm: float = _term(_acts(rig)["talk_to stone_1"], DecisionRules.Term.EMOTION)
	rig.emotions.raise(&"joy", &"better_than_expected", 0.8, 120.0, _ref(rig, "stone_1"), &"stone", &"talk_to")
	var happy := _acts(rig)
	_expect(_term(happy["talk_to stone_1"], DecisionRules.Term.EMOTION) > calm, "he wants to do it again")
	_expect_equal(_term(happy["talk_to spring_1"], DecisionRules.Term.EMOTION), 0.0, "with that kind of thing only")
	_expect(_term(happy["jig stone_1"], DecisionRules.Term.EMOTION) > 0.0, "or celebrate")
	_expect(rig.emotions.reach_shift(rig.content) > 0.0 and rig.emotions.reach_shift(rig.content) <= 0.15, "joy widens reach a little")


func _worth_terms(candidate, but_new := false) -> Array:
	return candidate.reasons.filter(func(reason): return not but_new or reason.term != DecisionRules.Term.CURIOSITY).map(func(reason): return "%d %s %.6f" % [reason.term, reason.key, reason.value])
