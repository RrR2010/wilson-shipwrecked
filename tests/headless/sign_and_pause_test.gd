extends "res://tests/headless/support/emotion_case.gd"

## A need shows before it acts, once for each band it rises into and again only after it
## was calm; and a large relief, with nothing else the matter, leaves him a pause. Off,
## as the game has it, neither happens.

const ThoughtRow = preload("res://src/infrastructure/presentation/thought_row.gd")
const ThoughtIconLibrary = preload("res://src/infrastructure/presentation/thought_icon_library.gd")
const SCENE := "res://content/scenarios/coconut_scene.json"
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const AttentionService = preload("res://src/application/simulation/attention_service.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const Gate = preload("res://src/application/simulation/reconsideration_gate.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const WORDS := "res://content/words_pt.json"
const BELLY := &"belly"

## Loaded once: [content, layout].
var _loaded: Array = []


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_the_sign_is_data()
	_it_shows_once_for_each_band(pack)
	_it_waits_for_his_hands(pack)
	_danger_puts_it_off(pack)
	_two_needs_show_in_turn(pack)
	_a_large_relief_leaves_a_pause(pack)
	_not_every_relief_does(pack)
	_it_fits_among_what_he_feels(pack)
	_the_balloon_tells_them(pack)
	_he_lives_through_both(pack)
	_completed = true


func _the_sign_is_data() -> void:
	var record := {"id": "cold", "kind": "bodily", "rate_per_second": 0.1}
	_expect_equal(NeedDefinition.from_record(record).sign, &"", "a need need not show")
	_expect_equal(NeedDefinition.from_record(record.merged({"sign": "shiver"})).sign, &"shiver", "or shows as it says")
	for wrong in ["", 3, null, ["shiver"]]:
		_expect(NeedDefinition.from_record(record.merged({"sign": wrong})) == null, "no sign: %s" % [wrong])
	var words: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(WORDS))["moments"]
	for definition in NeedSet.core().definitions():
		_expect(definition.sign == &"" or words.has(String(definition.sign)), "%s has words" % definition.sign)
	_expect(words.has(String(AttentionStore.PAUSE)), "the pause has words")


func _it_shows_once_for_each_band(pack: Dictionary) -> void:
	var rig = _scene(pack)
	if rig == null:
		return
	_expect_equal(_after_an_act(rig, 0.54), [], "not yet")
	_expect_equal(_after_an_act(rig, 0.55), [[BELLY, 2.0], [AttentionStore.LOOK_AROUND, 2.0]], "it presses: he feels it, then looks about")
	for value in [0.60, 0.50, 0.56, 0.46, 0.79]:
		_expect_equal(_after_an_act(rig, value), [], "shown already at %s" % value)
	_expect_equal(_after_an_act(rig, 0.80).size(), 2, "urgent: once more")
	_expect_equal(_after_an_act(rig, 0.60) + _after_an_act(rig, 0.85), [], "and no more")
	_expect_equal(_after_an_act(rig, 0.44), [], "calm again")
	_expect_equal(_after_an_act(rig, 0.95).size(), 2, "both bands at one go are one sign")
	_expect_equal(_after_an_act(rig, 0.85), [], "not two")


func _it_waits_for_his_hands(pack: Dictionary) -> void:
	var rig = _scene(pack)
	if rig == null:
		return
	_need(rig, &"hunger", 0.6)
	for index in range(400):
		var before: bool = rig.executor.is_acting()
		rig.step()
		if _kinds(rig).has(BELLY):
			_expect(not rig.executor.is_acting(), "his hands are free")
			return
		_expect(before or rig.executor.is_acting() or rig.owners.attention.moment() != null, "only an act or a moment puts it off")
	_expect(false, "it showed")


func _danger_puts_it_off(pack: Dictionary) -> void:
	var rig = _scene(pack)
	if rig == null:
		return
	_need(rig, &"hunger", 0.6)
	rig.composition.attention.settle([Gate.Trigger.THREAT], 0.5, [], true, false, false)
	_expect_equal(_kinds(rig), [], "not now")
	_expect_equal(_after_an_act(rig, 0.6).size(), 2, "but afterwards")


func _two_needs_show_in_turn(pack: Dictionary) -> void:
	var rig = _scene(pack)
	if rig == null:
		return
	_need(rig, &"thirst", 0.7)
	_expect_equal(_after_an_act(rig, 0.6)[0][0], NeedSet.core().definitions()[1].sign, "the worse first")
	_expect_equal(_after_an_act(rig, 0.6)[0][0], BELLY, "then the other")
	_expect_equal(_after_an_act(rig, 0.6), [], "then none")


func _a_large_relief_leaves_a_pause(pack: Dictionary) -> void:
	for dreaminess in [0.0, 0.5, 1.0]:
		var rig = _scene(pack)
		if rig == null:
			return
		rig.owners.traits._pace[&"dreaminess"] = dreaminess
		_ate(rig, 0.25)
		_expect_equal(_after_an_act(rig, 0.40), [[AttentionStore.PAUSE, 6.0 + 2.0 * dreaminess]], "a pause, as long as he is dreamy")
		_ate(rig, 0.45)
		_expect_equal(_after_an_act(rig, 0.10), [], "one is enough for a while")
		rig.owners.attention.advance(AttentionStore.PAUSE_APART)
		_expect_equal(_after_an_act(rig, 0.10), [], "nor does he owe himself the one he had not")
		_ate(rig, 0.3)
		_expect_equal(_after_an_act(rig, 0.10).size(), 1, "later there is another")


func _not_every_relief_does(pack: Dictionary) -> void:
	for case in [["a bite", 0.2, &"hunger", 0.3, {}], ["something else presses", 0.3, &"hunger", 0.3, {"thirst": 0.5}], ["still hungry", 0.3, &"hunger", 0.5, {}],
			["no meal", 0.5, &"stimulation", 0.3, {}]]:
		var rig = _scene(pack)
		if rig == null:
			return
		for need_id in case[4]:
			_need(rig, StringName(need_id), case[4][need_id])
		_ate(rig, case[1], case[2])
		_expect_equal(_after_an_act(rig, case[3]), [], case[0])
	var rig = _scene(pack)
	if rig == null:
		return
	rig.emotions.raise(&"fear", &"felt", 0.8, 180.0, null, &"crab", &"", 0.3)
	rig.emotions.advance(10.0)
	_ate(rig, 0.4)
	_expect(not _after_an_act(rig, 0.2).any(func(one): return one[0] == AttentionStore.PAUSE), "not while something frightens him")


func _it_fits_among_what_he_feels(pack: Dictionary) -> void:
	var rig = _scene(pack)
	if rig == null:
		return
	for emotion in [&"delight", &"relief"]:
		rig.emotions.raise(emotion, &"felt", 0.9, 40.0, null, &"meal", &"eat")
	_ate(rig, 0.4)
	var given := _after_an_act(rig, 0.2)
	_expect(given.size() <= AttentionStore.MAX_MOMENTS and given.back()[0] == AttentionStore.PAUSE, "last, and never lost: %s" % [given])
	rig.emotions.raise(&"pride", &"felt", 0.9, 40.0, null, &"meal", &"eat")
	_expect_equal(_after_an_act(rig, 0.6).filter(func(one): return one[0] == BELLY), [], "a sign waits for a quiet end")
	rig.emotions.clear()
	_expect_equal(_after_an_act(rig, 0.6).size(), 2, "and then comes")


## The need a sign is of, the dream a pause brought up, the work he lets go of.
func _the_balloon_tells_them(pack: Dictionary) -> void:
	var rig = _start(pack)
	if rig == null:
		return
	var site = rig.owners.projects.instances()[0].subject_bindings.get_subject(&"site")
	for case in [
		[BELLY, null, &"", "target need hunger"], [AttentionStore.PAUSE, null, &"raft", "target work raft"], [AttentionStore.PAUSE, null, &"", "intent intent pause"],
		[AttentionStore.GIVE_UP, site, &"", "target work rain_shelter"], [AttentionStore.GIVE_UP, null, &"", "intent intent give_up"],
	]:
		var record: Dictionary = rig.composition.thoughts._dwelt_on({"kind": case[0], "left": 1.0, "subject": case[1], "thought": case[2]}).to_record()
		var row: Array = ThoughtRow.of(record)
		_expect_equal(row.map(func(item): return "%s %s %s" % [item.place, item.family, item.key]), [case[3]], "what the balloon shows of %s" % case[0])
		_expect_equal(row[0].get("over", false), case[0] == AttentionStore.GIVE_UP and case[1] != null, "crossed out only when he lets go of it")
		_expect(ThoughtIconLibrary.new().has_drawing(row[0].family, row[0].key), "and it is drawn")


func _he_lives_through_both(pack: Dictionary) -> void:
	var rig = _rig_from(ScenarioLayoutLoader.varied(pack, "other_food"), 1, {"hunger": 0.54})
	if rig == null:
		return
	var shown: Array = []
	for index in range(600):
		rig.step()
		var moment = rig.owners.attention.moment()
		if moment != null and [BELLY, AttentionStore.PAUSE].has(moment.kind) and (shown.is_empty() or shown.back() != moment.kind):
			shown.append(moment.kind)
	_expect(shown.has(BELLY), "his belly shows in an ordinary life: %s" % [shown])


func _start(pack: Dictionary):
	if _loaded.is_empty():
		_loaded = [ContentPackLoader.new().load_dictionary(pack).value, ScenarioLayoutLoader.new().load_dictionary(pack).value]
	var rig = ExperienceRig.new()
	_expect_equal(rig.start(_loaded[0], _loaded[1], 5, _loaded[0].get_wilson_profile_definition(&"explorer"), {}), "", "starts")
	return rig


func _scene(pack: Dictionary):
	var rig = _start(pack)
	if rig == null:
		return null
	_look(rig)
	rig.owners.attention.drop_moments()
	rig.owners.attention.watching = null
	rig.emotions.clear()
	return rig


func _need(rig, need_id: StringName, value: float) -> void:
	rig.owners.drives.set_value(need_id, value)


func _ate(rig, amount: float, need_id: StringName = &"hunger") -> void:
	var lesson = Lesson.new()
	rig.composition.attention.learned([{"lesson": lesson, "relief": {need_id: amount}, "times": 5, "failures": 0, "new": false, "fresh": 0.0}])


## What he gives a moment to at the end of an act, this hungry: [kind, seconds] in order.
func _after_an_act(rig, hunger: float) -> Array:
	_need(rig, &"hunger", hunger)
	rig.owners.attention.drop_moments()
	rig.composition.attention.settle([], 0.5, [], true, false, false)
	return rig.owners.attention.moments().map(func(one): return [one.kind, snappedf(one.left, 0.001)])


func _kinds(rig) -> Array:
	return rig.owners.attention.moments().map(func(one): return one.kind)
