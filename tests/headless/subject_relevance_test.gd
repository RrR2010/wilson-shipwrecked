extends SceneTree

## Which of the things he knows a decision considers (GUARDS_AND_CALIBRATION.md
## §11.1): places for what serves a pressing need, for what is on his mind, for
## the new, and one that comes round, so that nothing is left out for ever.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")

const FIXTURE := "res://tests/headless/fixtures/experience_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const STONES := 40

var _failures: Array[String] = []
var _completed := false


## A decision counter of the test's own, to walk the rotation.
class Turn:
	extends RefCounted
	var decision_number := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS subject_relevance_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL subject_relevance_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_a_pressing_need_always_finds_what_it_knows_relieves_it()
	_each_pressing_need_gets_its_reliever()
	_what_is_on_his_mind_gets_a_place()
	_the_new_gets_a_place()
	_a_project_at_work_gets_a_place()
	_what_relieves_one_step_later_gets_a_place()
	_nothing_is_left_out_for_ever_and_the_choice_repeats()
	_a_small_world_is_considered_whole()
	_completed = true


func _a_pressing_need_always_finds_what_it_knows_relieves_it() -> void:
	var rig = _crowded()
	if rig == null:
		return
	rig.owners.drives.set_value(&"hunger", 0.95)
	rig.owners.drives.set_value(&"thirst", 0.0)
	var turn := Turn.new()
	var source = _source(rig, turn)
	var missed: Array = []
	for number in range(STONES + 4):
		turn.decision_number = number
		if not _acts(source).has("eat bush_1"):
			missed.append(number)
	_expect(missed.is_empty(), "hungry, he always considers the bush: missed on turns %s" % [missed])
	_expect_equal(source.last_selection.get(_ref("bush_1").key()), &"need:hunger", "and why it got in is recorded")
	_expect_equal(source.last_selection.size(), ExperienceCandidateSource.MAX_SUBJECTS, "the total stays bounded")


func _each_pressing_need_gets_its_reliever() -> void:
	var rig = _crowded()
	if rig == null:
		return
	rig.owners.drives.set_value(&"hunger", 0.7)
	rig.owners.drives.set_value(&"thirst", 0.95)
	var turn := Turn.new()
	var source = _source(rig, turn)
	for number in range(STONES + 4):
		turn.decision_number = number
		var offered := _acts(source)
		_expect(offered.has("eat bush_1") and offered.has("drink spring_1"), "turn %d offers both reliefs" % number)


func _what_is_on_his_mind_gets_a_place() -> void:
	var rig = _crowded()
	if rig == null:
		return
	_calm(rig)
	var missed = _ref("stone_20")
	var wanted = _ref("stone_31")
	rig.owners.emotions.raise(&"joy", &"better_than_expected", 0.2, 600.0, missed)
	var bindings = RoleBinding.new()
	bindings.bind(&"target", wanted)
	rig.owners.current_intention.add_want(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"tap"), bindings, &"runner_up", 0.4, [])
	var turn := Turn.new()
	var source = _source(rig, turn)
	for number in range(STONES + 4):
		turn.decision_number = number
		source.generate()
		_expect_equal(source.last_selection.get(missed.key()), &"concern:emotion", "turn %d: the emotion's subject" % number)
		_expect_equal(source.last_selection.get(wanted.key()), &"concern:want", "turn %d: the wanted thing" % number)


func _a_project_at_work_gets_a_place() -> void:
	var rig = _crowded()
	if rig == null:
		return
	_calm(rig)
	var site = _ref("stone_17")
	var bindings = RoleBinding.new()
	bindings.bind(&"site", site)
	rig.owners.projects.add(ProjectInstance.new(
		DomainId.new(DomainId.Kind.PROJECT_INSTANCE, &"work"), DomainId.new(DomainId.Kind.PROJECT_DEFINITION, &"work"),
		bindings))
	var turn := Turn.new()
	var source = _source(rig, turn)
	for number in range(STONES + 4):
		turn.decision_number = number
		source.generate()
		_expect_equal(source.last_selection.get(site.key()), &"concern:project", "turn %d: the site" % number)


## He knows nothing to eat, only that striking a thing like this one shows food.
func _what_relieves_one_step_later_gets_a_place() -> void:
	var rig = _crowded(STONES, ["bush_1"])
	if rig == null:
		return
	_calm(rig)
	rig.owners.drives.set_value(&"hunger", 0.95)
	rig.owners.experience.seed_hunch(&"strike", "gives:edible", "act", 0.8, 0.0)
	var turn := Turn.new()
	var source = _source(rig, turn)
	for number in range(STONES + 4):
		turn.decision_number = number
		source.generate()
		_expect_equal(source.last_selection.get(_ref("coconut_1").key()), &"need:hunger", "turn %d: what may give food" % number)


func _the_new_gets_a_place() -> void:
	var rig = _crowded()
	if rig == null:
		return
	_calm(rig)
	# He has tried stones and springs and coconuts, never the bush.
	for kind in [&"stone", &"spring", &"coconut"]:
		rig.owners.experience.record(&"talk_to", {&"target": kind}, &"talked")
	var turn := Turn.new()
	var source = _source(rig, turn)
	for number in range(STONES + 4):
		turn.decision_number = number
		source.generate()
		_expect_equal(source.last_selection.get(_ref("bush_1").key()), &"new", "turn %d: the untried kind" % number)


func _nothing_is_left_out_for_ever_and_the_choice_repeats() -> void:
	var rig = _crowded()
	if rig == null:
		return
	rig.owners.drives.set_value(&"thirst", 0.95)
	var turn := Turn.new()
	var source = _source(rig, turn)
	var seen := {}
	for number in range(STONES + 4):
		turn.decision_number = number
		source.generate()
		var first: Dictionary = source.last_selection.duplicate()
		source.generate()
		_expect_equal(source.last_selection, first, "turn %d chooses the same twice" % number)
		_expect(first.values().has(&"rotation"), "turn %d keeps a place that comes round" % number)
		seen.merge(first)
	_expect_equal(seen.size(), STONES + 4, "every known thing is considered in one round")


func _a_small_world_is_considered_whole() -> void:
	var rig = _crowded(0)
	if rig == null:
		return
	var source = _source(rig, Turn.new())
	source.generate()
	_expect_equal(source.last_selection.values(), [&"all", &"all", &"all", &"all"], "nothing to choose")


func _source(rig, turn):
	return ExperienceCandidateSource.new(
		rig.owners.beliefs, rig.owners.experience, rig.owners.drives, rig.content,
		rig.source._self_state, turn, rig.owners.traits.curiosity, rig.owners.traits.risk_tolerance,
		&"actor", rig.owners.emotions, rig.owners.wilson_body_state, rig.owners.associations,
		rig.owners.habits, rig.owners.current_intention, rig.owners.projects
	)


## The fixture's four things among many stones, all seen, with its knowledge.
func _crowded(stones: int = STONES, without: Array = []):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	for index in range(2, stones + 2):
		pack.scenario.placements.append({"id": "stone_%d" % index, "type": "stone", "place": "beach"})
	pack.scenario.placements = pack.scenario.placements.filter(func(placed): return not without.has(placed.id))
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	if not failure.is_empty():
		return null
	# One look around; he decides nothing yet.
	rig.clock = 1
	rig.step()
	return rig


func _calm(rig) -> void:
	for need_id in rig.owners.drives.need_ids():
		rig.owners.drives.set_value(need_id, 0.0)


func _ref(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _acts(source) -> Dictionary:
	var found := {}
	for candidate in source.generate():
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
