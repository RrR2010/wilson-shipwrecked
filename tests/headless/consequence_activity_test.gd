extends SceneTree

# One step of consequence (DOMAIN_MODEL.md §15): what an act may make a thing
# show is worth what that would do for a need now. Real services of the ledger
# slice; the knowledge is learned once and given to later runs by bootstrap.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const STRIKE := "strike coconut_1 stone_1"
const DRINK := "drink spring_1"

var _failures: Array[String] = []
var _completed := false
var _learned: Dictionary = {}


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS consequence_activity_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL consequence_activity_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_learned = _open_one_coconut()
	_thirst_is_a_motive_to_strike()
	_no_motive_without_knowledge_need_or_lack()
	_a_known_direct_solution_is_worth_more()
	_a_thirsty_wilson_goes_for_the_coconut()
	_what_a_thing_no_longer_shows_is_not_believed()
	_completed = true


## One sure blow with the only coconut: the hunch a later run starts with.
func _open_one_coconut() -> Dictionary:
	var rig = _rig(["coconut_1", "stone_1"])
	if rig == null:
		return {}
	_look(rig)
	_perform(rig, STRIKE)
	return rig.owners.experience.to_record()


## Thirst 0.8: pressure 0.581 x share 0.857 x chance drinking works 0.8 = 0.399;
## x chance the blow gives a drink 0.65 x 0.8 = 0.207.
func _thirst_is_a_motive_to_strike() -> void:
	var rig = _rig(["coconut_1", "stone_1"], _learned, {&"thirst": 0.8})
	if rig == null:
		return
	_look(rig)
	# Looking took a moment; the numbers below are for exactly 0.8.
	rig.owners.drives.set_value(&"thirst", 0.8)
	var reason = _reason(rig, STRIKE, &"thirst")
	_expect(reason != null, "thirst is a motive to strike")
	if reason == null:
		return
	_expect_near(reason.value, 0.207, "the worth of the step")
	_expect_equal(reason.source, &"consequence", "told apart from a direct relief")
	_expect_equal(reason.detail.get("gives"), "drinkable", "what he expects it to show")
	_expect_equal(reason.detail.get("via"), "drink", "what that would be good for")
	_expect_near(reason.detail.get("gives_chance", 0.0), 0.65, "chance the blow gives it")
	_expect_near(reason.detail.get("value", 0.0), 0.399, "worth of having it now")
	_expect(_reason(rig, STRIKE, &"hunger") == null, "no hunger, no motive of hunger")
	_expect(_reason(rig, STRIKE, &"stimulation") == null or _reason(rig, STRIKE, &"stimulation").source != &"consequence",
			"boredom takes no indirect motive")
	rig.owners.drives.set_value(&"hunger", 0.8)
	var hungry = _reason(rig, STRIKE, &"hunger")
	_expect(hungry != null and hungry.detail.get("via") == "eat", "the pulp answers hunger")


func _no_motive_without_knowledge_need_or_lack() -> void:
	var ignorant = _rig(["coconut_1", "stone_1"], {}, {&"thirst": 0.95})
	if ignorant == null:
		return
	_look(ignorant)
	_expect(_reason(ignorant, STRIKE, &"thirst") == null, "never seen it give a drink")

	var sated = _rig(["coconut_1", "stone_1"], _learned, {&"thirst": 0.3})
	_look(sated)
	_expect(_reason(sated, STRIKE, &"thirst") == null, "not thirsty")

	# A gourd only content names: it can be struck and already shows a drink.
	var full = _rig(["gourd_1", "stone_1"], _learned, {&"thirst": 0.8}, func(pack):
		pack.entities.append({
			"id": "gourd", "capabilities": ["receives_impact", "drinkable"], "base_properties": {"hydration_relief": 0.3},
			"perceivable": [{"capability": "receives_impact", "how": "look"}, {"capability": "drinkable", "how": "look"}],
		})
		pack.scenario.placements.append({"id": "gourd_1", "type": "gourd", "place": "beach"})
	)
	_look(full)
	var strike := "strike gourd_1 stone_1"
	_expect(_acts(full).has(strike), "the gourd can be struck: %s" % [_acts(full).keys()])
	_expect(_reason(full, strike, &"thirst") == null, "it shows the drink already")


func _a_known_direct_solution_is_worth_more() -> void:
	for thirst in [0.6, 0.8, 0.95]:
		var rig = _rig(["coconut_1", "stone_1", "spring_1"], _learned, {&"thirst": thirst})
		if rig == null:
			return
		rig.step()
		var offered := _acts(rig)
		_expect(offered.has(DRINK) and offered.has(STRIKE), "both are offered: %s" % [offered.keys()])
		if not offered.has(DRINK) or not offered.has(STRIKE):
			return
		var drink = rig.router.last_record.entry(offered[DRINK].stable_key())
		var strike = rig.router.last_record.entry(offered[STRIKE].stable_key())
		_expect(drink.worth > strike.worth, "at %.2f the spring is worth more: %.3f against %.3f" % [thirst, drink.worth, strike.worth])


## No water around: the blow is what thirst picks, fetching the stone first.
func _a_thirsty_wilson_goes_for_the_coconut() -> void:
	var rig = _rig(["coconut_1", "stone_1"], _learned, {&"thirst": 0.95})
	if rig == null:
		return
	rig.step()
	var record = rig.router.last_record
	_expect(record != null and record.winner != null, "he decided")
	if record == null or record.winner == null:
		return
	_expect_equal(String(record.winner.intention_id.value), "strike", "thirst picks the coconut")
	_expect(record.leading_terms(record.winner.stable_key(), 1).has("bodily_need"), "and thirst is why")


func _what_a_thing_no_longer_shows_is_not_believed() -> void:
	var rig = _rig(["coconut_1", "stone_1", "coconut_2"], {}, {}, func(pack):
		for entity in pack.entities:
			if entity.id == "coconut":
				entity.base_properties["hardness"] = 0.4
				entity.perceivable.append({"property": "hardness", "how": "look"})
	)
	if rig == null:
		return
	_look(rig)
	var opened = _subject(rig, "coconut_1")
	_expect(opened != null and rig.believed().features_of(opened).has(&"colour"), "he sees its colour")
	if opened == null:
		return
	_perform(rig, STRIKE)
	_look(rig)
	var features: Dictionary = rig.believed().features_of(opened)
	_expect(not features.has(&"colour") and not features.has(&"hardness"), "a half shows neither: %s" % [features])
	_expect(rig.believed().property_value(opened, &"colour") == null, "unknown, not false")
	var cues: Array = rig.recorder.cues_for(&"drink", _acts(rig)["drink coconut_1"].bindings)
	_expect(not cues.any(func(cue): return cue.begins_with("target.colour") or cue.begins_with("target.hardness")),
			"and they are cues no more: %s" % [cues])
	var restored = rig.restored_copy()
	_expect(restored != null and restored.believed().features_of(_subject(restored, "coconut_1")) == features, "a load keeps them withdrawn")
	_expect(rig.believed().features_of(_subject(rig, "coconut_2")).has(&"colour"), "the whole one keeps its own")


## A run with only these things on the beach; `learned` is a ledger record given
## as a bootstrap input, `needs` the starting values (others at rest).
func _rig(things: Array, learned: Dictionary = {}, needs: Dictionary = {}, change_pack: Callable = Callable()):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	for resolution in pack.resolutions:
		if resolution.id == "strike_default":
			resolution.outcomes[0].erase("odds")
	for extra in ["coconut_2"]:
		if things.has(extra):
			pack.scenario.placements.append({"id": extra, "type": "coconut", "place": "beach"})
	if change_pack.is_valid():
		change_pack.call(pack)
	pack.scenario.placements = pack.scenario.placements.filter(func(p): return things.has(p.id))
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	layout.value.simulation.experience = learned.duplicate(true)
	var drives := {&"hunger": 0.0, &"thirst": 0.0, &"stimulation": 0.0, &"energy": 0.0}
	drives.merge(needs, true)
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"), drives)
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


## Offered acts by "action target tool". Too few things here for the caps to matter.
func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.source.generate():
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


## The strongest reason of this need that the act carries, or null.
func _reason(rig, act: String, need: StringName):
	var offered := _acts(rig)
	if not offered.has(act):
		return null
	var best = null
	for reason in offered[act].reasons:
		if reason.key == need and (best == null or reason.value > best.value):
			best = reason
	return best


func _subject(rig, id: String):
	for subject in rig.believed().known_subjects():
		if String(subject.id.value) == id:
			return subject
	return null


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


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_near(actual: float, expected: float, label: String) -> void:
	if absf(actual - expected) > 0.001:
		_failures.append("%s | expected=%.3f actual=%.3f" % [label, expected, actual])


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
