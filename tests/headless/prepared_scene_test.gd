extends "res://tests/headless/support/emotion_case.gd"

## A prepared scene in data: how he is, the work he began, what he believes and feels.
## It enters through the ordinary bootstrap, each variant changes one thing, and a
## saved one comes back the same.

const SCENE := "res://content/scenarios/coconut_scene.json"
const Ledger = preload("res://src/domain/cognition/experience_ledger.gd")
const ProjectUnlock = preload("res://src/domain/projects/project_unlock.gd")


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_the_scene(pack)
	_the_variants(pack)
	_wrong_data_is_refused(pack)
	_completed = true


func _the_scene(pack: Dictionary) -> void:
	var rig = _rig_from(pack)
	if rig == null:
		return
	var drives = rig.owners.drives
	_expect_equal([drives.value(&"hunger"), drives.value(&"thirst")], [0.5, 0.3], "his needs are the scene's")
	_look(rig)
	var ledger = rig.owners.experience
	for known in [[&"drive_in", &"driven_in"], [&"spread", &"spread_out"], [&"lash", &"lashed_on"]]:
		_expect(ProjectUnlock.knows(ledger, known[0], known[1]), "he knows how to %s" % known[0])
	_expect(ledger.predict(&"strike", Ledger.GIVES + "edible", ["act"]) > 0.5, "he believes a blow gives food")
	var known: Array = rig.believed().known_subjects().map(func(subject): return String(subject.id.value))
	for id in ["palm_1", "hanging_1", "hanging_2", "stone_1", "frond_1", "wreck_1"]:
		_expect(known.has(id), "he has seen %s: %s" % [id, known])
	_expect_equal(rig.owners.projects.instances().size(), 1, "one work is begun")
	var offers: Array = rig.project_source.generate()
	_expect(offers.any(func(offer): return offer.bindings.role_names().any(func(role): return String(offer.bindings.get_subject(role).id.value) == "frond_1")),
			"the roof is what the hut asks for: %s" % [offers.map(func(offer): return offer.stable_key())])
	_same_after_restore(rig, "the scene")
	_expect_equal(_rig_from(pack, 5, {&"hunger": 0.9}).owners.drives.value(&"hunger"), 0.9, "a need given at the start replaces the scene's")


func _the_variants(pack: Dictionary) -> void:
	for variant in pack.scenario.variants:
		var changed = ScenarioLayoutLoader.varied(pack, variant)
		_expect(changed != null, "%s applies" % variant)
		var rig = _rig_from(changed)
		if rig == null:
			return
		_look(rig)
		_same_after_restore(rig, variant)
		if variant == "hurt":
			_expect(rig.owners.emotions.active().any(func(state): return state.emotion == &"anger" and state.subject.id.value == &"coconut_1"), "he is angry with it")
		if variant == "no_stone":
			_expect(not rig.believed().known_subjects().any(func(subject): return subject.id.value == &"stone_1"), "there is no stone")
	_expect_equal(pack.scenario.needs.hunger, 0.5, "the scene itself is unchanged")
	_expect(ScenarioLayoutLoader.varied(pack, "nowhere") == null, "an unknown variant is refused")


func _same_after_restore(rig, label: String) -> void:
	var copy = rig.restored_copy()
	_expect(copy != null, "%s restores" % label)
	if copy == null:
		return
	_expect_equal(copy.save_text(), rig.save_text(), "%s is the same after restore" % label)
	for index in range(20):
		rig.step()
		copy.step()
	_expect_equal(copy.save_text(), rig.save_text(), "%s goes on the same" % label)


func _wrong_data_is_refused(pack: Dictionary) -> void:
	var wrong := {
		"a need above one": {"needs": {"hunger": 1.5}},
		"a work on nothing": {"works": [{"project": "rain_shelter", "site": "nowhere", "parts": {}}]},
		"an emotion about nothing": {"emotions": [{"emotion": "anger", "appraisal": "felt", "intensity": 0.5, "fade_seconds": 90, "about": "nowhere"}]},
		"a gift with a need": {"knowledge": [{"action": "strike", "confidence": 0.8, "gives": "edible", "need": "hunger"}]},
	}
	for label in wrong:
		var changed: Dictionary = pack.duplicate(true)
		changed.scenario.merge(wrong[label], true)
		_expect(not ScenarioLayoutLoader.new().load_dictionary(changed).ok, "%s is refused" % label)
	var unknown: Dictionary = pack.duplicate(true)
	unknown.scenario.knowledge = [{"action": "strike", "confidence": 0.8, "gives": "no_such_capability"}]
	var content = ContentPackLoader.new().load_dictionary(unknown)
	var layout = ScenarioLayoutLoader.new().load_dictionary(unknown)
	_expect(not ExperienceRig.new().start(content.value, layout.value, 1, content.value.get_wilson_profile_definition(&"explorer")).is_empty(), "an unknown capability is refused")
