extends "res://tests/headless/support/emotion_case.gd"

## What he expects of an act: who gives a condition, how likely, how sure, resting on
## what; and what an act requires, as conditions.

const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const OneStepConsequence = preload("res://src/domain/cognition/one_step_consequence.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

const HUNGER: StringName = &"relieved:hunger"
const EDIBLE: StringName = &"given:edible"
const COCONUT := {&"target": &"coconut"}


class Hands:
	extends RefCounted
	var held: Array = []

	func holds(subject, _relation: StringName) -> bool:
		return held.any(func(other): return other.equals(subject))


func _run() -> void:
	_only_what_he_believes_gives_it()
	_order_does_not_depend_on_learning_order()
	_expects_what_todays_sources_expect()
	_grows_sure_by_trying()
	_names_the_cue_it_rests_on()
	_asking_teaches_nothing()
	_requirements_are_conditions()
	_any_way_will_do()
	_completed = true


func _only_what_he_believes_gives_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	var ledger = ExperienceLedger.new()
	_expect_equal(ActExpectations.new(ledger, rig.content).acts_giving(HUNGER), [], "content says eating feeds; he does not know it")
	ledger.seed_hunch(&"eat", "feels:hunger", "act", 0.8, 0.3)
	ledger.seed_hunch(&"strike", "gives:edible", "act", 0.5, 0.0)
	ledger.seed_hunch(&"no_such_act", "gives:edible", "act", 0.5, 0.0)
	var mind = ActExpectations.new(ledger, rig.content)
	_expect_equal(mind.acts_giving(HUNGER), [&"eat"], "what he was told relieves hunger")
	_expect_equal(mind.acts_giving(EDIBLE), [&"strike"], "and what shows food; an act content lacks is none")
	for other in [&"confronted:coconut_1", &"relieved:", &"given:drinkable", &"hunger"]:
		_expect_equal(mind.acts_giving(other), [], "nothing for %s" % other)
	_expect_equal(mind.expect(&"strike", &"confronted:coconut_1").chance, 0.0, "nor a chance for what tries cannot tell")
	_expect_equal(mind.expect(&"strike", HUNGER).chance, 0.0, "a blow feeds nobody by itself")


func _order_does_not_depend_on_learning_order() -> void:
	var rig = _rig()
	if rig == null:
		return
	var acts := [&"tap", &"strike", &"kick", &"lick"]
	var forth = ExperienceLedger.new()
	var back = ExperienceLedger.new()
	for act in acts:
		forth.seed_hunch(act, "gives:edible", "act", 0.5, 0.0)
	acts.reverse()
	for act in acts:
		back.seed_hunch(act, "gives:edible", "act", 0.5, 0.0)
	var found: Array = ActExpectations.new(forth, rig.content).acts_giving(EDIBLE)
	_expect_equal(found, [&"kick", &"lick", &"strike", &"tap"], "every believed act, in content order")
	_expect_equal(ActExpectations.new(back, rig.content).acts_giving(EDIBLE), found, "whatever came first")


func _expects_what_todays_sources_expect() -> void:
	var rig = _rig()
	if rig == null:
		return
	var ledger = ExperienceLedger.new()
	ledger.seed_hunch(&"eat", "feels:hunger", "act", 0.6, 0.3)
	var cues := ["act", "target.fibrous_husk"]
	ledger.teach(&"eat", COCONUT, cues, {"relief": {&"hunger": 0.2}, "pressed": [&"hunger"]})
	ledger.teach(&"eat", COCONUT, cues, {"pressed": [&"hunger"]})
	var mind = ActExpectations.new(ledger, rig.content)
	var known = mind.expect(&"eat", HUNGER, COCONUT, cues)
	_expect(is_equal_approx(known.chance, ledger.chance(&"eat", COCONUT, "feels:hunger", cues)), "his tries and his hunch, weighed as today")
	var imagined = mind.expect(&"eat", HUNGER)
	_expect(is_equal_approx(imagined.chance, ledger.predict(&"eat", "feels:hunger", ["act"])), "of an imagined thing only the hunch speaks")
	# The worth of the one step further that today's source sees.
	var drives = DriveState.new({&"hunger": 0.6}, rig.content.need_set())
	ledger.seed_hunch(&"strike", "gives:edible", "act", 0.5, 0.0)
	var today: Array = OneStepConsequence.new(ledger, drives, rig.content).motives(&"strike", {}, ["act"], RoleBinding.new(), null)
	var share := Rules.deficit_share(drives.value(&"hunger"), imagined.size, drives.calm_below(&"hunger"))
	var worth := Rules.need_relief(drives.pressure(&"hunger"), share, imagined.chance)
	_expect(today.size() == 1 and absf(today[0].value - Rules.consequence_value(mind.expect(&"strike", EDIBLE).chance, worth)) < 1e-6,
			"the same worth as today's one step")


func _grows_sure_by_trying() -> void:
	var rig = _rig()
	if rig == null:
		return
	var ledger = ExperienceLedger.new()
	ledger.seed_hunch(&"strike", "gives:edible", "act", 0.5, 0.0)
	var mind = ActExpectations.new(ledger, rig.content)
	_expect_equal(mind.expect(&"strike", EDIBLE, COCONUT).firm, 0.0, "told, never tried: not sure at all")
	var before := 0.0
	for attempt in range(40):
		ledger.teach(&"strike", COCONUT, ["act"], {})
		var firm: float = mind.expect(&"strike", EDIBLE, COCONUT).firm
		_expect(firm > before and firm < 1.0, "each vain try settles it more (%d)" % attempt)
		before = firm
	_expect(mind.expect(&"strike", EDIBLE, COCONUT).chance < 0.05, "and it is a sure no")
	_expect_equal(mind.expect(&"strike", EDIBLE, {&"target": &"stone"}).firm, 0.0, "a new kind of thing opens the question again")
	_expect(mind.expect(&"strike", EDIBLE).firm > 0.9, "the act in general is settled")
	# Calm, a bite tests nothing about hunger.
	ledger.seed_hunch(&"eat", "feels:hunger", "act", 0.5, 0.3)
	ledger.teach(&"eat", COCONUT, ["act"], {})
	_expect_equal(mind.expect(&"eat", HUNGER, COCONUT).firm, 0.0, "what was no fair test settles nothing")


func _names_the_cue_it_rests_on() -> void:
	var rig = _rig()
	if rig == null:
		return
	var ledger = ExperienceLedger.new()
	ledger.seed_hunch(&"strike", "gives:edible", "act", 0.2, 0.0)
	ledger.seed_hunch(&"strike", "gives:edible", "target.b", 0.4, 0.0)
	ledger.seed_hunch(&"strike", "gives:edible", "target.a", 0.4, 0.0)
	ledger.seed_hunch(&"eat", "feels:hunger", "act", 0.5, 0.3)
	var mind = ActExpectations.new(ledger, rig.content)
	_expect_equal(mind.expect(&"strike", EDIBLE, {}, ["target.b", "act", "target.a"]).leading_cue, "target.a", "the strongest, ties by name")
	_expect_equal(mind.expect(&"strike", EDIBLE, {}, ["act", "target.b"]).leading_cue, "target.b", "only what is there speaks")
	_expect_equal(mind.expect(&"strike", EDIBLE).leading_cue, "act:strike", "else the act itself")
	_expect(mind.expect(&"strike", EDIBLE).leading_cue != mind.expect(&"eat", HUNGER).leading_cue, "two acts are two doubts")


func _asking_teaches_nothing() -> void:
	var rig = _rig()
	if rig == null:
		return
	var ledger = ExperienceLedger.new()
	ledger.seed_hunch(&"strike", "gives:edible", "act", 0.5, 0.0)
	ledger.teach(&"strike", COCONUT, ["act"], {"gives": [&"edible"]})
	var before := JSON.stringify(ledger.to_record())
	var mind = ActExpectations.new(ledger, rig.content)
	mind.acts_giving(EDIBLE).clear()
	mind.expect(&"strike", EDIBLE, COCONUT)
	_expect_equal(JSON.stringify(ledger.to_record()), before, "the ledger is as it was")
	_expect_equal(mind.acts_giving(EDIBLE), [&"strike"], "and the answer belongs to who asked")


func _requirements_are_conditions() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var hands = Hands.new()
	var mind = ActExpectations.new(ExperienceLedger.new(), rig.content)
	var evaluator = Evaluator.new(rig.believed(), hands, &"actor", rig.content.composition)
	var strike = rig.content.get_action_definition_by_name(&"strike")
	var stone = _ref(rig, "stone_1")
	var bindings = RoleBinding.new()
	var needed: Array = mind.requirements(strike, bindings, evaluator)
	_expect_equal(_conditions(needed), ["given:impact_surface", "given:receives_impact", "held_by:tool/actor"], "what a blow takes")
	_expect(needed.all(func(part): return part.truth != Evaluator.Truth.TRUE), "with nothing chosen none of it holds")
	bindings.bind(&"tool", stone)
	bindings.bind(&"target", _ref(rig, "coconut_1"))
	needed = mind.requirements(strike, bindings, evaluator)
	_expect_equal(_conditions(needed)[2], "held_by:%s/actor" % stone.sort_key(), "about the thing chosen")
	_expect_equal(needed.map(func(part): return part.truth), [Evaluator.Truth.TRUE, Evaluator.Truth.TRUE, Evaluator.Truth.FALSE], "the stone is still on the ground")
	hands.held.append(stone)
	_expect(mind.requirements(strike, bindings, evaluator).all(func(part): return part.truth == Evaluator.Truth.TRUE), "in his hand nothing is missing")
	# Eating asks for just what opening gives: the same words on both sides.
	var eat = rig.content.get_action_definition_by_name(&"eat")
	_expect_equal(_conditions(mind.requirements(eat, RoleBinding.new(), evaluator)), [String(EDIBLE)], "a meal needs food")
	_expect_equal(mind.acts_giving(EDIBLE), [], "what eating requires is not what anything gives")
	_expect_equal(mind.requirements(rig.content.get_action_definition_by_name(&"rest"), RoleBinding.new(), evaluator), [], "rest needs nothing")


func _any_way_will_do() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var evaluator = Evaluator.new(rig.believed(), Hands.new(), &"actor", rig.content.composition)
	var mind = ActExpectations.new(ExperienceLedger.new(), rig.content)
	var edible = RequirementPredicate.has_capability(&"target", DomainId.capability(&"edible"))
	var held = RequirementPredicate.held_if(&"target", DomainId.capability(&"graspable"), DomainId.relation_type(&"held_by"), &"actor")
	var knapped = RequirementPredicate.property_compare(&"target", DomainId.property(&"knapped"), RequirementPredicate.CompareOp.EQ, true)
	var small = RequirementPredicate.property_compare(&"target", DomainId.property(&"size"), RequirementPredicate.CompareOp.LT, 0.5)
	var able = RequirementPredicate.has_capability(&"actor", DomainId.capability(&"edible"))
	var act := {"requirements": RequirementPredicate.all_of([
		RequirementPredicate.any_of([edible, RequirementPredicate.all_of([held, knapped])]), small, RequirementPredicate.negate(edible), able])}
	var needed: Array = mind.requirements(act, RoleBinding.new(), evaluator)
	_expect_equal(needed.size(), 4, "each must hold")
	_expect_equal(needed[0].ways.map(_conditions), [["given:edible"], ["held_by:target/actor", "given:knapped"]], "one of two ways, the second of two parts")
	_expect_equal(_conditions(needed), ["", "", "", ""], "a measure, an absence and his own nature can be asked of no act")


func _conditions(needed: Array) -> Array:
	return needed.map(func(part): return String(part.condition))
