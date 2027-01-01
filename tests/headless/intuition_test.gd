extends SceneTree

# Natural intuition (#131): weak hunches held from birth, declared as starting
# knowledge by what is perceived, for everyone or for one profile. They only
# incline him to try; what he lives soon outweighs them.

const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/intuition_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS intuition_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL intuition_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_inclines_him_to_try_without_counting_on_it()
	_desperation_is_unchanged_by_a_weak_hunch()
	_a_disproved_hunch_is_no_solution()
	_being_right_is_a_pleasant_surprise_and_soon_counts()
	_being_wrong_is_soon_dropped()
	_profiles_are_born_with_their_own()
	_rejects_intuitions_that_would_be_counted_on()
	_completed = true


func _inclines_him_to_try_without_counting_on_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	_expect_equal(_known(rig), {"drink act feels:thirst": 0.25, "eat target.colour=red feels:hunger": 0.25}, "weak hunches by feature")
	rig.owners.drives.set_value(&"thirst", 0.8)
	rig.owners.drives.set_value(&"hunger", 0.8)
	_look(rig)
	var offered := _acts(rig)
	_expect_equal(offered["drink fountain_1"].rung, DecisionRules.Rung.SIMILAR, "alike, not familiar")
	_expect_equal(offered["eat shiny_1"].rung, DecisionRules.Rung.SIMILAR, "a red shiny thing seems tasty")
	_expect_equal(offered["eat root_1"].rung, DecisionRules.Rung.NEW, "a brown one says nothing")
	_expect(_term(offered["eat shiny_1"], DecisionRules.Term.BODILY_NEED) > 0.0, "a motive to try")
	_expect_equal(_term(offered["eat root_1"], DecisionRules.Term.BODILY_NEED), 0.0, "none without a hunch")
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored != null:
		_expect_equal(_known(restored), _known(rig), "persisted with the other hunches")


func _desperation_is_unchanged_by_a_weak_hunch() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.drives.set_value(&"thirst", 0.95)
	rig.step()
	var entry = null
	for candidate in rig.router.last_record.entries:
		if candidate.key.contains("fountain_1"):
			entry = candidate
	_expect(entry != null and entry.curiosity_unshrunk, "still desperate: a weak hunch is no familiar solution")


func _a_disproved_hunch_is_no_solution() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	rig.owners.drives.set_value(&"hunger", 0.9)
	_perform(rig, "eat shiny_1")
	rig.owners.drives.set_value(&"thirst", 0.0)
	rig.owners.drives.set_value(&"hunger", 0.95)
	rig.router.last_record = null
	for step in 100:
		rig.step()
		if rig.router.last_record != null and not rig.router.last_record.entries.is_empty():
			break
	var entry = null
	for candidate in rig.router.last_record.entries:
		if candidate.key.contains("root_1"):
			entry = candidate
	_expect(entry != null and entry.curiosity_unshrunk, "having tried the berry in vain, he is still desperate")


func _being_right_is_a_pleasant_surprise_and_soon_counts() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.drives.set_value(&"thirst", 0.9)
	_look(rig)
	_perform(rig, "drink fountain_1")
	_expect(rig.owners.emotions.active().any(func(state): return state.emotion == &"joy"), "better than he counted on")
	_expect(_known(rig)["drink act feels:thirst"] > 0.4, "confirmed: %s" % [_known(rig)])
	rig.owners.drives.set_value(&"thirst", 0.9)
	_expect_equal(_acts(rig)["drink fountain_1"].rung, DecisionRules.Rung.FAMILIAR, "his own try makes it familiar")


func _being_wrong_is_soon_dropped() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.drives.set_value(&"hunger", 0.9)
	_look(rig)
	var before: float = _term(_acts(rig)["eat shiny_1"], DecisionRules.Term.BODILY_NEED)
	var cues: Array = rig.recorder.cues_for(&"eat", _acts(rig)["eat shiny_1"].bindings)
	_perform(rig, "eat shiny_1")
	var chance: float = rig.owners.experience.chance(&"eat", {&"target": &"shiny_berry"}, "feels:hunger", cues)
	_expect(chance < 0.1, "that berry is dropped at once: %s" % chance)
	_expect(_known(rig)["eat target.colour=red feels:hunger"] < 0.25, "and red things are trusted less")
	_expect(_term(_acts(rig)["eat shiny_1"], DecisionRules.Term.BODILY_NEED) < before * 0.5, "he barely counts on it")


func _profiles_are_born_with_their_own() -> void:
	var own := [{"action": "eat", "role": "target", "property": "gloss", "value": "low", "need": "hunger", "confidence": 0.2, "expected_relief": 0.2}]
	var change := func(pack): pack.profiles[0]["knowledge"] = own
	var explorer = _rig(change, "explorer")
	var cautious = _rig(change, "cautious")
	if explorer == null or cautious == null:
		return
	_expect_equal(_known(explorer).get("eat target.gloss=low feels:hunger"), 0.2, "born with his profile's")
	_expect(not _known(cautious).has("eat target.gloss=low feels:hunger"), "not with another's")
	_expect(_known(cautious).has("drink act feels:thirst"), "everyone keeps the common ones")


func _rejects_intuitions_that_would_be_counted_on() -> void:
	var red := {"action": "eat", "role": "target", "property": "colour", "value": "red", "need": "hunger", "confidence": 0.25, "expected_relief": 0.3}
	var glossy := red.merged({"property": "gloss", "value": "high"}, true)
	for change in [
		[red, glossy],
		[red.merged({"property": "taste"}, true)],
		[glossy.merged({"value": "enormous"}, true)],
		[red.merged({"capability": "edible"}, true)],
		[{"action": "eat", "role": "target", "property": "colour", "need": "hunger", "confidence": 0.2, "expected_relief": 0.3}],
	]:
		var pack := _pack()
		pack.scenario.knowledge = change
		var content = ContentPackLoader.new().load_dictionary(pack)
		var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
		_expect(content.ok, "content loads")
		if not layout.ok:
			continue
		var rig = ExperienceRig.new()
		var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
		_expect(not failure.is_empty(), "refused: %s" % [change])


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


func _rig(change_pack: Callable = Callable(), profile: String = "explorer"):
	var pack := _pack()
	if change_pack.is_valid():
		change_pack.call(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(StringName(profile)))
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


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
