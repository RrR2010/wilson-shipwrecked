extends RefCounted

## Runs the headless host on a content pack and reports the work its steps did.

const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PROFILES_PATH := "res://content/wilson_profiles.json"
const PROFILE: StringName = &"explorer"
const DRIVES := {&"hunger": 0.6, &"thirst": 0.7, &"stimulation": 0.6}


## `conditions`, when given, hold in every weather of the pack.
## {counts, msec_per_step, beliefs, entities}; empty when the pack does not load.
static func measure(pack_path: String, run_seed: int, steps: int, conditions: Dictionary = {}) -> Dictionary:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(pack_path))
	if not pack is Dictionary:
		return {}
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES_PATH))["profiles"]
	if not conditions.is_empty():
		for weather in pack.get("weather", []):
			weather["conditions"] = weather.get("conditions", {}).merged(conditions, true)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	if not content.ok or not layout.ok:
		return {}
	var rig = ExperienceRig.new()
	var error = rig.start(content.value, layout.value, run_seed, content.value.get_wilson_profile_definition(PROFILE), DRIVES)
	if error != "":
		return {}
	WorkMeter.start()
	var started := Time.get_ticks_usec()
	for index in steps:
		rig.step()
	var elapsed := Time.get_ticks_usec() - started
	return {
		"counts": WorkMeter.stop(),
		"msec_per_step": elapsed / (1000.0 * steps),
		"beliefs": rig.owners.beliefs.entry_count(),
		"entities": rig.owners.entities.entities().size(),
	}
