extends "res://tests/headless/support/emotion_case.gd"

## What the work under way asks for as motives, and how the planner works towards it:
## the part at hand as today, one still to be had by its own first act, hope for what he
## does not know, an end to what fails him, and a look into what may do.

const SCENE := "res://content/scenarios/coconut_scene.json"
const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const BackwardPlanner = preload("res://src/domain/cognition/backward_planner.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")

const SHAKEN := {&"target": &"frond_palm"}


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_the_pull_of_a_work_left_alone()
	_the_open_slot_is_what_he_wants(pack)
	_a_part_at_hand_is_worth_the_roof(pack)
	_a_part_to_be_had_offers_its_first_act(pack)
	_three_vain_tries_and_no_other_way(pack)
	_a_part_that_never_stays(pack)
	_no_way_known(pack)
	_completed = true


func _the_pull_of_a_work_left_alone() -> void:
	for known in [[0.0, 1.0], [300.0, 1.0], [630.0, 1.125], [960.0, 1.25], [1600.0, 1.25], [1760.0, 0.625], [1920.0, 0.0], [99999.0, 0.0]]:
		_expect(is_equal_approx(Rules.goal_pull(known[0]), known[1]), "after %d s: %f" % [known[0], Rules.goal_pull(known[0])])
	_expect(is_equal_approx(Rules.goal_pressure(0.8, 0.5, 0.2, 0.0), Rules.goal_value(0.8, 0.5, 0.2)), "at first as today")
	_expect_equal(Rules.goal_pressure(1.0, 1.0, 1.0, 1920.0), 0.0, "nothing of it is left")
	_expect_equal(Rules.goal_pressure(1.0, 1.0, 1.0, 1000.0, 1.0), Rules.TERM_MAX[Rules.Term.GOAL], "never more than a goal may be worth")


func _the_open_slot_is_what_he_wants(pack: Dictionary) -> void:
	var rig = _scene(pack, "hungry")
	if rig == null:
		return
	var wanted: Dictionary = rig.project_source.wanted()
	_expect_equal(wanted.goals.map(func(motive): return String(motive.condition)), ["filled:%s/shelter_roof" % _work(rig).id.value], "the roof, and not yet the tie")
	var roof = wanted.goals[0]
	_expect_equal([roof.source, roof.insistence], [Motive.GOAL, 0.5], "a goal, with hope")
	_expect(is_equal_approx(roof.pressure, Rules.goal_value(1.0, 0.0, rig.owners.drives.pressure(&"comfort"))), "as hard as today: %f" % roof.pressure)
	_work(rig).lifecycle = ProjectInstance.Lifecycle.PAUSED
	_expect_equal(rig.project_source.wanted().goals, [], "a shelved work wants nothing")


func _a_part_at_hand_is_worth_the_roof(pack: Dictionary) -> void:
	var rig = _scene(pack, "hungry")
	if rig == null:
		return
	var offers: Array = rig.project_source.generate()
	var planned := _planned(rig, offers)
	var compared := 0
	var roof = rig.project_source.wanted().goals[0]
	for index in range(offers.size()):
		var now = _goal(planned[index])
		if now == null:
			continue
		compared += 1
		_expect(now.source == &"planner" and now.value <= roof.pressure and (now.detail.acts.size() > 1 or is_equal_approx(now.value, roof.pressure * now.detail.chance)), "%s: %f of %f" % [offers[index].stable_key(), now.value, roof.pressure])
		_expect_equal(planned[index].reasons.filter(func(reason): return reason.term == Rules.Term.GOAL).size(), 1, "one goal counts once")
	_expect(compared >= 1, "the frond is offered")
	# What is shelved keeps today's reason, at its share.
	_work(rig).lifecycle = ProjectInstance.Lifecycle.PAUSED
	offers = rig.project_source.generate()
	planned = _planned(rig, offers)
	for index in range(offers.size()):
		_expect(_goal(offers[index]) == null or _goal(planned[index]).source == &"project", "a shelved one is left as it is")


func _a_part_to_be_had_offers_its_first_act(pack: Dictionary) -> void:
	var rig = _scene(pack, "roof_hangs")
	if rig == null:
		return
	var offers: Array = rig.source.generate()
	_expect(_goal(_shake(offers)) == null, "today the palm has nothing to do with the hut")
	var reason = _goal(_shake(_planned(rig, offers)))
	_expect(reason != null, "he shakes the palm for the roof")
	if reason != null:
		_expect_equal(reason.detail.acts, ["shake", "lay_over"], "and knows what comes after")
		var wanted = rig.project_source.wanted().goals[0]
		_expect(reason.value > 0.5 * wanted.pressure and reason.value <= wanted.pressure, "worth the roof by its chance: %f" % reason.value)


func _three_vain_tries_and_no_other_way(pack: Dictionary) -> void:
	var rig = _scene(pack, "roof_hangs")
	if rig == null:
		return
	var before := INF
	for tried in range(3):
		var reason = _goal(_shake(_planned(rig, rig.source.generate())))
		_expect(reason != null and reason.value < before, "after %d he still tries, for less" % tried)
		before = 0.0 if reason == null else reason.value
		rig.owners.experience.teach(&"shake", SHAKEN, ["act"], {})
	_expect(_goal(_shake(_planned(rig, rig.source.generate()))) == null, "the third time was the last")
	var planner = _planner(rig)
	planner.plan(rig.project_source.wanted().goals, rig.source.generate())
	_expect_equal(planner.blocked, [rig.project_source.wanted().goals[0].condition], "the roof is blocked")
	# Another act he comes to believe in opens it again.
	rig.owners.experience.seed_hunch(&"kick", "gives:what_hangs", "act", 0.6, 0.0)
	planner = _planner(rig)
	planner.plan(rig.project_source.wanted().goals, rig.source.generate())
	_expect_equal(planner.blocked, [], "a new way opens it")


func _a_part_that_never_stays(pack: Dictionary) -> void:
	var rig = _scene(pack, "hungry")
	if rig == null:
		return
	var kinds := {&"component": &"palm_frond", &"target": &"shelter_site"}
	var offers: Array = rig.project_source.generate()
	for tried in range(3):
		_expect(_planned(rig, offers).any(func(offer): return _goal(offer) != null), "after %d failures he tries again" % tried)
		rig.owners.experience.record(&"lay_over", kinds, &"did_not_stay")
	_expect(not _planned(rig, offers).any(func(offer): return _goal(offer) != null), "then he leaves it")
	rig.owners.experience.record(&"lay_over", kinds, &"part_set")
	_expect(_planned(rig, offers).any(func(offer): return _goal(offer) != null), "what stayed once may stay again")


## Nothing he knows gives what he lacks: he looks into what hints at it, and into what is
## like the things he knows to have it.
func _no_way_known(pack: Dictionary) -> void:
	var puzzled: Dictionary = pack.duplicate(true)
	puzzled.scenario.knowledge = puzzled.scenario.knowledge.filter(func(known): return not known.has("brings_down"))
	var rig = _rig_from(puzzled)
	if rig == null:
		return
	_look(rig)
	var acts := ActExpectations.new(rig.owners.experience, rig.content)
	_expect_equal(acts.firmness(&"slam", {&"target": &"green_coconut"}, &"given:edible"), 0.0, "nothing settled before a try")
	var hopes: Array = []
	for tried in range(2):
		var planner = _planner(rig)
		# A shut fruit hints at drink, asked here as a part.
		var goal := Motive.new(&"given:drinkable", 0.5, 4, Motive.GOAL, 0.5)
		var offers: Array = rig.source.generate().filter(func(offer): return offer.intention_id.value == &"look_closer" and offer.bindings.get_subject(&"target").id.value == &"stone_1")
		_expect_equal(planner.plan([goal], offers), [], "a stone does not look like it")
		offers = _pretend(rig, &"look_closer")
		var found: Array = planner.plan([goal], offers)
		_expect_equal(found.size(), 1, "a shut fruit does")
		hopes.append(0.0 if found.is_empty() else found[0].reasons[0].value)
		_expect_equal(planner.plan([Motive.new(&"given:drinkable", 0.5, 4, Motive.NEED)], offers), [], "only for a goal")
		rig.owners.experience.teach(&"look_closer", {&"target": &"green_coconut"}, ["act"], {})
	_expect(is_equal_approx(hopes[0], 0.3) and hopes[1] < hopes[0] and hopes[1] > 0.0, "the second tempts less: %s" % [hopes])


	# For the work itself: a vine is much like the frond he cannot get at.
	puzzled = ScenarioLayoutLoader.varied(puzzled, "roof_hangs")
	puzzled.scenario.placements.append({"id": "vine_1", "type": "fiber_vine", "place": "grove", "point": [-2, 9]})
	rig = _rig_from(puzzled)
	if rig == null:
		return
	_look(rig)
	var looked: Array = _planned(rig, rig.source.generate()).filter(func(offer): return _goal(offer) != null)
	_expect(not looked.is_empty(), "he looks into the vine for his roof")
	for offer in looked:
		_expect_equal(offer.bindings.get_subject(&"target").id.value, &"vine_1", "and into nothing else")
		_expect_equal(_goal(offer).detail.acts.back(), "lay_over", "with the roof in mind")


## The act on the fruit that hangs there, as if he could reach it.
func _pretend(rig, act: StringName) -> Array:
	for offer in rig.source.generate():
		if offer.intention_id.value == act:
			offer.bindings.bind(&"target", rig.composition.source.surroundings().hung[0][0])
			return [offer]
	return []


func _scene(pack: Dictionary, variant: String):
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, variant))
	if rig != null:
		_look(rig)
	return rig


func _work(rig):
	return rig.owners.projects.instances()[0]


func _view(rig) -> Dictionary:
	return rig.source.surroundings().merged(rig.project_source.wanted())


func _planner(rig):
	return BackwardPlanner.new(ActExpectations.new(rig.owners.experience, rig.content), rig.content, rig.owners.drives, _view(rig))


func _planned(rig, offers: Array) -> Array:
	return PlannedOffers.of(offers, rig.owners.experience, rig.owners.drives, rig.owners.emotions, rig.content, _view(rig))


func _shake(offers: Array):
	for offer in offers:
		if offer.intention_id.value == &"shake" and offer.bindings.get_subject(&"target").id.value == &"palm_2":
			return offer
	return null


func _goal(offer):
	if offer == null:
		return null
	for reason in offer.reasons:
		if reason.term == Rules.Term.GOAL:
			return reason
	return null
