extends SceneTree

# Harm that is not his own act (#131): the pain he perceives is a lesson like any
# other, about whatever he perceived as its cause. Nothing is authored per thing.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ExperienceRecorder = preload("res://src/application/simulation/experience_recorder.gd")
const PhysicalObservation = preload("res://src/application/simulation/physical_observation.gd")
const WilsonBodyImpactRule = preload("res://src/application/simulation/wilson_body_impact_rule.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const SUFFERED := &"suffered:knocked"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS harm_lesson_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL harm_lesson_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_a_knock_frightens_him_and_teaches_about_its_cause()
	_features_carry_to_another_thing_and_surprise_wears_off()
	_an_unperceived_cause_is_blamed_on_nothing()
	_an_event_he_cannot_perceive_teaches_nothing()
	_one_step_holds_a_bounded_number_of_lessons()
	_completed = true


func _a_knock_frightens_him_and_teaches_about_its_cause() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.step()
	_hit(rig, "stone_1")
	var body = rig.owners.wilson_body_state
	_expect_near(body.vitality, 0.75, "the body is hurt")
	var stone = _ref("stone_1")
	var fear = _fear(rig)
	_expect(fear != null and fear.kind == &"stone" and fear.subject == null, "afraid of the kind: %s" % [rig.owners.emotions.active().map(func(state): return state.key())])
	_expect_near(0.0 if fear == null else fear.harm, 0.25, "as much as it hurt")
	var liked = rig.owners.associations.get_association(stone)
	_expect(liked != null and liked.valence < 0.0, "dislikes the cause: %s" % [liked])
	_expect_equal(_lived(rig).size(), 1, "remembers it")
	_expect(rig.owners.habits.entries().is_empty(), "harm forms no habit")
	var line = _line(rig)
	_expect(line != null and line.weights.get("other.colour=grey", 0.0) > 0.0, "a hunch on what he saw")
	_expect(line != null and not line.weights.keys().any(func(cue): return String(cue).contains("stone")), "features, not names")
	_trace("first knock", rig)
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored != null:
		_expect_equal(str(restored.owners.experience.to_record()), str(rig.owners.experience.to_record()), "the lesson persists")
		_expect_equal(str(restored.owners.associations.entries()), str(rig.owners.associations.entries()), "liking persists")
		_expect_equal(restored.owners.emotions.active().size(), rig.owners.emotions.active().size(), "fear persists")


func _features_carry_to_another_thing_and_surprise_wears_off() -> void:
	var rig = _rig(func(pack):
		pack.entities.append({
			"id": "lump", "capabilities": ["graspable"], "base_properties": {"colour": "grey"},
			"perceivable": [{"property": "colour", "how": "look"}],
		})
		pack.scenario.placements.append({"id": "lump_1", "type": "lump", "place": "beach"}))
	if rig == null:
		return
	rig.step()
	_hit(rig, "stone_1")
	var first: float = _surprise(rig)
	var expected: float = rig.owners.experience.predict(SUFFERED, "hurts", ["act", "other.colour=grey"])
	_expect(expected > 0.0, "another grey thing is suspected: %s" % expected)
	_hit(rig, "lump_1")
	_expect(_surprise(rig) < first, "so it surprises him less: %s then %s" % [first, _surprise(rig)])
	_trace("second knock, another grey thing", rig)


func _an_unperceived_cause_is_blamed_on_nothing() -> void:
	var rig = _rig(func(pack): pack.scenario.placements.append({"id": "stone_2", "type": "stone", "place": "cliff"}))
	if rig == null:
		return
	rig.step()
	_hit(rig, "stone_2")
	var fear = _fear(rig)
	_expect(fear != null and fear.subject == null and fear.kind == ExperienceRecorder.UNKNOWN_CAUSE, "frightened, of nothing he knows")
	_expect(rig.owners.associations.entries().is_empty(), "nothing is disliked")
	_expect(_line(rig) == null, "and nothing is learned about causes")
	_expect_equal(_lived(rig).size(), 1, "but he remembers being hurt")
	_trace("unseen cause", rig)


func _an_event_he_cannot_perceive_teaches_nothing() -> void:
	var rig = _rig(func(pack): pack.events = pack.events.filter(func(event): return event.id != "knocked"))
	if rig == null:
		return
	rig.step()
	_hit(rig, "stone_1")
	_expect(_fear(rig) == null and _lived(rig).is_empty() and _line(rig) == null, "no perception, no lesson")


func _one_step_holds_a_bounded_number_of_lessons() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.step()
	for index in 10:
		rig.pending_observations.append(_contact("stone_1"))
	rig.step()
	_expect_equal(rig.recorder.last_recorded.size(), ExperienceRecorder.MAX_SUFFERED_PER_STEP, "lessons per step are capped")


func _trace(label: String, rig) -> void:
	for record in rig.recorder.last_recorded:
		var lesson = record["lesson"]
		print("TRACE %s: %s kinds=%s cues=%s harm=%.2f surprise=%.2f" % [label, lesson.action, lesson.kinds, lesson.cues, lesson.harm, lesson.surprise()])
	for state in rig.owners.emotions.active():
		print("TRACE   emotion %s intensity=%.2f harm=%.2f" % [state.key(), state.intensity(), state.harm])
	for entry in rig.owners.associations.entries():
		print("TRACE   liking %s valence=%.2f attachment=%.2f" % [entry.subject.sort_key(), entry.valence, entry.attachment])
	var line = _line(rig)
	if line != null:
		print("TRACE   hunch %s|hurts %s" % [line.action, line.weights])


func _surprise(rig) -> float:
	return -1.0 if rig.recorder.last_recorded.is_empty() else absf(rig.recorder.last_recorded[0]["lesson"].surprise())


func _line(rig):
	for line in rig.owners.experience.hunches():
		if line.action == SUFFERED and line.effect == "hurts":
			return line
	return null


func _fear(rig):
	for state in rig.owners.emotions.active():
		if state.emotion == &"fear":
			return state
	return null


func _ref(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _contact(id: String):
	return PhysicalObservation.new(PhysicalObservation.Kind.CONTACT, RuntimeWorldRef.wilson(), _ref(id), 4.0)


func _hit(rig, id: String) -> void:
	rig.pending_observations.append(_contact(id))
	rig.step()


func _rig(change_pack: Callable = Callable()):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	pack.events.append({"id": "knocked", "perceptible_roles": ["subject", "other"], "modalities": ["pain"]})
	pack["emotions"] = [{"id": "fear", "fade_seconds": 180, "appraisals": [{"appraisal": "harm_expected", "intensity": 0.8}], "responses": [{"response": "avoid", "from": 0.4}]}]
	if change_pack.is_valid():
		change_pack.call(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	rig.impact_rules = [WilsonBodyImpactRule.new(
		PhysicalObservation.Kind.CONTACT, 1.0, 0.25,
		DomainId.event_definition(&"knocked"), DomainId.event_definition(&"knocked"), true
	)]
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


func _expect_near(actual: float, expected: float, label: String) -> void:
	_expect(absf(actual - expected) < 0.0015, "%s | expected=%s actual=%s" % [label, expected, actual])


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])


## His episodes but for the one he was born with.
func _lived(rig) -> Array:
	return rig.owners.episodes.entries().filter(func(entry): return entry["source_execution_id"] != &"long_ago_0")
