extends "res://tests/headless/support/emotion_case.gd"

## What he sees may leave the seed of a dream; a pause brings it to mind, and it waits
## while a work is under way. A work that every way has failed him for is shelved, and
## goes on when there is another. Off, as the game has it, none of this happens.

const SCENE := "res://content/scenarios/coconut_scene.json"
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const Dreams = preload("res://src/domain/projects/dream_service.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const PlannedOffers = preload("res://src/domain/cognition/planned_offers.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Life = ProjectInstance.Lifecycle
const SHAKEN := {&"target": &"frond_palm"}


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_the_goal_format(pack)
	_what_he_sees_leaves_a_seed(pack)
	_a_pause_brings_it_to_mind(pack)
	_the_sea_does_too(pack)
	_it_waits_its_turn(pack)
	_what_it_takes(pack)
	_a_blocked_work_is_shelved(pack)
	_off_there_are_no_dreams(pack)
	_completed = true


func _the_goal_format(pack: Dictionary) -> void:
	var content = ContentPackLoader.new().load_dictionary(pack)
	_expect(content.ok, "loads: %s" % [content.diagnostics])
	var raft = content.value.goal_definitions()[0]
	_expect_equal([raft.id.value, raft.meaning, raft.scale, raft.shown_by], [&"raft", &"leaving", &"dream", &"look_at_sea"], "the raft")
	_expect_equal(raft.requires, [{"id": &"logs", "role": &"float", "count": 3, "fits": {"form": &"log"}}], "takes three logs")
	var hull = content.value.get_entity_definition(DomainId.entity_type(&"wreck_hull"))
	var drift = content.value.get_entity_definition(DomainId.entity_type(&"driftwood"))
	_expect_equal([raft.born_of(hull, &"grove"), raft.born_of(drift, &"beach"), raft.born_of(drift, &"grove"), raft.born_of(null, &"beach")], [true, true, false, false], "the wreck, or a log on the beach")
	for wrong in [{"scale": "whim"}, {"born_from": []}, {"born_from": [{"sees": {"place": "beach"}}]}, {"requires": []}, {"shown_by": ""}, {"shown_by": "no_such_act"}, {"extra": 1},
			{"requires": [{"id": "logs", "part": {"role": "float", "count": 0, "fits": {"form": "log"}}}]}, {"requires": [{"id": "logs", "part": {"role": "float", "count": 1, "fits": {}}}]}]:
		var bad: Dictionary = pack.duplicate()
		bad.goals = [pack.goals[0].merged(wrong, true)]
		_expect(not ContentPackLoader.new().load_dictionary(bad).ok, "refused: %s" % [wrong])
	for seeds in [[{"goal": "raft"}], [{"goal": "raft", "from": "nothing"}], {}]:
		var bad: Dictionary = pack.duplicate()
		bad.scenario = pack.scenario.merged({"seeds": seeds}, true)
		_expect(not ScenarioLayoutLoader.new().load_dictionary(bad).ok, "no seed: %s" % [seeds])


func _what_he_sees_leaves_a_seed(pack: Dictionary) -> void:
	for near in [true, false]:
		var bare: Dictionary = pack.duplicate(true)
		bare.scenario.seeds = []
		if not near:
			bare.scenario.placements = bare.scenario.placements.filter(func(placed): return placed.id != "wreck_1")
		var rig = _start(bare)
		if rig == null:
			return
		_expect_equal(_seed(rig), null, "nothing yet")
		_look(rig)
		rig.step()
		_expect_equal(_seed(rig) != null, near, "a wreck in sight: %s" % near)
		_expect_equal(Dreams.dreams(rig.owners.projects, rig.content), [], "it is no goal yet")


func _a_pause_brings_it_to_mind(pack: Dictionary) -> void:
	var rig = _start(pack)
	if rig == null:
		return
	_look(rig)
	_expect_equal(_after_a_meal(rig), [[AttentionStore.PAUSE, &"raft"]], "at the first pause he thinks of the raft")
	_expect_equal([_seed(rig), _dream(rig).lifecycle], [null, Life.WAITING], "the seed is a goal now, and it waits")
	rig.owners.attention.advance(AttentionStore.PAUSE_APART)
	_expect_equal(_after_a_meal(rig), [[AttentionStore.PAUSE, &"raft"]], "at the next he thinks of it again")
	_expect_equal(Dreams.dreams(rig.owners.projects, rig.content).size(), 1, "it is one and the same")


func _the_sea_does_too(pack: Dictionary) -> void:
	var rig = _start(pack)
	if rig == null:
		return
	_look(rig)
	_expect_equal(rig.composition.progress.dreams.comes_to_mind(&"admire"), &"", "not whatever he looks at")
	_expect_equal(rig.composition.progress.dreams.comes_to_mind(&"look_at_sea"), &"raft", "the sea shows it")
	_expect_equal(rig.composition.progress.dreams.comes_to_mind(&"look_at_sea"), &"", "once")


func _it_waits_its_turn(pack: Dictionary) -> void:
	for ending in [Life.COMPLETED, Life.ABANDONED, Life.PAUSED]:
		var rig = _start(pack)
		if rig == null:
			return
		_look(rig)
		rig.composition.progress.dreams.comes_to_mind()
		rig.composition.progress.advance_interest(100.0)
		_expect_equal([_dream(rig).lifecycle, _dream(rig).idle_seconds], [Life.WAITING, 0.0], "its clock stands still")
		_expect(not _view(rig).goals.any(func(motive): return String(motive.condition).contains("raft")), "it asks for nothing")
		_hut(rig).lifecycle = ending
		rig.composition.progress.advance_interest(0.5)
		_expect_equal(_dream(rig).lifecycle, Life.ACTIVE, "no work under way: its turn")
		_expect_equal(_view(rig).goals.map(func(motive): return String(motive.condition)), ["filled:raft~1/logs"], "now it asks")
		_hut(rig).lifecycle = Life.ACTIVE
		rig.composition.progress.advance_interest(0.5)
		_expect_equal(_dream(rig).lifecycle, Life.WAITING, "the hut again: it makes way")
		_hut(rig).lifecycle = ending
		rig.composition.progress.advance_interest(0.5)
		_expect(not rig.composition.progress.take_let_go(), "he has let go of nothing")
		rig.composition.progress.advance_interest(Rules.PULL_GONE)
		_expect_equal([_dream(rig).lifecycle, rig.composition.progress.take_let_go()], [Life.ABANDONED, true], "two days with nothing done for it")


func _what_it_takes(pack: Dictionary) -> void:
	var rig = _start(ScenarioLayoutLoader.varied(pack, "driftwood"))
	if rig == null:
		return
	_look(rig)
	var dreams = rig.composition.progress.dreams
	dreams.comes_to_mind()
	_expect_equal(_steps_to_raft(rig), [], "waiting, no log is wanted for it")
	_hut(rig).lifecycle = Life.COMPLETED
	rig.composition.progress.advance_interest(0.5)
	_expect_equal(_steps_to_raft(rig), [["take", "log_1"], ["take", "log_2"]], "the logs are there to be taken")
	# A thing he has had in hand counts once.
	rig.composition.progress.dreams._self_state = Holding.new(&"log_1")
	rig.composition.progress.advance_interest(0.5)
	rig.composition.progress.advance_interest(0.5)
	_expect_equal([_dream(rig).met.size(), _dream(rig).idle_seconds], [1, 0.5], "one of three, and it is progress")
	_expect_equal(_steps_to_raft(rig), [["take", "log_2"]], "the other is still wanted")


func _a_blocked_work_is_shelved(pack: Dictionary) -> void:
	var rig = _start(ScenarioLayoutLoader.varied(pack, "roof_hangs"))
	if rig == null:
		return
	_look(rig)
	rig.composition.progress.dreams.comes_to_mind()
	var shadow = rig.composition.decide_in_shadow()
	for tried in range(4):
		shadow.offers(rig.source.generate())
		rig.composition.progress.review_blocked(shadow.blocked_works)
		_expect_equal([_hut(rig).lifecycle, _hut(rig).blocked], [Life.ACTIVE, false] if tried < 3 else [Life.PAUSED, true], "after %d vain tries" % tried)
		rig.owners.experience.teach(&"shake", SHAKEN, ["act"], {})
	rig.composition.progress.advance_interest(0.5)
	_expect_equal(_dream(rig).lifecycle, Life.ACTIVE, "the raft has its turn")
	shadow.offers(rig.source.generate())
	rig.composition.progress.review_blocked(shadow.blocked_works)
	_expect(_hut(rig).blocked, "nothing new, and it stays as it is")
	rig.owners.experience.seed_hunch(&"kick", "gives:what_hangs", "act", 0.6, 0.0)
	shadow.offers(rig.source.generate())
	rig.composition.progress.review_blocked(shadow.blocked_works)
	_expect_equal([_hut(rig).lifecycle, _hut(rig).blocked], [Life.ACTIVE, false], "another way: on with it")
	rig.composition.progress.advance_interest(0.5)
	_expect_equal(_dream(rig).lifecycle, Life.WAITING, "and the raft waits")


func _off_there_are_no_dreams(pack: Dictionary) -> void:
	var rig = _rig_from(pack)
	if rig == null:
		return
	rig.composition.show_needs()
	_look(rig)
	_expect_equal(_after_a_meal(rig), [[AttentionStore.PAUSE, &""]], "a pause, and no thought")
	rig.composition.progress.review_blocked({_hut(rig).id.value: true})
	_expect_equal([_hut(rig).lifecycle, Dreams.dreams(rig.owners.projects, rig.content)], [Life.ACTIVE, []], "nothing is shelved as blocked")


## Hands with one thing in them.
class Holding:
	extends RefCounted
	var _held: StringName

	func _init(held: StringName) -> void:
		_held = held

	func holds(subject, relation_name: StringName) -> bool:
		return relation_name == &"held_by" and subject.id.value == _held


func _start(pack: Dictionary):
	var rig = _rig_from(pack)
	if rig != null:
		rig.composition.show_needs()
		rig.composition.dream()
	return rig


func _seed(rig):
	return rig.owners.project_ideas.seed_of(rig.content.goal_definitions()[0].id)


func _dream(rig):
	return Dreams.dreams(rig.owners.projects, rig.content)[0]


func _hut(rig):
	return rig.owners.projects.instances().filter(func(one): return one.subject_bindings.has(&"site"))[0]


func _view(rig) -> Dictionary:
	return rig.source.surroundings().merged(rig.project_source.wanted())


## [act, target] of the offers with a reason of a goal.
func _steps_to_raft(rig) -> Array:
	var offers: Array = PlannedOffers.of(rig.source.generate(), rig.owners.experience, rig.owners.drives, rig.owners.emotions, rig.content, _view(rig)).filter(
		func(offer): return offer.reasons.any(func(reason): return reason.term == Rules.Term.GOAL and String(reason.key).begins_with("raft")))
	var result: Array = offers.map(func(offer): return [String(offer.intention_id.value), String(offer.bindings.get_subject(&"target").id.value)])
	result.sort()
	return result


## [kind, thought] of his moments once he has eaten his fill.
func _after_a_meal(rig) -> Array:
	rig.owners.drives.set_value(&"hunger", 0.2)
	rig.owners.attention.drop_moments()
	rig.owners.attention.watching = null
	rig.emotions.clear()
	rig.composition.attention.learned([{"lesson": Lesson.new(), "relief": {&"hunger": 0.4}, "times": 5, "failures": 0, "new": false, "fresh": 0.0}])
	rig.composition.attention.settle([], 0.5, [], true, false, false)
	return rig.owners.attention.moments().map(func(one): return [one.kind, one.get("thought", &"")])
