extends SceneTree

## Wants survive a save and come back as wants, never as the current activity;
## the rig also proves the agenda runs with the real services.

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
		print("PASS agenda_persistence_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL agenda_persistence_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	var rig = ExperienceRig.new()
	var failure: String = rig.start(
		content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"explorer"),
		{&"thirst": 0.7, &"hunger": 0.6, &"stimulation": 0.6}
	)
	_expect(failure.is_empty(), "starts: %s" % failure)
	if not failure.is_empty():
		return
	for index in range(40):
		rig.step()
		if not rig.owners.current_intention.wants().is_empty():
			break
	var wants: Array = rig.owners.current_intention.wants()
	_expect(not wants.is_empty(), "living with the real services leaves wants")
	var restored = rig.restored_copy()
	_expect(restored != null, "restores")
	if restored == null:
		return
	var agenda = restored.owners.current_intention
	_expect_equal(_describe(agenda.wants()), _describe(wants), "same wants after a save")
	var current = rig.owners.current_intention.current()
	var after = agenda.current()
	_expect_equal(
		"" if after == null else String(after.intention_id.value),
		"" if current == null else String(current.intention_id.value),
		"restore does not promote a want"
	)
	_completed = true


func _describe(wants: Array) -> Array:
	return wants.map(func(want): return [
		want.key(), String(want.reason), snappedf(want.strength, 0.0001), snappedf(want.age, 0.0001), want.facts,
	])


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
