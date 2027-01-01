extends "res://tests/headless/support/emotion_case.gd"

## Working backwards from what he wants: the table of the specification, one act as
## today, one doubt once, hope for a goal, no circles, and bounds on the work.

const BackwardPlanner = preload("res://src/domain/cognition/backward_planner.gd")
const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

const WANTED: StringName = &"given:wanted"
const RAFT := 0.55


## What he expects, set by hand: act -> {gives, needs, chance, firm, cue}.
class Mind:
	extends RefCounted
	var acts: Dictionary

	func _init(p_acts: Dictionary) -> void:
		acts = p_acts

	func acts_giving(condition: StringName) -> Array:
		return acts.keys().filter(func(act): return acts[act].gives.has(condition))

	func expect(act: StringName, condition: StringName, _kinds := {}, _cues := []):
		var result := ActExpectations.Expectation.new()
		if acts[act].gives.has(condition):
			result.chance = acts[act].chance
			result.firm = acts[act].get("firm", 1.0)
		result.leading_cue = acts[act].get("cue", "act:%s" % act)
		return result

	func requirements(action, _bindings, _evaluator) -> Array:
		return acts[action.id.value].get("needs", []).map(func(condition):
			var result := ActExpectations.Requirement.new()
			result.role = &"target"
			result.condition = condition
			return result)


class Act:
	extends RefCounted
	var id
	var roles: Array = [&"actor", &"target"]
	var daylight := {}


class Acts:
	extends RefCounted

	func get_action_definition_by_name(act: StringName):
		var result := Act.new()
		result.id = DomainId.action(act)
		return result


func _run() -> void:
	_the_table_of_the_specification()
	_hope_moves_no_sure_zero()
	_one_doubt_counts_once()
	_every_missing_part_offers_its_act()
	_no_circles_and_four_acts()
	_bounded_work()
	_keeps_the_act_as_offered()
	_one_act_is_worth_what_it_is_today()
	_shakes_strikes_and_eats()
	_a_missing_tool_is_made_first()
	_completed = true


## {act: worth} of what he could begin now.
func _worths(acts: Dictionary, starts: Array, insistence := 0.0, motives: Array = []) -> Dictionary:
	var planner = BackwardPlanner.new(Mind.new(acts), Acts.new(), null, {})
	if motives.is_empty():
		motives = [Motive.new(WANTED, RAFT, 4, Motive.GOAL, insistence)]
	var result := {}
	for candidate in planner.plan(motives, starts.map(func(act): return _start(act))):
		result[candidate.intention_id.value] = candidate.reasons[0].value
	_expect(planner.counts.opened <= BackwardPlanner.MAX_CONDITIONS and planner.counts.looked_up <= BackwardPlanner.MAX_LOOKUPS, "within bounds")
	return result


func _start(act: StringName, rung: int = Rules.Rung.NEW):
	return WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, act), RoleBinding.new(), rung)


func _chain(chances: Array, firm: float) -> Dictionary:
	var acts := {}
	for index in range(chances.size()):
		var last: bool = index == chances.size() - 1
		acts[StringName("act_%d" % index)] = {
			"gives": [WANTED if last else StringName("given:part_%d" % index)], "chance": chances[index],
			"firm": firm, "needs": [] if index == 0 else [StringName("given:part_%d" % (index - 1))],
		}
	return acts


func _the_table_of_the_specification() -> void:
	var rows := [
		[[1.0], [0.55, 0.55, 0.55, 0.55]],
		[[0.6, 1.0], [0.30, 0.40, 0.35, 0.30]],
		[[0.8, 0.6, 1.0], [0.21, 0.32, 0.27, 0.21]],
		[[0.5, 0.8, 0.6, 1.0], [0.10, 0.22, 0.15, 0.10]],
	]
	var columns := [[0.0, 0.0], [0.5, 0.0], [0.5, 0.5], [0.5, 1.0]]
	for row in rows:
		for index in range(columns.size()):
			var worth: float = _worths(_chain(row[0], columns[index][1]), [&"act_0"], columns[index][0]).get(&"act_0", 0.0)
			_expect(absf(worth - row[1][index]) <= 0.0051, "chances %s, column %d: %f for %f" % [row[0], index, worth, row[1][index]])


func _hope_moves_no_sure_zero() -> void:
	_expect_equal(_worths(_chain([0.0], 1.0), [&"act_0"], 0.5), {}, "he knows it never works")
	_expect_equal(_worths(_chain([0.0], 0.0), [&"act_0"]), {}, "without a goal he hopes for nothing")
	_expect(_worths(_chain([0.0], 0.0), [&"act_0"], 0.5).get(&"act_0", 0.0) > 0.0, "for a goal he may still hope")


func _one_doubt_counts_once() -> void:
	var acts := _chain([0.5, 0.6], 1.0)
	_expect(is_equal_approx(_worths(acts, [&"act_0"])[&"act_0"], RAFT * 0.9 * 0.3), "two doubts multiply")
	for act in acts:
		acts[act]["cue"] = "target.hollow"
	_expect(is_equal_approx(_worths(acts, [&"act_0"])[&"act_0"], RAFT * 0.9 * 0.5), "one doubt is the lower chance")


func _every_missing_part_offers_its_act() -> void:
	var acts := {
		&"join": {"gives": [WANTED], "chance": 1.0, "needs": [&"given:head", &"given:handle"]},
		&"knap": {"gives": [&"given:head"], "chance": 0.5},
		&"grind": {"gives": [&"given:head"], "chance": 0.4},
		&"cut": {"gives": [&"given:handle"], "chance": 0.8},
	}
	var found := _worths(acts, [&"knap", &"grind", &"cut"])
	_expect_equal(found.size(), 3, "either part may come first, by any way")
	_expect(is_equal_approx(found[&"knap"], RAFT * 0.81 * 0.4) and is_equal_approx(found[&"cut"], found[&"knap"]), "the whole plan is what it is worth")
	_expect(is_equal_approx(found[&"grind"], RAFT * 0.81 * 0.32), "the worse way with its own chance")
	_expect_equal(_worths(acts, [&"knap"]), {}, "a part with no way to it makes the plan worth nothing")
	# One act that gives both is done once.
	acts[&"knap"].gives.append(&"given:handle")
	_expect(is_equal_approx(_worths(acts, [&"knap"])[&"knap"], RAFT * 0.9 * 0.5), "one act for both parts")


func _no_circles_and_four_acts() -> void:
	var circle := {
		&"fill": {"gives": [WANTED], "chance": 1.0, "needs": [&"given:full"]},
		&"pour": {"gives": [&"given:full"], "chance": 1.0, "needs": [WANTED, &"given:spout"]},
		&"carve": {"gives": [&"given:spout"], "chance": 1.0},
		&"find": {"gives": [WANTED], "chance": 1.0},
	}
	_expect_equal(_worths(circle, [&"carve", &"find"]).keys(), [&"find"], "nothing is a step towards itself")
	_expect_equal(_worths(_chain([1.0, 1.0, 1.0, 1.0, 1.0], 1.0), [&"act_0"]), {}, "five acts are too far off")
	_expect_equal(_worths(_chain([1.0, 1.0, 1.0, 1.0], 1.0), [&"act_0"]).size(), 1, "four are not")


func _bounded_work() -> void:
	var acts := {}
	for index in range(60):
		acts[StringName("far_%d" % index)] = {
			"gives": [WANTED], "chance": 1.0, "needs": [StringName("given:part_%d" % index)],
		}
	acts[&"near"] = {"gives": [&"given:nearby"], "chance": 1.0}
	var motives := [
		Motive.new(WANTED, 0.9, 4, Motive.GOAL), Motive.new(&"given:nearby", 0.2, 4, Motive.GOAL),
	]
	var planner = BackwardPlanner.new(Mind.new(acts), Acts.new(), null, {})
	var found: Array = planner.plan(motives, [_start(&"near")])
	_expect_equal(planner.counts.opened, BackwardPlanner.MAX_CONDITIONS, "no more is opened")
	_expect_equal(planner.counts.dropped, 62 - BackwardPlanner.MAX_CONDITIONS, "and what is left out is counted")
	_expect_equal(found.size(), 1, "the nearest is opened first, for every motive")


func _keeps_the_act_as_offered() -> void:
	var start = _start(&"act_0", Rules.Rung.WHIM)
	start.steps = [ActivityStep.move(&"target")]
	var planner = BackwardPlanner.new(Mind.new(_chain([1.0, 1.0], 1.0)), Acts.new(), null, {})
	var motive := Motive.new(WANTED, 0.5, 4, Motive.GOAL)
	var found = planner.plan([motive], [start])[0]
	_expect_equal(found.rung, Rules.Rung.WHIM, "a goal makes no strange act familiar")
	_expect_equal(found.steps, start.steps, "with its fetches")
	_expect_equal(found.stable_key(), start.stable_key(), "the same act")
	_expect_equal([found.reasons[0].condition, found.reasons[0].term, found.reasons[0].band], [WANTED, Rules.Term.GOAL, 4], "for what he wants")
	_expect_equal(start.reasons, [], "the offer itself is left alone")


func _planned(rig, starts: Array):
	var planner = BackwardPlanner.new(ActExpectations.new(rig.owners.experience, rig.content), rig.content, rig.owners.drives, rig.source.surroundings())
	return planner.plan(MotiveProjection.of_needs(rig.owners.drives, rig.content.need_set()), starts)


func _words(rig, starts: Array) -> Dictionary:
	var result := {}
	for candidate in _planned(rig, starts):
		for reason in candidate.reasons:
			result["%s %s" % [candidate.stable_key(), reason.key]] = reason
	return result


## Every direct relief today's source sees, over several needs and histories.
func _one_act_is_worth_what_it_is_today() -> void:
	var compared := 0
	for hunger in [0.5, 0.75, 0.95]:
		for tried in [0, 1, 4]:
			var rig = _rig(5, {&"hunger": hunger, &"thirst": 1.2 - hunger, &"energy": 0.6})
			if rig == null:
				return
			_look(rig)
			for attempt in range(tried):
				rig.owners.experience.teach(&"eat", {&"target": &"berry_bush"}, ["act"],
						{"relief": {&"hunger": 0.2}, "pressed": [&"hunger"]} if attempt % 2 == 0 else {"pressed": [&"hunger"]})
				# An act on nothing is learned from its own tries as well.
				rig.owners.experience.teach(&"rest", {}, ["act"], {"relief": {&"energy": 0.1}, "pressed": [&"energy"]})
			var starts: Array = rig.source.generate()
			var before := JSON.stringify(rig.owners.experience.entries().map(func(entry): return entry.occurred))
			var planned := _words(rig, starts)
			for candidate in starts:
				for reason in candidate.reasons:
					if reason.term != Rules.Term.BODILY_NEED or not reason.source in [&"knowledge", &"ledger"]:
						continue
					compared += 1
					var mine = planned.get("%s %s" % [candidate.stable_key(), reason.key])
					_expect(mine != null and absf(mine.value - reason.value) < 1e-6 or mine != null and mine.detail.acts.size() > 1 and mine.value > reason.value,
							"%s for %s: %f today, %s planned" % [candidate.stable_key(), reason.key, reason.value, "nothing" if mine == null else str(mine.value)])
			starts.reverse()
			var again := _words(rig, starts)
			_expect(again.size() == planned.size() and planned.keys().all(func(key): return again[key].value == planned[key].value),
					"whatever the order of the offers")
			_expect_equal(JSON.stringify(rig.owners.experience.entries().map(func(entry): return entry.occurred)), before, "planning teaches nothing")
	_expect(compared >= 20, "enough compared: %d" % compared)


## Only these things of the island, all within sight of him.
func _island(ids: Array):
	var pack = ContentPackLoader.read("res://content/first_island.json")
	pack.scenario.placements = pack.scenario.placements.filter(func(placed): return ids.has(placed.id))
	for index in range(pack.scenario.placements.size()):
		pack.scenario.placements[index].merge({"place": "beach", "point": [index - 4, 20]}, true)
	var rig = _rig_from(pack, 5, {&"hunger": 0.8})
	if rig != null:
		_look(rig)
		rig.owners.experience.seed_hunch(&"strike", "gives:edible", "act", 0.6, 0.0)
	return rig


## {"act target": acts of the plan} for hunger.
func _for_food(rig) -> Dictionary:
	var result := {}
	for candidate in _planned(rig, rig.source.generate()):
		for reason in candidate.reasons:
			if reason.condition == &"relieved:hunger":
				var target = candidate.bindings.get_subject(&"target")
				result["%s %s" % [candidate.intention_id.value, "" if target == null else target.id.value]] = reason.detail.acts
	return result


## With berries at hand: other food makes no step towards the coconut worthless.
func _shakes_strikes_and_eats() -> void:
	var rig = _island(["palm_1", "hanging_1", "coconut_3", "stone_1", "bush_1"])
	if rig == null:
		return
	var found := _for_food(rig)
	_expect_equal(found.get("shake palm_1"), ["shake", "strike", "eat"], "shakes the palm for food: %s" % found)
	_expect_equal(found.get("strike coconut_3"), ["strike", "eat"], "opens the one that lies there")
	_expect_equal(found.get("eat bush_1"), ["eat"], "or eats berries")
	rig = _island(["palm_1", "coconut_3", "stone_1"])
	_expect(not _for_food(rig).has("shake palm_1"), "a palm he sees nothing on promises no food")


func _a_missing_tool_is_made_first() -> void:
	for with_stone in [false, true]:
		var rig = _island(["coconut_3", "stump_1"] + (["stone_1"] if with_stone else []))
		if rig == null:
			return
		rig.owners.experience.seed_hunch(&"tap", "gives:impact_surface", "act", 0.5, 0.0)
		var found := _for_food(rig)
		var others: Array = found.keys().filter(func(act): return act.begins_with("tap"))
		if with_stone:
			_expect_equal(others, [], "with a stone at hand nobody makes one")
		else:
			_expect(not others.is_empty() and found[others[0]] == ["tap", "strike", "eat"], "first what he strikes with: %s" % found)
