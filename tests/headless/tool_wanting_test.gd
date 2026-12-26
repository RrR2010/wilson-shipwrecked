extends SceneTree

## Once he has found out what a made tool gives, a pressing need makes him want to
## make it. Before that, making it stays by chance.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PACK := "res://tools/decision_study/content/study_island.json"
const PROFILES := "res://content/wilson_profiles.json"
## Nothing else to eat, so the palm is what hunger points at.
const FOOD := ["berry_bush", "mussel_rock", "egg_nest", "root_patch", "mushroom", "red_mushroom"]

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS tool_wanting_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL tool_wanting_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var guessing = _rig()
	guessing.owners.experience.seed_hunch(&"chop", "gives:edible", "act", 0.8, 0.0)
	_check(_wanted(guessing) == 0.0, "a mere guess does not make him want the tool")

	var rig = _rig()
	_learn(rig)
	_check(_wanted(rig) > 0.0, "having felled one, hungry, he wants the tool")
	rig.owners.drives.set_value(&"hunger", 0.0)
	_check(_wanted(rig) == 0.0, "not hungry, he does not")

	var owner = _rig([{"id": "hatchet_1", "type": "hatchet", "place": "beach"}])
	_learn(owner)
	_check(_wanted(owner) == 0.0, "with one already, there is nothing to make")

	var bare = _rig([], ["young_palm"])
	_learn(bare)
	_check(_wanted(bare) == 0.0, "with nothing to use it on, there is no point")
	_completed = true


func _learn(rig) -> void:
	rig.owners.experience.teach(&"chop", {&"target": &"young_palm", &"tool": &"hatchet"}, [HunchTable.BASE], {"gives": [&"edible"]})


## The strongest pull a need gives to making something.
func _wanted(rig) -> float:
	var result := 0.0
	for candidate in rig.source.generate():
		if candidate.intention_id.value != &"haft":
			continue
		for reason in candidate.reasons:
			if reason.source == &"tool" and reason.term == Rules.Term.BODILY_NEED:
				result = maxf(result, reason.value)
	return result


func _rig(extra: Array = [], without: Array = []):
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack.scenario.placements = pack.scenario.placements.filter(
		func(placed): return not (FOOD + without).has(placed.type))
	pack.scenario.placements.append_array(extra)
	var text := JSON.stringify(pack)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(text)
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_check(failure.is_empty(), "starts: %s" % failure)
	rig.clock = 1
	rig.step()
	for need_id in rig.owners.drives.need_ids():
		rig.owners.drives.set_value(need_id, 0.0)
	rig.owners.drives.set_value(&"hunger", 0.95)
	return rig


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
