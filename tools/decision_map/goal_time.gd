extends SceneTree

# Rows 13 and 14 of the interaction and mind specification, over lives on a pack's own
# ground: the share of his waking time spent on his goals, the share with a bodily need at
# the urgent mark or above, and how long a step of the simulation takes.
#
#   godot --headless --path . --script tools/decision_map/goal_time.gd -- --pack=res://content/first_island.json --from=1 --to=2 [--steps=3000]

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")


func _init() -> void:
	var options := {"from": 1, "to": 1, "steps": 3000}
	var path := ""
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = int(parts[1])
		if argument.begins_with("--pack="):
			path = argument.trim_prefix("--pack=")
	var pack = ContentPackLoader.read(path)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(Probe.PROFILES_PATH))["profiles"]
	var maker: Callable = GroundPlan.read("%s_ground.json" % path.get_basename()).motion_maker()
	for run_seed in range(options.from, options.to + 1):
		var content = ContentPackLoader.new().load_dictionary(pack)
		var rig = ExperienceRig.new(maker)
		var error: String = rig.start(content.value, ScenarioLayoutLoader.new().load_dictionary(pack).value, run_seed, content.value.get_wilson_profile_definition(Probe.PROFILE), {})
		if error != "":
			print("ERROR %s" % error)
			quit(3)
			return
		_live(rig, run_seed, options.steps)
	quit(0)


func _live(rig, run_seed: int, steps: int) -> void:
	var bodily: Array = rig.owners.drives.need_ids().filter(func(need_id): return not rig.content.need_set().boredom_ids().has(need_id))
	var waking := 0
	var working := 0
	var urgent := 0
	var took: Array = []
	for index in steps:
		var started := Time.get_ticks_usec()
		rig.step()
		took.append((Time.get_ticks_usec() - started) / 1000.0)
		if bodily.any(func(need_id): return rig.owners.drives.value(need_id) >= DriveState.URGENT_ENTER):
			urgent += 1
		if rig.runtime.action_execution.active_states().any(func(state): return "asleep" in state.action_definition and state.action_definition.asleep):
			continue
		waking += 1
		if rig.owners.current_intention.current() != null and rig.owners.attention.intent.purpose == Purpose.BUILD:
			working += 1
	took.sort()
	print("seed %d: %d steps, on goals %.1f%% of waking time, urgent need %.1f%% of the time; a step %.1f ms, 1 in 100 above %.1f, worst %.1f" % [
		run_seed, steps, 100.0 * working / maxi(1, waking), 100.0 * urgent / steps, took[took.size() / 2], took[took.size() * 99 / 100], took.back()])
