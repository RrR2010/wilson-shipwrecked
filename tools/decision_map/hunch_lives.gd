extends SceneTree

# Lives in a content pack from ordinary starting knowledge: does he find out by
# himself that a rough act gives something to eat or drink?
#
#   godot --headless --path . --script tools/decision_map/hunch_lives.gd -- --pack=res://content/first_island.json --from=1 --to=4 [--steps=3000] [--live]
#
# He lives by the planned choices, which the game never does yet; --live by today's.

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const Ledger = preload("res://src/domain/cognition/experience_ledger.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const GOOD: Array[String] = ["edible", "drinkable"]
## Steps between two looks at what he has learned.
const EVERY := 20


func _init() -> void:
	var options := {"from": 1, "to": 1, "steps": 3000}
	var live := false
	var path := ""
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = int(parts[1])
		if argument.begins_with("--pack="):
			path = argument.trim_prefix("--pack=")
		live = live or argument == "--live"
	if not FileAccess.file_exists(path):
		print("USAGE: -- --pack=res://path.json --from=N --to=N [--steps=N] [--live]")
		quit(2)
		return
	for run_seed in range(options.from, options.to + 1):
		var pack = ContentPackLoader.read(path)
		pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(Probe.PROFILES_PATH))["profiles"]
		var content = ContentPackLoader.new().load_dictionary(pack)
		var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
		var rig = ExperienceRig.new()
		var error: String = rig.start(content.value, layout.value, run_seed, content.value.get_wilson_profile_definition(Probe.PROFILE), {})
		if error != "":
			print("ERROR %s" % error)
			quit(3)
			return
		if not live:
			rig.composition.decide_in_shadow().leads = true
		var rough: Array = content.value.action_definitions().filter(func(action): return action.forces).map(func(action): return action.id.value)
		var learned := -1
		for index in range(options.steps):
			rig.step()
			if learned < 0 and index % EVERY == 0 and not _found(rig.owners.experience, rough).is_empty():
				learned = index
		print("seed %d: learned at step %d %s; blows %s; hunger %.2f thirst %.2f" % [
			run_seed, learned, _found(rig.owners.experience, rough), _tries(rig.owners.experience, rough),
			rig.owners.drives.value(&"hunger"), rig.owners.drives.value(&"thirst")])
	quit(0)


## His own tries in which a rough act gave something good, as "act kind".
func _found(ledger, rough: Array) -> Array:
	return ledger.entries().filter(func(entry): return rough.has(entry.action) and GOOD.any(func(name): return entry.occurred.get(Ledger.GIVES + name, 0) > 0)) \
			.map(func(entry): return "%s %s" % [entry.action, entry.kinds.get(&"target", "")])


func _tries(ledger, rough: Array) -> Array:
	return ledger.entries().filter(func(entry): return rough.has(entry.action)).map(func(entry): return "%s %s x%d" % [entry.action, entry.kinds.get(&"target", ""), entry.total()])
