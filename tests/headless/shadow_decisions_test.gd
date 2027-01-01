extends "res://tests/headless/support/emotion_case.gd"

## The backward planner asked beside what he really decides: nothing he does changes,
## one act is worth what it is today, further acts come in, and a blow answers a wrong
## done by a thing, never by an animal.

const SCENE := "res://content/scenarios/coconut_scene.json"
const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_nothing_he_does_changes(pack)
	_a_step_to_food(pack)
	_a_blow_answers_a_thing(pack)
	_what_is_new_pulls_less()
	_he_supposes_what_a_shut_fruit_hides(pack)
	_words_are_wasted_on_a_thing(pack)
	_completed = true


func _nothing_he_does_changes(pack: Dictionary) -> void:
	for variant in ["hungry", "hurt"]:
		var changed = ScenarioLayoutLoader.varied(pack, variant)
		var alone = _rig_from(changed)
		var watched = _rig_from(changed)
		if alone == null or watched == null:
			return
		var shadow = watched.composition.decide_in_shadow()
		for index in range(150):
			alone.step()
			watched.step()
		_expect_equal(watched.save_text(), alone.save_text(), "%s: he lives the same with the shadow on" % variant)
		_expect(shadow.asked > 0 and shadow.choices.size() <= shadow.KEPT, "%s: each choice is noted" % variant)
		_expect(shadow.choices.all(func(choice): return choice.has_all(["decision", "regime", "live", "shadow"])), "with both answers")


func _a_step_to_food(pack: Dictionary) -> void:
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "hungry"))
	if rig == null:
		return
	_look(rig)
	var offers: Array = rig.source.generate()
	var before: Array = offers.map(func(offer): return [offer.stable_key(), offer.rung, offer.reasons.map(func(reason): return reason.to_dictionary())])
	var planned := _planned(rig, offers)
	_expect_equal(offers.map(func(offer): return [offer.stable_key(), offer.rung, offer.reasons.map(func(reason): return reason.to_dictionary())]), before, "what he is offered is not touched")
	_expect_equal(planned.size(), offers.size(), "every offer stays")
	var shake = _act(planned, &"shake", "palm_1")
	_expect(shake != null and _reason(shake, Rules.Term.BODILY_NEED, &"planner") != null, "he shakes the palm for food")
	if shake != null and _reason(shake, Rules.Term.BODILY_NEED, &"planner") != null:
		_expect_equal(_reason(shake, Rules.Term.BODILY_NEED, &"planner").detail.acts, ["shake", "strike", "eat"], "and knows what comes after")
	for index in range(offers.size()):
		_expect_equal(planned[index].steps, offers[index].steps, "the steps stay")
		_expect_equal(_others(planned[index]), _others(offers[index]), "%s keeps its other reasons" % offers[index].stable_key())


func _a_blow_answers_a_thing(pack: Dictionary) -> void:
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "hurt"))
	if rig == null:
		return
	_look(rig)
	var offers: Array = rig.source.generate()
	var planned := _planned(rig, offers)
	for act in [&"strike", &"slam", &"kick"]:
		var blow = _act(planned, act, "coconut_1")
		_expect(blow != null and _reason(blow, Rules.Term.EMOTION, &"planner") != null, "%s answers his anger" % act)
		_expect(blow == null or blow.rung == Rules.Rung.ROUTINE, "%s takes no reach" % act)
	_expect(_reason(_act(offers, &"strike", "coconut_1"), Rules.Term.EMOTION) == null, "the live blow does not")
	_expect(_reason(_act(planned, &"kick", "coconut_1"), Rules.Term.EMOTION, &"emotion") == null, "one anger counts once")
	_expect(_reason(_act(planned, &"shake", "palm_1"), Rules.Term.EMOTION) == null, "another thing is not blamed")
	var content = rig.content
	_expect(not content.get_action_definition_by_name(&"strike").responses.has(&"confront"), "the live answers are as before")
	# The same wrong done by an animal.
	var gull: Dictionary = pack.duplicate(true)
	gull.scenario.placements.append({"id": "gull_1", "type": "gull", "place": "grove", "point": [-6, 9]})
	gull.scenario.emotions = [{"emotion": "anger", "appraisal": "felt", "intensity": 0.6, "fade_seconds": 90, "about": "gull_1"}]
	rig = _rig_from(gull)
	if rig == null:
		return
	_look(rig)
	for offer in _planned(rig, rig.source.generate()):
		if offer.intention_id.value in [&"strike", &"slam"]:
			_expect(_reason(offer, Rules.Term.EMOTION, &"planner") == null, "%s never answers an animal" % offer.stable_key())


func _what_is_new_pulls_less() -> void:
	_expect_equal(Rules.novelty_left(0.45, 0.0), 1.0, "at ease all of it is left")
	_expect(is_equal_approx(Rules.novelty_left(0.8, 0.0), 1.0 - Rules.NOVELTY_PRESS), "an urgent need leaves least")
	_expect(is_equal_approx(Rules.novelty_left(1.0, 1.0), 1.0 - Rules.NOVELTY_PRESS), "and never less than that")
	_expect(Rules.novelty_left(0.5, 0.6) < Rules.novelty_left(0.6, 0.0), "the stronger of need and emotion decides")


## No belief about strike: the sign alone.
func _he_supposes_what_a_shut_fruit_hides(pack: Dictionary) -> void:
	var untold: Dictionary = pack.duplicate(true)
	untold.scenario.knowledge = untold.scenario.knowledge.filter(func(known): return not known.has("gives"))
	untold = ScenarioLayoutLoader.varied(untold, "coconut_down")
	untold.scenario.needs["hunger"] = 0.7
	var rig = _rig_from(untold)
	if rig == null:
		return
	_look(rig)
	var before: Array = rig.owners.experience.hunches().map(func(line): return [line.action, line.effect])
	var offers: Array = rig.source.generate()
	var planned := _planned(rig, offers)
	_expect(_reason(_act(offers, &"strike", "coconut_1"), Rules.Term.BODILY_NEED) == null, "the live game is as before")
	var blow = _reason(_act(planned, &"strike", "coconut_1"), Rules.Term.BODILY_NEED, &"planner")
	_expect(blow != null and blow.detail.acts == ["strike", "eat"], "hungry, he would try to open it")
	_expect(_reason(_act(planned, &"tap", "coconut_1"), Rules.Term.BODILY_NEED) == null, "tapping opens nothing")
	_expect(_reason(_act(planned, &"strike", "stone_1"), Rules.Term.BODILY_NEED) == null, "a stone hides no food")
	_expect_equal(rig.owners.experience.hunches().map(func(line): return [line.action, line.effect]), before, "supposing teaches nothing")
	var mind = ActExpectations.new(rig.owners.experience, rig.content)
	var kinds := {&"target": &"green_coconut", &"tool": &"round_stone"}
	var first: float = mind.expect(&"strike", &"given:edible", kinds).chance
	rig.owners.experience.teach(&"strike", kinds, ["act"], {})
	_expect_equal(first, ActExpectations.SUPPOSED, "what he supposes before any try")
	_expect(mind.expect(&"strike", &"given:edible", kinds).chance < first, "a try in vain counts against it")
	# At ease no need asks, so nothing of it is left.
	untold.scenario.needs["hunger"] = 0.3
	rig = _rig_from(untold)
	_look(rig)
	_expect(_reason(_act(_planned(rig, rig.source.generate()), &"strike", "coconut_1"), Rules.Term.BODILY_NEED) == null, "at ease he has no such reason")


func _words_are_wasted_on_a_thing(pack: Dictionary) -> void:
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "hurt"))
	if rig == null:
		return
	_look(rig)
	var offers: Array = rig.source.generate()
	var planned := _planned(rig, offers)
	var shout = _reason(_act(planned, &"shout_at", "coconut_1"), Rules.Term.EMOTION, &"planner")
	var blow = _reason(_act(planned, &"strike", "coconut_1"), Rules.Term.EMOTION, &"planner")
	_expect(shout != null and blow != null and is_equal_approx(shout.value, 0.5 * blow.value), "a blow answers it, words half as well")
	var was = _reason(_act(offers, &"shout_at", "coconut_1"), Rules.Term.CURIOSITY)
	var now = _reason(_act(planned, &"shout_at", "coconut_1"), Rules.Term.CURIOSITY)
	_expect(was != null and now != null and now.value < was.value, "angry, what is new pulls less")


func _planned(rig, offers: Array) -> Array:
	return PlannedOffers.of(offers, rig.owners.experience, rig.owners.drives, rig.owners.emotions, rig.content, rig.source.surroundings().merged(rig.project_source.wanted()))


func _others(offer) -> Array:
	return offer.reasons.filter(func(reason): return not reason.term in [Rules.Term.BODILY_NEED, Rules.Term.EMOTION, Rules.Term.CURIOSITY, Rules.Term.BOREDOM_RELIEF]).map(func(reason): return reason.to_dictionary())


func _act(offers: Array, act: StringName, target: String):
	for offer in offers:
		if offer.intention_id.value == act and offer.bindings.has(&"target") and String(offer.bindings.get_subject(&"target").id.value) == target:
			return offer
	return null


func _reason(offer, term: int, source: StringName = &""):
	if offer == null:
		return null
	for reason in offer.reasons:
		if reason.term == term and (source == &"" or reason.source == source):
			return reason
	return null
