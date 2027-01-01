extends "res://tests/headless/support/emotion_case.gd"

## How anger ends: because what he is angry at gave way, because he tried three times, or
## in part because he was eased; not at his first answer, hit or miss. And what comes after
## vain tries is sweeter. Off, as the game has it, one answer ends it and nothing is halved.

const SCENE := "res://content/scenarios/coconut_scene.json"
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const ObservedEvent = preload("res://src/domain/cognition/observed_event.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const EmotionStore = preload("res://src/domain/cognition/emotion_store.gd")
const THING := "coconut_1"

var _hurt: Dictionary
## Loaded once; a layout is not, as a run goes on with the very emotions it lists.
var _content


func _run() -> void:
	_hurt = ScenarioLayoutLoader.varied(ContentPackLoader.read(SCENE), "hurt")
	_content = ContentPackLoader.new().load_dictionary(_hurt).value
	_it_gave_way()
	_three_tries()
	_his_own_blow_is_no_new_wrong()
	_what_is_no_answer()
	_an_animal_is_driven_off()
	_being_raised_anew()
	_a_relief_soothes()
	_winning_is_sweeter()
	_in_the_running_loop()
	_completed = true


func _it_gave_way() -> void:
	for case in [["strike", "split_open"], ["kick", "kicked"], ["slam", "split_open"]]:
		var rig = _angry()
		var happened := "rolled_off" if case[0] == "kick" else String(case[1])
		_act(rig, case[0], THING, case[1], [happened])
		_expect_equal(_anger(rig), [0.4, true], "%s: it gave way, and half of it is left" % case[0])
		_act(rig, case[0], THING, case[1], [happened])
		_expect_equal(_anger(rig), [0.4, true], "%s: that is over" % case[0])


func _three_tries() -> void:
	for acts in [["strike", "strike", "strike"], ["kick", "strike", "shout_at"]]:
		var rig = _angry()
		for index in range(2):
			_act(rig, acts[index], THING, "struck")
			_expect_equal(_anger(rig), [0.8, false], "%s, %d in vain: as angry as before" % [acts[index], index + 1])
		_act(rig, acts[2], THING, "struck")
		_expect_equal(_anger(rig), [0.4, true], "the third is enough")


## The thing he kicks hurts his foot: that angers a calm man, and keeps no anger going.
func _his_own_blow_is_no_new_wrong() -> void:
	var calm = _start()
	calm.emotions.clear()
	_act(calm, "kick", THING, "kicked", [], {}, true, &"green_coconut", true)
	_expect(not _anger(calm).is_empty() and not _anger(calm)[1], "a calm man it angers: %s" % [_anger(calm)])
	var rig = _angry()
	_act(rig, "kick", THING, "kicked", ["rolled_off"], {}, true, &"green_coconut", true)
	_expect_equal(_anger(rig), [0.4, true], "what he did in anger came back at him, and it is over all the same")


func _what_is_no_answer() -> void:
	var rig = _angry()
	for index in range(4):
		_act(rig, "strike", "palm_1", "struck")
		_act(rig, "tap", THING, "tapped")
		_act(rig, "strike", THING, "struck", [], {}, false)
	_expect_equal(_anger(rig), [0.8, false], "another thing, a tap, what never came to a blow")
	# The blow is for things only, as content says: it asks what he believes of the target.
	var definition = _content.get_action_definition_by_name(&"strike")
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _entity(THING))
	_expect(rig.appraisal.answers_a_wrong.call(definition, bindings), "a thing takes blows")
	bindings = RoleBinding.new()
	bindings.bind(&"target", _entity("gull_1"))
	_expect(not rig.appraisal.answers_a_wrong.call(definition, bindings), "an animal is not hit")


func _an_animal_is_driven_off() -> void:
	var rig = _angry(&"gull_1")
	_act(rig, "shout_at", "gull_1", "shouted", [], {}, true, &"gull")
	_expect_equal(_anger(rig), [0.8, false], "shouting alone does not do it")
	_act(rig, "chase", "gull_1", "chased", [], {}, true, &"gull")
	_expect_equal(_anger(rig), [0.4, true], "driving it off does")


func _being_raised_anew() -> void:
	var store := EmotionStore.new()
	var first = store.raise(&"anger", &"felt", 0.5, 90.0, null, &"box")
	store.count_blow(first)
	store.count_blow(first)
	var second = store.raise(&"anger", &"felt", 0.7, 90.0, null, &"box")
	_expect_equal(second.blows, 2, "a fresh cause does not forget how often he tried")
	store.advance(45.0)
	store.mark_answered(second)
	store.halve(second)
	_expect(absf(second.intensity() - 0.175) < 1e-6, "half of what was left")
	store.advance(44.0)
	_expect_equal(store.active().size(), 1, "it fades when it would have")
	store.advance(1.0)
	_expect_equal(store.active(), [], "and not later")
	second = store.raise(&"anger", &"felt", 0.7, 90.0, null, &"box")
	_expect_equal([second.blows, second.answered], [0, false], "a new one is new")


func _a_relief_soothes() -> void:
	var rig = _angry()
	rig.emotions.raise(&"frustration", &"goal_failed", 0.6, 90.0, _entity("palm_1"), &"coconut_palm", &"shake")
	rig.emotions.raise(&"fear", &"felt", 0.6, 90.0, null, &"crab")
	var of := func(emotion: StringName) -> float:
		return rig.emotions.active().filter(func(state): return state.emotion == emotion)[0].intensity()
	_act(rig, "eat", "frond_1", "ate", [], {&"hunger": 0.24})
	_act(rig, "strike", "frond_1", "struck_hard", [], {&"stimulation": 0.5})
	_expect_equal(_anger(rig), [0.8, false], "a bite, or some fun, soothes nothing")
	_act(rig, "eat", "frond_1", "ate", [], {&"hunger": 0.25})
	_expect_equal(_anger(rig), [0.4, false], "a meal takes half, and the rest still wants an answer")
	_expect(is_equal_approx(of.call(&"frustration"), 0.3) and is_equal_approx(of.call(&"fear"), 0.6), "frustration as well, fear not")


func _winning_is_sweeter() -> void:
	var felt: Array = []
	for tries in [0, 1, 3, 5]:
		var rig = _start()
		for index in range(tries):
			_act(rig, "strike", THING, "struck")
		rig.emotions.clear()
		_act(rig, "strike", THING, "split_open", ["split_open"])
		var proud: Array = rig.emotions.active().filter(func(state): return state.emotion == &"pride")
		felt.append(0.0 if proud.is_empty() else proud[0].peak)
	_expect_equal(felt[0], 0.0, "no try, no pride")
	_expect(felt[1] > 0.0 and felt[2] > felt[1] and is_equal_approx(felt[3], felt[2]), "sweeter for each vain try, up to three: %s" % [felt])


func _in_the_running_loop() -> void:
	var ends := {"gave way": 0, "three tries": 0}
	for seed in range(1, 9):
		var rig = _start(seed)
		for index in range(120):
			var before = _state(rig)
			var peak: float = 0.0 if before == null else before.peak
			rig.step()
			var after = _state(rig)
			if before == null or after != before or not after.answered:
				continue
			_expect(after.peak <= peak * 0.5 + 1e-6, "seed %d: half of it is gone" % seed)
			ends["three tries" if after.blows >= 3 else "gave way"] += 1
			break
	print("  how his anger at the coconut ended: %s" % ends)
	_expect(ends["gave way"] > 0, "in the scene it gives way")


func _start(seed := 5):
	var rig = ExperienceRig.new()
	_expect_equal(rig.start(_content, ScenarioLayoutLoader.new().load_dictionary(_hurt).value, seed, _content.get_wilson_profile_definition(&"explorer"), {}), "", "starts")
	_look(rig)
	return rig


func _angry(whom: StringName = &""):
	var rig = _start()
	rig.emotions.clear()
	var kind: StringName = &"green_coconut" if whom == &"" else &"gull"
	rig.emotions.raise(&"anger", &"felt", 0.8, 90.0, _entity(THING if whom == &"" else String(whom)), kind)
	return rig


func _state(rig):
	for state in rig.emotions.active():
		if state.emotion == &"anger" and state.subject != null and [THING, "gull_1"].has(String(state.subject.id.value)):
			return state
	return null


func _anger(rig) -> Array:
	var state = _state(rig)
	return [] if state == null else [snappedf(state.intensity(), 0.0001), state.answered]


func _entity(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


## He did this and it came to that; `seen` are the sudden changes of the target he sees.
func _act(rig, action: String, target: String, outcome: String, seen: Array = [], relief: Dictionary = {}, tried := true, kind: StringName = &"green_coconut", hits_back := false) -> void:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _entity(target))
	var lesson := Lesson.new()
	lesson.action = StringName(action)
	lesson.event_type = DomainId.event_definition(StringName(outcome))
	lesson.execution_id = &"test"
	lesson.tried = tried
	lesson.relief = relief
	var observed: Array = seen.map(func(event): return ObservedEvent.new(
		DomainId.event_definition(StringName(event)), null, &"test", {&"target": _entity(target)}, [&"vision"] as Array[StringName]))
	if hits_back:
		observed.append(ObservedEvent.new(DomainId.event_definition(StringName(outcome)), null, &"back",
			{&"target": RuntimeWorldRef.wilson(), &"source": _entity(target)}, [&"vision"] as Array[StringName]))
	rig.appraisal.appraise(PerceptionResult.new(observed), [{
		"action": StringName(action), "kinds": {&"target": kind}, "bindings": bindings, "outcome": StringName(outcome),
		"relief": relief, "harm": 0.0, "new": false, "times": 1, "failures": 0, "fresh": 1.0, "lesson": lesson,
	}], 0.0)
