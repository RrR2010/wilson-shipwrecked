extends SceneTree

# Row 11 of the interaction and mind specification: how often a large relief leaves him a
# pause, whether a dream with a seed is shown at the first three, and how often a need shows,
# over whole lives led by the planner.
#
#   godot --headless --path . --script tools/decision_map/pause_lives.gd -- --pack=res://content/first_island.json --from=1 --to=4 [--steps=3000]

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const AttentionService = preload("res://src/application/simulation/attention_service.gd")
## Large reliefs closer together than this many steps are one meal.
const ONE_MEAL := 60


func _init() -> void:
	var options := {"from": 1, "to": 1, "steps": 3000}
	var path := ""
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = int(parts[1])
		if argument.begins_with("--pack="):
			path = argument.trim_prefix("--pack=")
	if not FileAccess.file_exists(path):
		print("USAGE: -- --pack=res://path.json --from=N --to=N [--steps=N]")
		quit(2)
		return
	var all_meals := 0
	var all_paused := 0
	var seeded := 0
	var shown := 0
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
		rig.composition.decide_in_shadow().leads = true
		rig.composition.pull_over_time()
		rig.composition.show_needs()
		rig.composition.hold_pursuit()
		rig.composition.dream()
		var showing: Array = content.value.need_set().definitions().filter(func(definition): return definition.sign != &"")
		var signs := {}
		var meals := 0
		var paused := 0
		var last := -ONE_MEAL
		var counted := true
		var before := {}
		# What each pause brought to mind, from the first that had a seed or a dream to show.
		var thoughts: Array = []
		var in_pause := false
		var could := false
		var why := {}
		for index in range(options.steps):
			could = could or content.value.goal_definitions().any(func(goal): return rig.owners.project_ideas.seed_of(goal.id) != null)
			rig.step()
			var held = rig.owners.attention.moment()
			var pausing: bool = held != null and held.kind == AttentionStore.PAUSE
			if pausing and not in_pause and could:
				thoughts.append(String(held.get("thought", "")))
			in_pause = pausing
			for definition in showing:
				var value: float = rig.owners.drives.value(definition.id)
				if before.get(definition.id, value) - value >= AttentionService.EASED_FROM - 0.01:
					if index - last >= ONE_MEAL:
						meals += 1
						counted = false
						var others: Array = rig.owners.drives.need_ids().filter(func(need_id): return not content.value.need_set().boredom_ids().has(need_id) and rig.owners.drives.value(need_id) > AttentionService.CALM_BELOW)
						var key := "soon after one" if rig.owners.attention.pause_age < AttentionStore.PAUSE_APART else ("calm" if others.is_empty() else ", ".join(others.map(func(need_id): return "%s %.2f" % [need_id, rig.owners.drives.value(need_id)])))
						why[key] = why.get(key, 0) + 1
					last = index
				before[definition.id] = value
				if held != null and held.kind == definition.sign and is_equal_approx(held.left, AttentionService.SIGN_SECONDS):
					signs[definition.sign] = signs.get(definition.sign, 0) + 1
			if held != null and held.kind == AttentionStore.PAUSE and not counted:
				paused += 1
				counted = true
		all_meals += meals
		all_paused += paused
		if not thoughts.is_empty():
			seeded += 1
			shown += 1 if thoughts.slice(0, 3).any(func(thought): return thought != "") else 0
		print("seed %d: seed or dream %s, at the pauses: %s" % [run_seed, could, thoughts])
		print("seed %d: signs %s; large reliefs %d, with a pause %d; at the first of each: %s" % [run_seed, signs, meals, paused, why])
	print("ALL: %d of %d; a dream shown within three pauses in %d of %d lives" % [all_paused, all_meals, shown, seeded])
	quit(0)
