extends SceneTree

# Starting knowledge (#131): what Wilson believes a run begins with, declared as
# data by what he perceives about things, and revised by what he lives through.

const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS starting_knowledge_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL starting_knowledge_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_is_held_as_hunches_and_persisted()
	_an_exhausted_wilson_rests()
	_applies_to_what_he_perceives_including_a_new_object()
	_experience_revises_it()
	_nothing_is_learned_from_a_need_he_does_not_feel()
	_rejects_invalid_knowledge()
	_completed = true


func _is_held_as_hunches_and_persisted() -> void:
	var rig = _rig()
	if rig == null:
		return
	_expect_equal(_known(rig), {"drink act feels:thirst": 0.8, "eat act feels:hunger": 0.8, "rest act feels:energy": 0.8}, "believed from the start")
	var blank = _rig(func(pack): pack.scenario.erase("knowledge"))
	_expect(blank != null and _known(blank).is_empty(), "how much he knows is data")
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored != null:
		_expect_equal(_known(restored), _known(rig), "persisted like other hunches")


func _an_exhausted_wilson_rests() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.drives.set_value(&"energy", 1.0)
	_look(rig)
	var offered := _acts(rig)
	_expect(offered.has("rest"), "rest is offered: %s" % [offered.keys()])
	if not offered.has("rest"):
		return
	_expect(_term(offered["rest"], DecisionRules.Term.BODILY_NEED) > 0.0, "he expects it to help before ever feeling it")
	_expect_equal(offered["rest"].rung, DecisionRules.Rung.FAMILIAR, "expected well enough before living it")
	_perform(rig, "rest")
	_expect(rig.owners.drives.value(&"energy") < 0.6, "resting relieved him")
	var entry = rig.owners.experience.entry(&"rest", {})
	_expect(entry != null and entry.relief.has(&"energy"), "and it is now his own experience")
	_expect_equal(_acts(rig)["rest"].rung, DecisionRules.Rung.FAMILIAR, "familiar afterwards")
	_expect(_known(rig)["rest act feels:energy"] > 0.8, "confirmed")


func _applies_to_what_he_perceives_including_a_new_object() -> void:
	# "root" and "pebble_food" are content only: no code names them.
	var rig = _rig(func(pack):
		pack.entities.append({
			"id": "root", "capabilities": ["edible"], "base_properties": {"satiety": 0.2},
			"perceivable": [{"capability": "edible", "how": "look"}],
		})
		# Edible in truth, but nothing shows it.
		pack.entities.append({"id": "plain_thing", "capabilities": ["edible"], "base_properties": {"satiety": 0.2}})
		pack.scenario.placements = pack.scenario.placements.filter(func(p): return p.type in ["spring", "berry_bush"])
		pack.scenario.placements.append({"id": "root_1", "type": "root", "place": "beach"})
		pack.scenario.placements.append({"id": "plain_1", "type": "plain_thing", "place": "beach"})
	)
	if rig == null:
		return
	rig.owners.drives.set_value(&"hunger", 0.9)
	rig.owners.drives.set_value(&"thirst", 0.9)
	_look(rig)
	var offered := _acts(rig)
	for act in ["eat root_1", "eat bush_1", "drink spring_1"]:
		_expect(offered.has(act) and _term(offered[act], DecisionRules.Term.BODILY_NEED) > 0.0, "expects relief: %s %s" % [act, offered.keys()])
	_expect(not offered.has("eat plain_1"), "what he cannot perceive is not known of it")
	for act in offered:
		if not act.begins_with("eat") and not act.begins_with("drink"):
			_expect_equal(_term(offered[act], DecisionRules.Term.BODILY_NEED), 0.0, "nothing else is known: %s" % act)


func _experience_revises_it() -> void:
	# This water does nothing for thirst.
	var rig = _rig(func(pack):
		pack.need_reliefs = pack.need_reliefs.filter(func(relief): return relief.need != "thirst")
	)
	if rig == null:
		return
	rig.owners.drives.set_value(&"thirst", 0.9)
	_look(rig)
	var before: float = _term(_acts(rig)["drink spring_1"], DecisionRules.Term.BODILY_NEED)
	var cues: Array = rig.recorder.cues_for(&"drink", _acts(rig)["drink spring_1"].bindings)
	_perform(rig, "drink spring_1")
	var once: float = rig.owners.experience.predict(&"drink", "feels:thirst", cues)
	_expect_near(once, 0.56, "one miss shakes what he believed by the learning rate, shared by what was there")
	_expect_near(rig.owners.experience.chance(&"drink", {&"target": &"spring"}, "feels:thirst", cues), 0.28, "and that water drops at once")
	_perform(rig, "drink spring_1")
	_expect(rig.owners.experience.predict(&"drink", "feels:thirst", cues) < once, "and more so again")
	var after: float = _term(_acts(rig)["drink spring_1"], DecisionRules.Term.BODILY_NEED)
	_expect(after < before * 0.5, "he counts on it much less: %s -> %s" % [before, after])
	_expect_equal(_known(rig)["eat act feels:hunger"], 0.8, "other knowledge is untouched")


func _nothing_is_learned_from_a_need_he_does_not_feel() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.drives.set_value(&"thirst", 0.0)
	_look(rig)
	_perform(rig, "drink spring_1")
	_expect_equal(_known(rig)["drink act feels:thirst"], 0.8, "not thirsty, nothing to judge by")


func _rejects_invalid_knowledge() -> void:
	var good := {"action": "eat", "role": "target", "capability": "edible", "need": "hunger", "confidence": 0.8, "expected_relief": 0.3}
	for change in [
		{"confidence": 1.5}, {"expected_relief": 0.0}, {"capability": "tasty"}, {"role": "tool"},
		{"need": "fame"}, {"action": "fly"}, {"extra": true},
	]:
		var record := good.duplicate()
		record.merge(change, true)
		var pack := _pack()
		pack.scenario.knowledge = [record]
		var content = ContentPackLoader.new().load_dictionary(pack)
		var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
		_expect(content.ok, "content loads")
		if not layout.ok:
			continue
		var rig = ExperienceRig.new()
		var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
		_expect(not failure.is_empty(), "refused: %s" % change)


## "action cue effect" -> weight.
func _known(rig) -> Dictionary:
	var found := {}
	for line in rig.owners.experience.hunches():
		for cue in line.weights:
			found["%s %s %s" % [line.action, cue, line.effect]] = line.weights[cue]
	return found


func _pack() -> Dictionary:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	return pack


func _rig(change_pack: Callable = Callable()):
	var pack := _pack()
	if change_pack.is_valid():
		change_pack.call(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


## Commits the act and runs it to its end.
func _perform(rig, act: String) -> void:
	var offered := _acts(rig)
	_expect(offered.has(act), "%s is offered: %s" % [act, offered.keys()])
	if not offered.has(act):
		return
	rig.commit.apply(DecisionSelectionResult.new(offered[act], &"test"), &"step")
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(40):
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment:
			return
		rig.clock = 1
		rig.step()
	_failures.append("activity stalled: %s" % act)


func _term(candidate, term: int) -> float:
	var total := 0.0
	for reason in candidate.reasons:
		if reason.term == term:
			total += reason.value
	return total


func _expect_near(actual: float, expected: float, label: String) -> void:
	_expect(absf(actual - expected) < 0.0015, "%s | expected=%s actual=%s" % [label, expected, actual])


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
