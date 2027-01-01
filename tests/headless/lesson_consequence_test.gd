extends SceneTree

# Learning, phase 3 (#131): one lesson (expected against perceived) drives the
# emotion, liking, habit and episode of a try. Nothing is authored per thing.

const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const LessonConsequences = preload("res://src/domain/cognition/lesson_consequences.gd")
const AssociationStore = preload("res://src/domain/cognition/association_store.gd")
const HabitStore = preload("res://src/domain/cognition/habit_store.gd")
const AssociationImpact = preload("res://src/domain/cognition/association_impact.gd")
const HabitEvidence = preload("res://src/domain/cognition/habit_evidence.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS lesson_consequence_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL lesson_consequence_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_a_good_try_is_liked_remembered_and_becomes_habit()
	_a_thing_that_is_only_content_is_covered()
	_harm_is_disliked_and_remembered()
	_a_habit_ignored_under_its_need_fades()
	_the_stores_are_bounded()
	_completed = true


func _a_good_try_is_liked_remembered_and_becomes_habit() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	var spring = _acts(rig)["drink spring_1"].bindings.get_subject(&"target")
	_thirsty_drink(rig)
	var liked = rig.owners.associations.get_association(spring)
	_expect(liked != null and liked.valence > 0.0 and liked.attachment > 0.0, "he likes what helped: %s" % [liked])
	_expect_equal(_lived(rig).size(), 1, "and remembers it")
	var habits: Array = rig.owners.habits.entries()
	_expect(habits.size() == 1 and habits[0].cue_id == &"need:thirst" and habits[0].intention_id.value == &"drink", "thirst now suggests drinking: %s" % [habits])
	_thirsty_drink(rig)
	_thirsty_drink(rig)
	rig.owners.drives.set_value(&"thirst", 0.8)
	var candidate = _acts(rig)["drink spring_1"]
	_expect_equal(candidate.rung, DecisionRules.Rung.ROUTINE, "a habit is routine")
	_expect(_reason(candidate, &"habit") > 0.0 and _reason(candidate, &"association") > 0.0, "habit and liking are reasons")
	_expect(_term(candidate, DecisionRules.Term.LIKING) <= DecisionRules.TERM_MAX[DecisionRules.Term.LIKING], "bounded")
	rig.owners.drives.set_value(&"thirst", 0.0)
	_expect_equal(_reason(_acts(rig)["drink spring_1"], &"habit"), 0.0, "no habit without its need")
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored != null:
		_expect_equal(str(restored.owners.associations.entries()), str(rig.owners.associations.entries()), "liking persists")
		_expect_equal(restored.owners.habits.entries().size(), 1, "habit persists")
		_expect_near(restored.owners.habits.entries()[0].strength, rig.owners.habits.entries()[0].strength, "habit strength persists")
		_expect_equal(restored.owners.episodes.entries().size(), rig.owners.episodes.entries().size(), "episodes persist")


func _a_thing_that_is_only_content_is_covered() -> void:
	# "root" exists only as content: no code and no rule names it.
	var rig = _rig(func(pack):
		pack.entities.append({
			"id": "root", "capabilities": ["edible"], "base_properties": {"satiety": 0.3},
			"perceivable": [{"capability": "edible", "how": "look"}],
		})
		pack.scenario.placements.append({"id": "root_1", "type": "root", "place": "beach"})
	)
	if rig == null:
		return
	rig.owners.drives.set_value(&"hunger", 0.9)
	_look(rig)
	var root = _acts(rig)["eat root_1"].bindings.get_subject(&"target")
	_perform(rig, "eat root_1")
	var liked = rig.owners.associations.get_association(root)
	_expect(liked != null and liked.valence > 0.0, "a new thing is liked like any other")
	_expect(rig.owners.habits.entries().any(func(habit): return habit.cue_id == &"need:hunger"), "and forms a habit")
	_expect(_lived(rig).size() == 1, "and is remembered")


func _harm_is_disliked_and_remembered() -> void:
	var thing = RuntimeWorldRef.entity(DomainId.entity(&"anything"))
	var lesson := Lesson.new()
	lesson.action = &"eat"
	lesson.bindings = RoleBinding.new()
	lesson.bindings.bind(&"target", thing)
	lesson.event_type = DomainId.event_definition(&"ate")
	lesson.execution_id = &"try_1"
	lesson.tried = true
	lesson.harm = 0.6
	lesson.effects = [{"effect": "hurts", "expected": 0.0, "occurred": true, "surprise": 1.0}]
	var result: Dictionary = LessonConsequences.new().derive(lesson, [], {})
	var impact = result.association_impacts[0]
	_expect_near(impact.valence_delta, -0.22, "0.2 x (relief - harm) + 0.1 x surprise, harm counting as bad")
	_expect_near(impact.attachment_delta, 0.20, "0.05 + 0.15 x surprise")
	_expect_near(result.episode_candidates[0].importance, 1.0, "as important as the surprise")
	_expect(result.habit_evidence.is_empty(), "harm forms no habit")


func _a_habit_ignored_under_its_need_fades() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	for index in range(3):
		_thirsty_drink(rig)
	var strong: float = rig.owners.habits.entries()[0].strength
	rig.owners.drives.set_value(&"thirst", 0.9)
	_perform(rig, "tap coconut_1")
	_expect(rig.owners.habits.entries()[0].strength < strong, "he was thirsty and did something else")


func _the_stores_are_bounded() -> void:
	var associations = AssociationStore.new()
	var habits = HabitStore.new()
	var intention = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"drink")
	for index in range(AssociationStore.MAX_ENTRIES + 20):
		var subject = RuntimeWorldRef.entity(DomainId.entity(StringName("thing_%03d" % index)))
		var source := StringName("try_%d" % index)
		associations.apply_impact(AssociationImpact.new(subject, 0.0 if index < 20 else 0.5, 0.1, 1.0, source))
		var bindings = RoleBinding.new()
		bindings.bind(&"target", subject)
		habits.apply_evidence(HabitEvidence.new(&"need:thirst", intention, bindings, 0.0 if index < 20 else 0.5, 1.0, source))
	_expect_equal(associations.entries().size(), AssociationStore.MAX_ENTRIES, "liking is capped")
	_expect(associations.entries().all(func(entry): return entry.valence > 0.0), "the weakest go first")
	_expect_equal(habits.entries().size(), HabitStore.MAX_ENTRIES, "habits are capped")
	_expect(habits.entries().all(func(entry): return entry.strength > 0.0), "the weakest go first")


func _thirsty_drink(rig) -> void:
	rig.owners.drives.set_value(&"thirst", 0.9)
	_perform(rig, "drink spring_1")


func _reason(candidate, source: StringName) -> float:
	var total := 0.0
	for reason in candidate.reasons:
		if reason.source == source:
			total += reason.value
	return total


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


## His episodes but for the one he was born with.
func _lived(rig) -> Array:
	return rig.owners.episodes.entries().filter(func(entry): return entry["source_execution_id"] != &"long_ago_0")
