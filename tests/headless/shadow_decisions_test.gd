extends "res://tests/headless/support/emotion_case.gd"

## The backward planner asked beside what he really decides: nothing he does changes,
## one act is worth what it is today, further acts come in, and a blow answers a wrong
## done by a thing, never by an animal.

const SCENE := "res://content/scenarios/coconut_scene.json"
const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_nothing_he_does_changes(pack)
	_a_step_to_food(pack)
	_a_blow_answers_a_thing(pack)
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


func _planned(rig, offers: Array) -> Array:
	return PlannedOffers.of(offers, rig.owners.experience, rig.owners.drives, rig.owners.emotions, rig.content, rig.source.surroundings())


func _others(offer) -> Array:
	return offer.reasons.filter(func(reason): return not reason.term in [Rules.Term.BODILY_NEED, Rules.Term.EMOTION]).map(func(reason): return reason.to_dictionary())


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
