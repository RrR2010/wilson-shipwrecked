extends "res://tests/headless/support/memory_case.gd"

const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")
const EpisodeMemory = preload("res://src/domain/cognition/episode_memory.gd")
const EpisodeCandidate = preload("res://src/domain/cognition/episode_candidate.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")

## Memory by likeness (composition design, block 4): the stories come out of generic
## rules, with things that exist only here.


func _run() -> void:
	_what_hurt_him_is_seen_in_what_is_like_it()
	_a_harmless_closer_look_calms_him_about_that_one()
	_only_living_it_again_brings_detail_back()
	_a_good_moment_cheers_him_later()
	_round_things_make_him_pause()
	_a_profile_may_be_born_with_nothing()
	_a_saved_mind_goes_on_the_same()
	_the_same_moment_is_kept_once()
	_a_faded_memory_is_never_of_just_anything()
	_a_closer_look_follows_a_feeling()
	_settling_a_memory_is_bounded()
	_completed = true


func _hurt_rig():
	var rig = rig_on(memory_pack(), {"red_1": "red_crab", "brown_1": "brown_crab", "brown_2": "brown_crab", "slab_1": "grey_slab"}, {}, "stubborn")
	if rig == null:
		return null
	quiet_steps(rig, 2)
	does(rig, "pat red_1")
	expect(memory_of(rig, "fear") != null, "being stung is remembered")
	return rig if memory_of(rig, "fear") != null else null


func _what_hurt_him_is_seen_in_what_is_like_it() -> void:
	var rig = _hurt_rig()
	if rig == null:
		return
	var memory = memory_of(rig, "fear")
	expect(memory.recalled().get(&"kind") == "red_crab" and memory.recalled().has(&"individual"), "at first all of it: %s" % memory.recalled())
	time_passes(rig, 700.0)
	expect(memory.level == 1 and not memory.recalled().has(&"individual") and memory.recalled().get(&"kind") == "red_crab", "then not which one: %s" % memory.recalled())
	washes_up(rig, "brown_3", "brown_crab")
	quiet_steps(rig)
	var moderate = feels(rig, "fear", "brown_3")
	expect(moderate != null, "a brown one frightens him")
	if moderate == null:
		return
	expect(moderate.appraisal == &"reminded" and moderate.intensity() < 0.7, "less than the sting did: %s" % moderate.intensity())
	expect_told(rig.composition.thoughts.current, "crab_then_buoy", 0)
	time_passes(rig, 1300.0)
	expect(memory.level == 2 and not memory.recalled().has(&"kind") and memory.recalled().get(&"form_family") == "animal_low", "then only what sort: %s" % memory.recalled())
	time_passes(rig, 2000.0)
	expect_equal(memory.recalled(), {&"feature:colour": "red"}, "last, what was rare about it")
	washes_up(rig, "float_1", "red_buoy")
	quiet_steps(rig)
	var weak = feels(rig, "fear", "float_1")
	expect(weak != null, "a red float reminds him")
	if weak == null:
		return
	expect(weak.intensity() < moderate.peak, "weaker still: %s after %s" % [weak.intensity(), moderate.peak])
	expect_told(rig.composition.thoughts.current, "crab_then_buoy", 1)
	expect(emotional_worth(rig, "look_closer float_1") > 0.0, "he would look closer")
	expect(emotional_worth(rig, "keep_away float_1") == 0.0, "and not run")
	washes_up(rig, "slab_2", "grey_slab")
	quiet_steps(rig)
	expect(feels(rig, "fear", "slab_2") == null, "a grey slab is nothing to him")


func _a_harmless_closer_look_calms_him_about_that_one() -> void:
	var rig = _hurt_rig()
	if rig == null:
		return
	time_passes(rig, 4000.0)
	washes_up(rig, "float_1", "red_buoy")
	quiet_steps(rig)
	var first = feels(rig, "fear", "float_1")
	expect(first != null, "the float reminds him")
	if first == null:
		return
	var strength: float = memory_of(rig, "fear").strength
	does(rig, "look_closer float_1")
	expect(rig.owners.episodes.reminder_of(ref("float_1"), &"fear")["calm"] == 1, "nothing came of it")
	expect(memory_of(rig, "fear") != null and memory_of(rig, "fear").strength == strength, "the memory itself stays")
	time_passes(rig, 400.0)
	rig.owners.episodes.notice(ref("float_1"))
	washes_up(rig, "float_2", "red_buoy")
	quiet_steps(rig)
	expect(feels(rig, "fear", "float_1") == null and feels(rig, "fear", "float_2") != null, "another one still does it, this one no more")


func _only_living_it_again_brings_detail_back() -> void:
	var rig = _hurt_rig()
	if rig == null:
		return
	var memory = memory_of(rig, "fear")
	time_passes(rig, 2000.0)
	var before: float = memory.strength_at(rig.owners.episodes.clock)
	washes_up(rig, "brown_3", "brown_crab")
	quiet_steps(rig)
	expect(feels(rig, "fear", "brown_3") != null, "he is reminded")
	expect(memory.level == 2 and memory.strength > before and memory.strength <= memory.felt, "stronger and no clearer: %s after %s" % [memory.strength, before])
	rig.emotions.clear()
	# With more things than one decision considers, they take turns by its number.
	for turn in 8:
		if offered(rig).has("pat red_1"):
			break
		rig.source._random.decision_number += 1
	does(rig, "pat red_1")
	expect(memory.level == 0 and memory.recalled().get(&"kind") == "red_crab" and memory.strength == memory.felt, "stung again, he has it all back")


func _a_good_moment_cheers_him_later() -> void:
	var rig = rig_on(memory_pack(), {"nut_1": "milk_nut", "slab_1": "grey_slab"}, {&"thirst": 0.95})
	if rig == null:
		return
	quiet_steps(rig, 2)
	var thoughts: Array = does(rig, "drink nut_1")
	expect(thoughts.size() >= 2, "he drinks, and is glad: %s" % [thoughts])
	for index in mini(2, thoughts.size()):
		expect_told(thoughts[index], "a_drink_after_thirst", index)
	var memory = memory_of(rig, "joy")
	expect(memory != null, "a drink after long thirst is remembered")
	if memory == null:
		return
	time_passes(rig, 700.0)
	washes_up(rig, "nut_2", "milk_nut")
	quiet_steps(rig)
	expect(feels(rig, "joy", "nut_2") != null, "the next one cheers him")
	expect_told(rig.composition.thoughts.current, "a_drink_after_thirst", 2)
	expect(emotional_worth(rig, "dance nut_2") > 0.0, "he could dance")


func _round_things_make_him_pause() -> void:
	var rig = rig_on(memory_pack(), {"slab_1": "grey_slab", "log_1": "brown_log"})
	if rig == null:
		return
	quiet_steps(rig, 3)
	expect(rig.emotions.active().is_empty(), "a slab and a log leave him as he is")
	washes_up(rig, "ball_1", "grey_ball")
	quiet_steps(rig)
	expect(feels(rig, "longing", "ball_1") != null, "a round thing moves him")
	expect(emotional_worth(rig, "linger ball_1") > 0.0, "he could stay a while")
	expect_told(rig.composition.thoughts.current, "something_round", 0)
	washes_up(rig, "ball_2", "grey_ball")
	quiet_steps(rig)
	expect(feels(rig, "longing", "ball_2") == null, "not every time")
	time_passes(rig, 50000.0)
	var memory = memory_of(rig, "longing")
	expect(memory != null and memory.recalled() == {&"look:round": "yes"} and memory.level == 3, "it never goes and never says more")
	memory.relive(rig.owners.episodes.clock, 1.0, 0.0)
	expect(memory.recalled() == {&"look:round": "yes"} and memory.level == 3, "not even when lived again")


func _a_profile_may_be_born_with_nothing() -> void:
	var pack := memory_pack()
	pack.profiles[0].erase("memories")
	pack.profiles[1].memories = [{"like": {"colour": "red"}, "emotion": "fear", "strength": 0.9}]
	var plain = rig_on(pack, {"ball_1": "grey_ball", "float_1": "red_buoy"})
	quiet_steps(plain, 2)
	expect(plain.owners.episodes.entries().is_empty() and plain.emotions.active().is_empty(), "no memory, no feeling")
	var other = rig_on(pack, {"slab_1": "grey_slab", "float_1": "red_buoy"}, {}, "cautious")
	quiet_steps(other, 2)
	expect(feels(other, "fear", "float_1") != null, "another profile is born with another")
	pack.profiles[1].memories = [{"like": {"look": "sulky"}, "emotion": "fear", "strength": 0.9}]
	refused(pack, "sulky", "an unknown look")
	pack.profiles[1].memories = [{"like": {"look": "round"}, "emotion": "grumpiness", "strength": 0.9}]
	refused(pack, "grumpiness", "an unknown emotion")


func _a_saved_mind_goes_on_the_same() -> void:
	var rig = _hurt_rig()
	if rig == null:
		return
	time_passes(rig, 4000.0)
	washes_up(rig, "float_1", "red_buoy")
	quiet_steps(rig)
	var copy = rig.restored_copy()
	for run in [rig, copy]:
		run.clock = 1
		washes_up(run, "brown_3", "brown_crab")
		for index in 300:
			run.step()
		time_passes(run, 1000.0)
		washes_up(run, "float_2", "red_buoy")
		for index in 60:
			run.step()
	var went_on: Dictionary = SimulationSnapshotService.new().capture_owners(rig.owners)
	var loaded: Dictionary = SimulationSnapshotService.new().capture_owners(copy.owners)
	for section in went_on:
		expect(var_to_bytes(went_on[section]) == var_to_bytes(loaded[section]), "%s is the same in the loaded run" % section)


func _the_same_moment_is_kept_once() -> void:
	var rig = _hurt_rig()
	if rig == null:
		return
	does(rig, "pat red_1")
	expect(rig.owners.episodes.memories().filter(func(entry): return entry["memory"].emotion == &"fear").size() == 1, "stung twice by it, one memory")


## Of a thing with no parts and no features, what is left is what it was.
func _a_faded_memory_is_never_of_just_anything() -> void:
	var pack := memory_pack()
	pack.entities.append_array([{"id": "old_stump"}, {"id": "tall_tree"}, {"id": "pebble"}])
	var rig = rig_on(pack, {"stump_1": "old_stump", "stump_2": "old_stump", "tree_1": "tall_tree", "slab_1": "grey_slab"}, {}, "stubborn")
	if rig == null:
		return
	quiet_steps(rig, 2)
	var likeness := ThingLikeness.new(rig.content)
	var stump: Dictionary = likeness.signature(ref("stump_1"), rig.believed())
	var memory = EpisodeMemory.of(&"fear", &"stung", 0.8, 0.3, stump, 0.0)
	rig.owners.episodes.remember(EpisodeCandidate.new(EpistemicClaim.event_claim(ref("stump_1"), DomainId.event_definition(&"stung"), &"target"), 0.8, &"m", &"vision"), memory)
	for level in [1, 2, 3]:
		memory.blur(func(_name, _value): return 1)
		for other in ["tree_1", "slab_1"]:
			var alike: float = ThingLikeness.likeness(memory.recalled(), likeness.signature(ref(other), rig.believed()))
			expect(alike == 0.0, "level %d: nothing of a stump in %s: %s of %s" % [level, other, alike, memory.recalled()])
		expect(ThingLikeness.likeness(memory.recalled(), likeness.signature(ref("stump_2"), rig.believed())) > 0.5, "level %d: another stump is alike" % level)
	var service = rig.composition.memory
	service.witness([{"emotion": &"fear", "appraisal": &"harm_expected", "intensity": 0.8, "subject": ref("slab_1"), "harm": 0.2, "source": {}}])
	service.settle(PerceptionResult.new(), [], [], 0.0)
	expect(memory.level == 3, "a fright about a slab brings no stump back")
	service.witness([{"emotion": &"fear", "appraisal": &"harm_expected", "intensity": 0.8, "subject": ref("stump_2"), "harm": 0.2, "source": {}}])
	service.settle(PerceptionResult.new(), [], [], 0.0)
	expect(memory.level == 0, "one about another stump does")


## In the crowded pack he looks closer at what gives him pause, not at everything.
func _a_closer_look_follows_a_feeling() -> void:
	var pack: Dictionary = ContentPackLoader.read("res://tools/decision_study/content/study_island.json")
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json"))["profiles"]
	var content = load_pack(pack).value
	var rig = ExperienceRig.new()
	rig.start(content, ScenarioLayoutLoader.new().load_dictionary(pack).value, 2, content.get_wilson_profile_definition(&"explorer"), {})
	var idle: Array = []
	for index in 300:
		rig.step()
		var now = rig.owners.current_intention.current()
		if now != null and now.intention_id.value == &"look_closer" and not rig.emotions.active().any(func(state):
				return content.emotion_definitions().any(func(felt): return felt.id == state.emotion and felt.responses.has(&"examine"))):
			idle.append(index)
	expect(idle.is_empty(), "no closer look without a feeling: steps %s" % [idle])


func _settling_a_memory_is_bounded() -> void:
	var rig = _hurt_rig()
	if rig == null:
		return
	for index in 40:
		washes_up(rig, "slab_%d" % (index + 10), "grey_slab")
	quiet_steps(rig, 4)
	rig.owners.episodes.advance(4000.0)
	WorkMeter.start()
	rig.composition.memory.settle(PerceptionResult.new(), [], [], 10.0)
	var counts: Dictionary = WorkMeter.stop()
	expect(memory_of(rig, "fear").level == 3, "it settles")
	expect(counts.get(&"rarity_things", 1000) <= 12, "going by a few things: %s" % [counts])
