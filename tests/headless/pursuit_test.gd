extends "res://tests/headless/support/emotion_case.gd"

## What he is after holds the acts of one plan together: it pulls on all that serves it,
## ends for a reason, and what it interrupted waits with its clock stopped. While his body
## urges him, work and what is new count only on what relieves it.

const SCENE := "res://content/scenarios/coconut_scene.json"
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const Pursuit = preload("res://src/domain/cognition/pursuit.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")

const FOOD := &"relieved:hunger"
const ROOF := &"filled:hut~1/roof"
const ANGER := &"confronted:crab"


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_what_an_act_is_for()
	_the_stronger_pull_counts()
	_one_waits_with_its_clock_stopped()
	_it_ends_for_a_reason()
	_two_failures_are_enough()
	_an_urgent_body(pack)
	_he_lives_with_it(pack)
	_completed = true


func _what_an_act_is_for() -> void:
	var novelty = WorthReason.new(Rules.Term.BOREDOM_RELIEF, 0.3, &"novelty", &"stimulation")
	var served := Pursuit.served_by(_offer("shake", [novelty, _wants(FOOD, 0.1, 0.5)]), &"")
	_expect_equal([served.condition, served.source, served.act, served.sought], [FOOD, Motive.NEED, &"shake", ["feels:hunger", "gives:what_hangs"]], "a step of a plan is for its end")
	_expect_equal(Pursuit.served_by(_offer("look", [novelty, _wants(FOOD, 0.01, 0.05)]), &""), {}, "a faint hope is not")
	_expect_equal(Pursuit.served_by(_offer("look", [_wants(FOOD, 0.01, 0.05)]), &"").get("condition"), FOOD, "unless it is all there is")
	_expect_equal(Pursuit.served_by(_offer("look", [novelty]), &""), {}, "nor what is only new")
	var both = _offer("strike", [_wants(ANGER, 0.5, 1.0), _wants(FOOD, 0.1, 0.5)])
	_expect_equal(Pursuit.served_by(both, &"").condition, ANGER, "the stronger")
	_expect_equal(Pursuit.served_by(both, FOOD).condition, FOOD, "but what he is after goes on")
	var search = _offer("search", [WorthReason.new(Rules.Term.BODILY_NEED, 0.2, &"search", &"hunger")])
	_expect_equal(Pursuit.served_by(search, &"").condition, FOOD, "a need is a need, whoever names it")


func _the_stronger_pull_counts() -> void:
	var near = _offer("eat", [_wants(FOOD, 0.1, 0.5)])
	var other = _offer("sing", [WorthReason.new(Rules.Term.LIKING, 0.2, &"fond")])
	for case in [[0.05, 0.15], [0.3, 0.3]]:
		var thread = _offer("eat", [WorthReason.new(Rules.Term.THREAD, case[0], &"line_of_thought", &"same_kind")])
		var found: Array = Pursuit.offers([near, other], [thread], FOOD)
		_expect_equal(found.map(func(offer): return [offer.intention_id.value, offer.reasons[0].value]), [[&"eat", case[1]]], "one of the two")
		_expect_equal(Pursuit.offers([near, other], [thread], &""), [thread], "nothing is added when he is after nothing")
	_expect_equal(Pursuit.offers([near, other], [], ROOF), [], "nor to what does not serve it")


func _one_waits_with_its_clock_stopped() -> void:
	var store = CurrentIntentionStore.new()
	store.pursue(_served(ROOF, Motive.GOAL))
	store.advance_pursuit(90.0)
	store.pursue(_served(FOOD))
	store.advance_pursuit(100.0)
	_expect_equal(store.pursuit().returns_to, {"condition": ROOF, "source": Motive.GOAL, "left": 210.0}, "the hut waits")
	_expect_equal(Pursuit.pulling(store.pursuit(), {FOOD: true, ROOF: true}), FOOD, "one pulls at a time")
	_expect_equal(Pursuit.pulling(store.pursuit(), {ROOF: true}), ROOF, "fed, the hut does")
	store.pursue({})
	_expect_equal([store.pursuit().condition, store.pursuit().act], [FOOD, &""], "something else in between ends nothing")
	store.pursue(_served(FOOD))
	_expect_equal(store.pursuit().age, 100.0, "nor does going on with it start it anew")
	store.review_pursuit({ROOF: true})
	_expect_equal([store.pursuit().condition, store.pursuit().left(), store.pursuit().returns_to], [ROOF, 210.0, null], "fed, he is back at the hut")
	store.pursue(_served(FOOD))
	store.pursue(_served(ANGER, Motive.EMOTION))
	_expect_equal(store.pursuit().returns_to.condition, FOOD, "a third takes the place, it is no stack")
	store.pursue(_served(FOOD))
	_expect_equal([store.pursuit().condition, store.pursuit().returns_to.condition], [FOOD, ANGER], "back by choice")
	store.review_pursuit({FOOD: true})
	_expect_equal(store.pursuit().returns_to, null, "what is over does not wait")


func _it_ends_for_a_reason() -> void:
	var store = CurrentIntentionStore.new()
	store.pursue(_served(FOOD))
	store.review_pursuit({})
	_expect_equal([store.pursuit(), store.take_let_go()], [null, false], "reached: nothing to show")
	for busy in [true, false]:
		store.pursue(_served(FOOD))
		if not busy:
			store.pursue({})
		store.advance_pursuit(299.0)
		_expect(store.pursuit() != null, "not yet")
		store.advance_pursuit(1.0)
		_expect_equal([store.pursuit(), store.take_let_go(), store.take_let_go()], [null, not busy, false], "after 300 s, and it shows once when he had left it")


func _two_failures_are_enough() -> void:
	var store = CurrentIntentionStore.new()
	store.pursue(_served(FOOD, Motive.NEED, &"strike", ["gives:edible", "feels:hunger"]))
	var nothing: Array = [{"effect": "gives:edible", "occurred": false}, {"effect": "hurts", "occurred": true}]
	_expect(store.pursuit().in_vain(&"strike", nothing), "a blow for nothing")
	_expect(not store.pursuit().in_vain(&"pick_up", nothing), "fetching the stone is no try")
	_expect(not store.pursuit().in_vain(&"strike", [{"effect": "gives:edible", "occurred": true}]), "it gave way")
	store.pursuit_failed()
	_expect_equal([store.pursuit().failures, store.take_let_go()], [1, false], "once is not enough")
	store.pursuit_failed()
	_expect_equal([store.pursuit(), store.take_let_go()], [null, true], "twice is, and it shows")
	store.pursue(_served(ROOF, Motive.GOAL))
	_expect(not store.pursuit().in_vain(&"act", nothing), "where he expected nothing to show, nothing failed")


func _an_urgent_body(pack: Dictionary) -> void:
	for hunger in [0.79, 0.80]:
		var rig = _scene(ScenarioLayoutLoader.varied(pack, "roof_hangs"), {"hunger": hunger})
		if rig == null:
			return
		var offers := _planned(rig)
		var idle: Array = offers.filter(func(offer): return not _has(offer, Rules.Term.BODILY_NEED) and (_has(offer, Rules.Term.GOAL) or _has(offer, Rules.Term.CURIOSITY)))
		_expect_equal(idle.is_empty(), hunger == 0.80, "at %s work and curiosity that feed nobody" % hunger)
		_expect(offers.any(func(offer): return _has(offer, Rules.Term.BODILY_NEED)), "what feeds him stays")
	# The hut answers his comfort: a step towards it counts while it may stand in time and
	# nothing else eases him.
	var rig = _scene(ScenarioLayoutLoader.varied(pack, "roof_hangs"), {"comfort": 0.85, "hunger": 0.1, "thirst": 0.1, "energy": 0.1})
	if rig == null:
		return
	var view: Dictionary = rig.source.surroundings().merged(rig.project_source.wanted())
	_expect_equal([view.answers, view.slots_left], [&"comfort", 2], "what the hut is for, and what it lacks")
	var built := func(seconds: float, eased: bool) -> bool:
		view.seconds = func(_offer, _further): return seconds
		var offers: Array = rig.source.generate()
		if eased:
			offers.append(_offer("rest", [WorthReason.new(Rules.Term.BODILY_NEED, 0.1, &"cover", &"comfort")]))
		return PlannedOffers.of(offers, rig.owners.experience, rig.owners.drives, rig.owners.emotions, rig.content, view).any(func(offer): return _has(offer, Rules.Term.GOAL))
	_expect_equal([built.call(60.0, false), built.call(61.0, false), built.call(60.0, true)], [true, false, false], "in time, too late, and with something easier")


func _he_lives_with_it(pack: Dictionary) -> void:
	var saw := {}
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "hungry"), 1)
	if rig == null:
		return
	rig.composition.decide_in_shadow().leads = true
	rig.composition.show_needs()
	rig.composition.hold_pursuit()
	for index in range(340):
		rig.step()
		var held = rig.owners.current_intention.pursuit()
		if held != null:
			saw[held.source] = true
			_expect(held.left() > 0.0 and held.failures < Pursuit.MAX_FAILURES, "never past its end")
	_expect(saw.has(Motive.NEED) and saw.has(Motive.GOAL), "he pursues food and the hut: %s" % [saw])
	rig = _rig_from(pack)
	if rig == null:
		return
	rig.composition.decide_in_shadow()
	rig.composition.hold_pursuit()
	for index in range(100):
		rig.step()
	_expect_equal(rig.owners.current_intention.pursuit(), null, "today's choices pursue nothing")


func _scene(pack: Dictionary, drives: Dictionary):
	var rig = _rig_from(pack, 5, {})
	if rig != null:
		_look(rig)
		for need_id in drives:
			rig.owners.drives.set_value(StringName(need_id), drives[need_id])
	return rig


func _planned(rig) -> Array:
	var offers: Array = rig.source.generate() + rig.project_source.generate()
	return PlannedOffers.of(offers, rig.owners.experience, rig.owners.drives, rig.owners.emotions, rig.content,
			rig.source.surroundings().merged(rig.project_source.wanted()))


func _has(offer, term: int) -> bool:
	return offer.reasons.any(func(reason): return reason.term == term and reason.value > 0.0)


func _wants(condition: StringName, value: float, chance: float):
	var term: int = {FOOD: Rules.Term.BODILY_NEED, ROOF: Rules.Term.GOAL, ANGER: Rules.Term.EMOTION}[condition]
	return WorthReason.new(term, value, &"planner", StringName(String(condition).get_slice(":", 1)),
			{"chance": chance, "share": 1.0, "trust": 1.0, "through": [String(condition), "given:what_hangs/fruit"]}, condition)


func _served(condition: StringName, source: StringName = Motive.NEED, act: StringName = &"act", sought: Array = []) -> Dictionary:
	return {"condition": condition, "source": source, "act": act, "sought": sought}


func _offer(act: String, reasons: Array):
	return WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, StringName(act)), RoleBinding.new(), Rules.Rung.ROUTINE, reasons)
