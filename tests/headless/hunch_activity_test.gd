extends SceneTree

# Hunches (DOMAIN_MODEL.md §15) through the real services of the ledger slice:
# what a try teaches, what it reaches, and that names and reloads change nothing.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS hunch_activity_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL hunch_activity_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_outlives_the_only_thing_it_came_from()
	_reaches_an_untried_thing_and_drops_what_does_not_work()
	_the_lesson_says_what_surprised_him()
	_survives_a_save_in_the_middle()
	_is_the_same_whatever_things_are_called()
	_completed = true


func _outlives_the_only_thing_it_came_from() -> void:
	# The only coconut becomes something else; a gourd is content only.
	var rig = _rig(func(pack):
		_add_thing(pack, "gourd", ["receives_impact"], {}, ["receives_impact"])
		_sure_blows(pack)
		# Few things around, so no cap decides what is offered.
		pack.scenario.placements = pack.scenario.placements.filter(func(p): return p.type in ["coconut", "gourd", "stone"])
	)
	if rig == null:
		return
	_look(rig)
	_perform(rig, "strike coconut_1 stone_1")
	_look(rig)
	var offered := _acts(rig)
	_expect(not offered.has("strike coconut_1 stone_1"), "the only coconut is a coconut no more")
	_expect(offered.has("strike gourd_1 stone_1"), "the gourd can be struck: %s" % [offered.keys()])
	if offered.has("strike gourd_1 stone_1"):
		_expect_equal(offered["strike gourd_1 stone_1"].rung, DecisionRules.Rung.SIMILAR, "what he learned still reaches it")


## "mallet" and "pumice" are content only: no code names them. He has struck with
## neither; one is hard like the stone, one only shares its colour.
func _reaches_an_untried_thing_and_drops_what_does_not_work() -> void:
	var rig = _rig(func(pack):
		_tools(pack)
		_sure_blows(pack)
	)
	if rig == null:
		return
	_look(rig)
	_perform(rig, "strike coconut_1 stone_1")
	_look(rig)
	var offered := _acts(rig)
	var mallet := "strike coconut_2 mallet_1"
	var pumice := "strike coconut_2 pumice_1"
	_expect(offered.has(mallet) and offered.has(pumice), "both can be tried: %s" % [offered.keys()])
	if not offered.has(mallet) or not offered.has(pumice):
		return
	_expect_equal(offered[mallet].rung, DecisionRules.Rung.SIMILAR, "never tried, but alike")
	_expect_equal(offered[pumice].rung, DecisionRules.Rung.SIMILAR, "he cannot tell yet what matters")
	var before_pumice := _hunch(rig, pumice)
	var before_mallet := _hunch(rig, mallet)
	_expect(before_mallet >= before_pumice and before_pumice > 0.0, "%s %s" % [before_mallet, before_pumice])
	for attempt in range(3):
		_perform(rig, pumice)
	_expect(_hunch(rig, pumice) < before_pumice * 0.5, "the wrong hunch dies: %s -> %s" % [before_pumice, _hunch(rig, pumice)])
	_expect(_hunch(rig, mallet) > _hunch(rig, pumice), "hardness keeps its share")


func _the_lesson_says_what_surprised_him() -> void:
	var rig = _rig(func(pack):
		_tools(pack)
		_sure_blows(pack)
	)
	if rig == null:
		return
	_look(rig)
	_perform(rig, "strike coconut_1 stone_1")
	var lesson = _lesson(rig, &"strike")
	_expect(lesson != null, "the try left a lesson")
	if lesson == null:
		return
	_expect_equal(lesson.origin, &"own", "his own")
	_expect_equal(lesson.credibility, 1.0, "fully credible")
	_expect(lesson.new_outcome, "new to him")
	_expect(lesson.cues.has("act") and lesson.cues.has("tool.hardness=high") and lesson.cues.has("tool.colour=grey"), "cues from what he perceived: %s" % [lesson.cues])
	_expect(not lesson.cues.has("tool.impact_surface"), "what the act requires explains nothing")
	var gives: Array = lesson.effects.filter(func(effect): return effect.effect == "gives:drinkable")
	_expect(gives.size() == 1 and gives[0].occurred and gives[0].expected == 0.0 and gives[0].surprise == 1.0, "the coconut showed something new: %s" % [lesson.effects])
	_perform(rig, "strike coconut_2 pumice_1")
	var missed = _lesson(rig, &"strike")
	var expected: Array = missed.effects.filter(func(effect): return effect.effect == "gives:drinkable")
	_expect(expected.size() == 1 and not expected[0].occurred and expected[0].surprise < 0.0, "expected and it did not come: %s" % [missed.effects])


func _survives_a_save_in_the_middle() -> void:
	var rig = _rig(func(pack):
		_tools(pack)
		_sure_blows(pack)
	)
	if rig == null:
		return
	_look(rig)
	_perform(rig, "strike coconut_1 stone_1")
	_look(rig)
	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_expect_equal(JSON.stringify(restored.owners.experience.to_record()), JSON.stringify(rig.owners.experience.to_record()), "cases and hunches are persisted")
	_expect_equal(_picture(restored, {}), _picture(rig, {}), "and offer the same")
	_perform(rig, "strike coconut_2 pumice_1")
	_perform(restored, "strike coconut_2 pumice_1")
	_expect_equal(_picture(restored, {}), _picture(rig, {}), "and learn the same afterwards")


## Every authored thing, action and event gets another name, in the same order.
func _is_the_same_whatever_things_are_called() -> void:
	var histories: Array = []
	for prefix in ["", "q_"]:
		var renames := {}
		var rig = _rig(func(pack):
			_tools(pack)
			_sure_blows(pack)
		, prefix, renames)
		if rig == null:
			return
		_look(rig)
		var history: Array = [_picture_at_rest(rig, renames)]
		for act in ["strike coconut_1 stone_1", "strike coconut_2 pumice_1", "drink spring_1", "eat bush_1"]:
			var words: Array = Array(act.split(" ")).map(func(word): return prefix + word)
			if words[0] in [prefix + "drink", prefix + "eat"]:
				rig.owners.drives.set_value(&"thirst", 0.9)
				rig.owners.drives.set_value(&"hunger", 0.9)
			_look(rig)
			_perform(rig, " ".join(words))
			history.append(_picture_at_rest(rig, renames))
		history.append(_learned(rig, renames))
		histories.append(history)
	for index in range(histories[0].size()):
		var same: bool = histories[1][index] == histories[0][index]
		var at := 0
		while not same and at < histories[0][index].length() and histories[0][index][at] == histories[1][index].substr(at, 1):
			at += 1
		_expect(same, "renamed content, step %d: %s | %s" % [index, histories[0][index].substr(at - 120, 240), histories[1][index].substr(at - 120, 240)])


## What learning holds, without the clock: draws are keyed by ids, so a renamed
## run may spend a step more or less on an expressive beat.
func _learned(rig, renames: Dictionary) -> String:
	var record: Dictionary = rig.owners.experience.to_record()
	record.erase("since_new")
	for held in record.entries:
		for timed in ["first_age", "last_age", "repetition"]:
			held.erase(timed)
	for line in record.hunches:
		line.erase("age")
	return JSON.stringify(JSON.parse_string(_unnamed(JSON.stringify(_rounded(record)), renames)))


func _rounded(value: Variant) -> Variant:
	if value is float:
		return snappedf(value, 0.01)
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _rounded(value[key])
		return result
	if value is Array:
		return value.map(func(item): return _rounded(item))
	return value


## The offered acts with the same needs every time.
func _picture_at_rest(rig, renames: Dictionary) -> String:
	rig.owners.drives.end_relief()
	for need_id in rig.owners.drives.need_ids():
		rig.owners.drives.set_value(need_id, 0.8)
	return _picture(rig, renames)


func _tools(pack: Dictionary) -> void:
	_add_thing(pack, "mallet", ["graspable", "impact_surface"], {"hardness": 0.8, "colour": "brown"}, ["graspable", "impact_surface", "hardness", "colour"])
	_add_thing(pack, "pumice", ["graspable", "impact_surface"], {"hardness": 0.2, "colour": "grey"}, ["graspable", "impact_surface", "hardness", "colour"])
	pack.scenario.placements.append({"id": "coconut_2", "type": "coconut", "place": "beach"})


## The offered acts with their rung and worth terms, in original names.
func _picture(rig, renames: Dictionary) -> String:
	var lines: Array = []
	var offered := _acts(rig)
	for act in offered:
		var reasons: Array = offered[act].reasons.map(func(reason): return "%d:%.2f:%s" % [reason.term, reason.value, reason.key])
		reasons.sort()
		lines.append("%s %d %s" % [act, offered[act].rung, " ".join(reasons)])
	lines.sort()
	return _unnamed("\n".join(lines), renames)


func _unnamed(text: String, renames: Dictionary) -> String:
	for renamed in renames:
		text = text.replace(renamed, renames[renamed])
	return text


## The hunch behind an offered strike: how likely it seems to open into a drink.
func _hunch(rig, act: String) -> float:
	var candidate = _acts(rig)[act]
	var cues = rig.recorder.cues_for(candidate.intention_id.value, candidate.bindings)
	return rig.owners.experience.predict(candidate.intention_id.value, "gives:drinkable", cues)


func _lesson(rig, action: StringName):
	return null if rig.last_lesson == null or rig.last_lesson.action != action else rig.last_lesson


## A thing only content names, placed on the beach.
func _add_thing(pack: Dictionary, kind: String, capabilities: Array, properties: Dictionary, perceived: Array) -> void:
	pack.entities.append({
		"id": kind, "capabilities": capabilities, "base_properties": properties,
		"perceivable": perceived.map(func(name): return {("property" if properties.has(name) else "capability"): name, "how": "look"}),
	})
	pack.scenario.placements.append({"id": kind + "_1", "type": kind, "place": "beach"})


## Striking with a hard enough tool always opens.
func _sure_blows(pack: Dictionary) -> void:
	for resolution in pack.resolutions:
		if resolution.id == "strike_default":
			resolution.outcomes[0].erase("odds")


## `prefix` renames every authored id and symbol; `renames` collects new -> old.
func _rig(change_pack: Callable = Callable(), prefix := "", renames := {}):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	if change_pack.is_valid():
		change_pack.call(pack)
	if not prefix.is_empty():
		pack = _renamed(pack, prefix, renames)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


## Ids of things, placements, actions, resolutions, events, authored properties
## and colour values. Needs, capabilities and roles are vocabulary of the engine.
func _renamed(pack: Dictionary, prefix: String, renames: Dictionary) -> Dictionary:
	var names := {}
	for section in ["entities", "actions", "resolutions", "events", "transformations", "properties"]:
		for record in pack[section]:
			names[record.id] = prefix + record.id
	for record in pack.scenario.placements:
		names[record.id] = prefix + record.id
	for record in pack.entities:
		if record.get("base_properties", {}).has("colour"):
			names[record.base_properties.colour] = prefix + record.base_properties.colour
	var renamed = _walk(pack, names)
	renamed.profiles = pack.profiles
	for original in names:
		renames[names[original]] = original
	return renamed


func _walk(value: Variant, names: Dictionary) -> Variant:
	if value is Dictionary:
		var result := {}
		for key in value:
			result[names.get(key, key)] = _walk(value[key], names)
		return result
	if value is Array:
		return value.map(func(item): return _walk(item, names))
	if value is String:
		return names.get(value, value)
	return value


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


## A decision counter of the test's own, to walk the whole rotation of the caps.
class Turn:
	extends RefCounted
	var decision_number := 0


## Turns that cover every rotation of the caps: no list here is longer than
## TURNS x MAX_BINDINGS_PER_ACTION.
const TURNS := 2


## Offered acts by "action target tool", over every turn of the caps, so which
## things they skip this time does not matter here.
func _acts(rig) -> Dictionary:
	var found := {}
	var turn := Turn.new()
	var source = ExperienceCandidateSource.new(
		rig.owners.beliefs, rig.owners.experience, rig.owners.drives, rig.content,
		rig.source._self_state, turn, rig.owners.traits.curiosity, rig.owners.traits.risk_tolerance
	)
	var candidates: Array = []
	for number in range(TURNS):
		turn.decision_number = number
		candidates.append_array(source.generate())
	for candidate in candidates:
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
		for learned in rig.recorder.last_recorded:
			rig.last_lesson = learned.lesson
	_failures.append("activity stalled: %s" % act)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
