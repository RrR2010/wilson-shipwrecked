extends SceneTree

# Two decision rules (DOMAIN_OPERATIONS.md §13, #131): an act his knowledge or
# hunch already predicts well is familiar, and with a pressing need he has no
# familiar solution for, focus does not shrink the curiosity of a safe option.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const STRIKE := "strike coconut_1 stone_1"
const DRINK := "drink spring_1"
const SEEDS := 40

var _failures: Array[String] = []
var _completed := false
## Loading the pack is the slow part: each variant is loaded once.
var _packs := {}


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS known_and_desperate_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL known_and_desperate_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_what_he_predicts_well_is_familiar()
	_a_cautious_wilson_uses_the_spring_he_never_drank_from()
	_desperation_makes_him_try_something()
	_never_what_he_thinks_dangerous()
	_no_desperation_with_a_familiar_solution()
	_completed = true


## Starting knowledge at 0.8 is familiar; a weak hunch stays alike.
func _what_he_predicts_well_is_familiar() -> void:
	for pair in [[0.8, DecisionRules.Rung.FAMILIAR], [0.5, DecisionRules.Rung.FAMILIAR], [0.49, DecisionRules.Rung.SIMILAR]]:
		var rig = _rig(["spring_1"], "explorer", 5, {&"thirst": 0.8}, {}, pair[0])
		if rig == null:
			return
		_look(rig)
		_expect_equal(_acts(rig)[DRINK].rung, pair[1], "rung at confidence %s" % pair[0])
	var harmful = _rig(["spring_1"], "explorer", 5, {&"thirst": 0.8}, {}, 0.0)
	harmful.owners.experience.seed_hunch(&"drink", "hurts", "act", 0.9, 0.3)
	_look(harmful)
	_expect_equal(_acts(harmful)[DRINK].rung, DecisionRules.Rung.NEW, "expecting harm makes nothing familiar")


func _a_cautious_wilson_uses_the_spring_he_never_drank_from() -> void:
	var learned := _drink_from_an_opened_coconut()
	var drinks := 0
	for run_seed in range(1, SEEDS + 1):
		var rig = _rig(["coconut_1", "stone_1", "spring_1", "coconut_2"], "cautious", run_seed, {&"thirst": 0.8}, learned)
		if rig == null:
			return
		rig.step()
		var winner = rig.router.last_record.winner
		if winner != null and _name(winner) == DRINK:
			drinks += 1
		if run_seed == 1:
			_trace("cautious, drank from a coconut, thirst 0.8", rig)
	print("cautious drinks from the spring in %d/%d seeds" % [drinks, SEEDS])
	# Opening a coconut is a plan for the same thirst, and there are two of them.
	_expect(drinks >= 24, "the spring is what he takes: %d/%d" % [drinks, SEEDS])


func _desperation_makes_him_try_something() -> void:
	for profile in ["explorer", "cautious"]:
		var idle := 0
		for run_seed in range(1, SEEDS + 1):
			var rig = _rig(["coconut_1", "stone_1"], profile, run_seed, {&"thirst": 0.95}, {}, 0.0)
			if rig == null:
				return
			rig.step()
			var winner = rig.router.last_record.winner
			if winner == null or winner.is_idle():
				idle += 1
			if run_seed == 1:
				_trace("%s, no knowledge, thirst 0.95" % profile, rig)
		print("%s idles in %d/%d seeds" % [profile, idle, SEEDS])
		# Idling stays one choice of the draw; it is no longer the only one.
		_expect(idle < SEEDS / 2, "%s mostly tries something: idle in %d/%d" % [profile, idle, SEEDS])


## A suspected harm keeps the old worth: desperation raises no dangerous option.
func _never_what_he_thinks_dangerous() -> void:
	var rig = _rig(["coconut_1", "stone_1"], "cautious", 5, {&"thirst": 0.95}, {}, 0.0)
	if rig == null:
		return
	rig.owners.experience.seed_hunch(&"strike", "hurts", "act", 0.1, 0.3)
	rig.step()
	var entry = rig.router.last_record.entry(_acts(rig)[STRIKE].stable_key())
	_expect(entry.terms.get(DecisionRules.Term.DANGER, 0.0) > 0.0, "he sees some danger in it")
	_expect_near(entry.worth, DecisionRules.worth(entry.terms, entry.weights), "still shrunk by focus")
	var winner = rig.router.last_record.winner
	_expect(winner == null or _name(winner) != STRIKE, "and does not try it")


func _no_desperation_with_a_familiar_solution() -> void:
	# A solution he trusts, though never used; then one he has lived.
	var cases := {
		"trusted": _rig(["coconut_1", "stone_1", "spring_1"], "explorer", 5, {&"thirst": 0.95}),
		"lived": _rig(["coconut_1", "stone_1", "spring_1"], "explorer", 5, {&"thirst": 0.95}, _drink_from_an_opened_coconut()),
		# Hunger presses less than the thirst he can solve: it is not what occupies him.
		"lesser need": _rig(["coconut_1", "stone_1", "spring_1"], "explorer", 5, {&"thirst": 0.95, &"hunger": 0.6}),
	}
	for label in cases:
		var rig = cases[label]
		if rig == null:
			return
		rig.step()
		var record = rig.router.last_record
		for entry in record.entries:
			if entry.candidate.is_idle():
				continue
			_expect_near(entry.worth, DecisionRules.worth(entry.terms, entry.weights) - entry.just_left_penalty,
					"%s: focus shrinks curiosity of %s" % [label, entry.key])


## What he knows after opening a coconut and drinking from it, thirsty.
func _drink_from_an_opened_coconut() -> Dictionary:
	var rig = _rig(["coconut_1", "stone_1"], "cautious", 5, {&"thirst": 0.8})
	_look(rig)
	_perform(rig, STRIKE)
	_look(rig)
	_perform(rig, "drink coconut_1")
	return rig.owners.experience.to_record()


func _trace(label: String, rig) -> void:
	var record = rig.router.last_record
	var winner = "idle" if record.winner == null else _name(record.winner)
	print("--- %s: reach %.3f focus %.3f -> %s" % [label, record.mind.reach, record.mind.focus, winner])
	var names := {}
	for candidate in rig.offers(rig.source.generate()):
		names[candidate.stable_key()] = _name(candidate)
	for entry in record.entries:
		print("    %-24s %-8s worth %.3f %s" % [
			names.get(entry.key, "idle"), DecisionRules.RUNG_NAMES[entry.rung], entry.worth, entry.exclusion,
		])


## A run with only these things on the beach. `learned` is a ledger record given
## as a bootstrap input; `confidence` replaces the starting knowledge about
## drinking and, at 0, removes all of it.
func _rig(things: Array, profile: String, run_seed: int, needs: Dictionary, learned: Dictionary = {}, confidence: float = -1.0):
	var key := "%s|%s" % [things, confidence]
	if not _packs.has(key):
		_packs[key] = _load(things, confidence)
	if _packs[key].is_empty():
		return null
	var content = _packs[key][0]
	var layout = ScenarioLayoutLoader.new().load_dictionary(_packs[key][1])
	if not learned.is_empty():
		layout.value.simulation.experience = learned.duplicate(true)
	var drives := {&"hunger": 0.0, &"thirst": 0.0, &"stimulation": 0.0, &"energy": 0.0}
	drives.merge(needs, true)
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content, layout.value, run_seed, content.get_wilson_profile_definition(StringName(profile)), drives)
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


## [content, pack], or empty when the pack does not load.
func _load(things: Array, confidence: float) -> Array:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	for resolution in pack.resolutions:
		if resolution.id == "strike_default":
			resolution.outcomes[0].erase("odds")
	if confidence == 0.0:
		pack.scenario.erase("knowledge")
	elif confidence > 0.0:
		pack.scenario.knowledge[1]["confidence"] = confidence
	if things.has("coconut_2"):
		pack.scenario.placements.append({"id": "coconut_2", "type": "coconut", "place": "beach"})
	pack.scenario.placements = pack.scenario.placements.filter(func(p): return things.has(p.id))
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	return [content.value, pack] if content.ok and layout.ok else []


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _name(candidate) -> String:
	var words: Array = [String(candidate.intention_id.value)]
	for role in [&"target", &"tool"]:
		if candidate.bindings.has(role):
			words.append(String(candidate.bindings.get_subject(role).id.value))
	return " ".join(words)


func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		found[_name(candidate)] = candidate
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


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_near(actual: float, expected: float, label: String) -> void:
	_expect(absf(actual - expected) < 0.0015, "%s | expected=%.3f actual=%.3f" % [label, expected, actual])


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
