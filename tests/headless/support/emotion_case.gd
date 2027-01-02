extends SceneTree

## Shared setup of the emotion tests: the emotion island composed with the real
## services. Subclasses implement _run().

const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/emotion_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	var test_name: String = get_script().resource_path.get_file().get_basename()
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS %s" % test_name)
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL %s: %d failure(s)" % [test_name, _failures.size()])
	quit(1)


func _run() -> void:
	pass


func _fixture() -> String:
	return FIXTURE


func _pack() -> Dictionary:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(_fixture()))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	return pack


func _rig(seed: int = 5, drives: Dictionary = {}, profile: StringName = &"explorer"):
	var pack := _pack()
	# Five things exceed the cap of fillers per role, which would hide acts at random.
	pack.scenario.placements = pack.scenario.placements.filter(func(placed): return placed.id != "bush_1")
	return _rig_from(pack, seed, drives, profile)


func _rig_from(pack: Dictionary, seed: int = 5, drives: Dictionary = {}, profile: StringName = &"explorer"):
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, seed, content.value.get_wilson_profile_definition(profile), drives)
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


## One step of perception with no periodic review, so he decides nothing yet.
func _look(rig) -> void:
	rig.clock = 1
	rig.step()


## Offered acts by "action target tool".
func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


func _term(candidate, term: int) -> float:
	var total := 0.0
	for reason in candidate.reasons:
		if reason.term == term:
			total += reason.value
	return total


func _choose(rig, act: String) -> void:
	var offered := _acts(rig)
	_expect(offered.has(act), "%s is offered: %s" % [act, offered.keys()])
	if offered.has(act):
		rig.commit.apply(DecisionSelectionResult.new(offered[act], &"test"), &"step")


## Runs the committed activity to its end without periodic reviews.
func _finish(rig) -> void:
	var commitment = rig.owners.current_intention.current()
	if commitment == null:
		return
	for index in range(40):
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment.selected_step_id:
			return
		rig.clock = 1
		rig.step()
	_failures.append("activity stalled")


func _ref(rig, id: String):
	for subject in rig.believed().known_subjects():
		if String(subject.id.value) == id:
			return subject
	_failures.append("%s is not known to him" % id)
	return null


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
