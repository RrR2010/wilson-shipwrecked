extends "res://tests/headless/support/emotion_case.gd"

## A work left alone: it calls him more from one day to the next, then less, and at two
## days he gives it up and has his moment about it. Seeing a part that serves brings it
## back. Off, as the game has it, everything is as before.

const SCENE := "res://content/scenarios/coconut_scene.json"
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ACTIVE := ProjectInstance.Lifecycle.ACTIVE
const ABANDONED := ProjectInstance.Lifecycle.ABANDONED


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_it_calls_him_then_lets_go(pack)
	_one_long_step_is_many_short_ones(pack)
	_he_gives_it_up_with_a_moment(pack)
	_a_part_that_serves_brings_it_back(pack)
	_blows_alone_shelve_nothing(pack)
	_it_is_the_same_after_a_load(pack)
	_off_it_is_as_before(pack)
	_completed = true


func _it_calls_him_then_lets_go(pack: Dictionary) -> void:
	var rig = _scene(pack, "hungry")
	if rig == null:
		return
	var work = _work(rig)
	var offered := {}
	for age in [0.0, 300.0, 900.0, 1500.0, 1800.0]:
		_wait(rig, age - work.idle_seconds)
		offered[age] = _offer(rig)
		_expect_equal([work.lifecycle, work.interest], [ACTIVE, 1.0], "after %d s it is still his" % age)
		_expect(absf(offered[age] - rig.project_source.wanted().goals[0].pressure) < 1e-6, "both sources agree")
	_expect(offered[0.0] > 0.0 and is_equal_approx(offered[300.0], offered[0.0]), "at first as ever")
	_expect(offered[900.0] > offered[300.0] and offered[1500.0] > offered[900.0], "then it grows: %s" % offered)
	_expect(offered[1800.0] < offered[0.0] and offered[1800.0] > 0.0, "and fades: %s" % offered)
	_wait(rig, 120.0)
	_expect_equal([work.lifecycle, work.interest], [ABANDONED, 1.0], "at two days he gives it up, though he liked it")
	_expect_equal(rig.project_source.wanted().goals, [], "and wants nothing of it")


func _one_long_step_is_many_short_ones(pack: Dictionary) -> void:
	for seconds in [700.0, 1919.0, 1920.0, 5000.0]:
		var ends: Array = []
		for pieces in [1, 100]:
			var rig = _scene(pack, "no_roof")
			if rig == null:
				return
			for piece in range(pieces):
				_wait(rig, seconds / pieces)
			ends.append([_work(rig).lifecycle, snappedf(_work(rig).idle_seconds, 0.001)])
		_expect_equal(ends[0], ends[1], "%d s in one or in many" % seconds)


func _he_gives_it_up_with_a_moment(pack: Dictionary) -> void:
	for seed in [1, 2, 3]:
		var rig = _scene(pack, "no_roof", seed)
		if rig == null:
			return
		_wait(rig, 1910.0)
		var seen := 0
		for index in range(160):
			rig.step()
			for moment in rig.owners.attention.moments():
				if moment.kind == AttentionStore.GIVE_UP:
					seen += 1
					_expect_equal(moment.subject.id.value, &"hut_1", "it is about the hut")
			if seen > 0 and rig.owners.attention.moment() == null:
				break
		_expect(_work(rig).lifecycle == ABANDONED and seen > 0, "seed %d: given up, and it shows" % seed)
		_expect(seen < 20, "once, and briefly: %d steps" % seen)


func _a_part_that_serves_brings_it_back(pack: Dictionary) -> void:
	for variant in ["hungry", "no_roof"]:
		var rig = _scene(pack, variant)
		if rig == null:
			return
		var work = _work(rig)
		_wait(rig, 2000.0)
		_wait(rig, 1.0)
		_expect_equal(work.lifecycle, ABANDONED, "staying beside it is not coming back")
		work.away_from_site = true
		_wait(rig, 1.0)
		if variant == "no_roof":
			_expect_equal(work.lifecycle, ABANDONED, "the site alone is not enough")
			continue
		_expect_equal([work.lifecycle, work.interest], [ACTIVE, 1.0], "a frond there: his again")
		_expect(work.idle_seconds <= 1.0, "and two days more before he tires of it")


func _blows_alone_shelve_nothing(pack: Dictionary) -> void:
	var rig = _scene(pack, "no_roof")
	if rig == null:
		return
	var work = _work(rig)
	rig.progress._lower(work, 0.1)
	_expect_equal([work.lifecycle, work.interest], [ACTIVE, 0.1], "he likes it less, and it is still his")
	rig.progress._lower(work, 0.0)
	_expect_equal(work.lifecycle, ABANDONED, "until nothing of it is left")
	_expect_equal(rig.progress.take_given_up().size(), 1, "which he lets go of as well")


func _it_is_the_same_after_a_load(pack: Dictionary) -> void:
	var rig = _scene(pack, "no_roof")
	if rig == null:
		return
	_wait(rig, 1500.0)
	var again = rig.restored_copy()
	_expect(again != null, "loads")
	if again != null:
		_expect_equal(_work(again).idle_seconds, _work(rig).idle_seconds, "how long it was left alone is kept")


func _off_it_is_as_before(pack: Dictionary) -> void:
	var rig = _scene(pack, "no_roof", 1, false)
	if rig == null:
		return
	_wait(rig, 900.0)
	_expect(_work(rig).idle_seconds == 300.0 and absf(_work(rig).interest - 0.5) < 0.01, "interest fades after the grace")
	_wait(rig, 5000.0)
	_expect_equal([_work(rig).lifecycle, rig.progress.take_given_up()], [ABANDONED, []], "and ends without a word")


func _scene(pack: Dictionary, variant: String, seed := 1, over_time := true):
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, variant), seed)
	if rig == null:
		return null
	if over_time:
		rig.composition.pull_over_time()
	_look(rig)
	_work(rig).idle_seconds = 0.0
	return rig


func _wait(rig, seconds: float) -> void:
	rig.progress.advance_interest(seconds)


func _work(rig):
	return rig.owners.projects.instances()[0]


## What the roof is worth to him now, as the work's own source offers it.
func _offer(rig) -> float:
	var most := 0.0
	for offer in rig.project_source.generate():
		most = maxf(most, _term(offer, Rules.Term.GOAL))
	return most
