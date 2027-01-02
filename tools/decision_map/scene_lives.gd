extends SceneTree

# Rows 8 and 10 of the interaction and mind specification, over whole runs of a prepared
# scene: hunger shows, he eats, and his next work is the same hut soon after; and how often
# he is hurt by what comes down in between. One episode per run: from the first sign of
# hunger, or from the start when he starts hungry.
#
#   godot --headless --path . --script tools/decision_map/scene_lives.gd -- --pack=res://content/scenarios/coconut_scene.json --from=1 --to=25 [--steps=1200] [--variant=NAME]

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")

const HUNGER := &"hunger"
## A bite, and no more than that.
const EATEN := 0.04
const BACK_SECONDS := 180.0
const STEP := 0.5


func _init() -> void:
	var options := {"from": 1, "to": 1, "steps": 1200}
	var path := ""
	var variant := ""
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = int(parts[1])
		if argument.begins_with("--pack="):
			path = argument.trim_prefix("--pack=")
		if argument.begins_with("--variant="):
			variant = argument.trim_prefix("--variant=")
	if not FileAccess.file_exists(path):
		print("USAGE: -- --pack=res://path.json --from=N --to=N [--steps=N] [--variant=NAME]")
		quit(2)
		return
	var pack = ContentPackLoader.read(path)
	if variant != "":
		pack = ScenarioLayoutLoader.varied(pack, variant)
	var all := {"shown": 0, "ate": 0, "back": 0, "hurt": 0}
	for run_seed in range(options.from, options.to + 1):
		var found := _live(pack, run_seed, options.steps)
		for name in all:
			all[name] += 1 if found[name] else 0
		print("seed %d: %s" % [run_seed, found.told])
	print("ALL %d: hunger showed %d, ate %d, back at the hut %d; the whole scene with a hurt in it %d" % [options.to - options.from + 1, all.shown, all.ate, all.back, all.hurt])
	quit(0)


func _live(pack: Dictionary, run_seed: int, steps: int) -> Dictionary:
	var with_minds: Dictionary = pack.duplicate()
	with_minds["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(Probe.PROFILES_PATH))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(with_minds)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(with_minds))
	var rig = ExperienceRig.new()
	var error: String = rig.start(content.value, layout.value, run_seed, content.value.get_wilson_profile_definition(Probe.PROFILE), {})
	assert(error == "", error)
	var sign: StringName = content.value.need_set().definitions().filter(func(definition): return definition.id == HUNGER)[0].sign
	var hut = rig.owners.projects.instances().filter(func(one): return one.subject_bindings.has(&"site"))[0]
	var result := {"shown": false, "ate": false, "back": false, "hurt": false}
	var told: Array = []
	var ate_at := -1
	var hurt := false
	var before: float = rig.owners.drives.value(HUNGER)
	var body: float = rig.owners.wilson_body_state.vitality
	var doing := ""
	for index in range(steps):
		rig.step()
		var moment = rig.owners.attention.moment()
		if not result.shown and moment != null and moment.kind == sign:
			result.shown = true
			told.append("%d s sign" % (index * STEP))
		if rig.owners.wilson_body_state.vitality < body - 0.001:
			hurt = hurt or not result.ate and result.shown
			told.append("%d s hurt" % (index * STEP))
		body = rig.owners.wilson_body_state.vitality
		var hunger: float = rig.owners.drives.value(HUNGER)
		if result.shown and before - hunger >= EATEN:
			if not result.ate:
				told.append("%d s ate" % (index * STEP))
			result.ate = true
			ate_at = index
		before = hunger
		var current = rig.owners.current_intention.current()
		var act := "" if current == null else "%s %s" % [current.intention_id.value, rig.owners.attention.intent.purpose]
		if act != doing and act != "":
			told.append("%d s %s" % [index * STEP, act])
		if act != doing and result.ate and rig.owners.attention.intent.purpose == Purpose.BUILD:
			result.back = (index - ate_at) * STEP <= BACK_SECONDS
			break
		doing = act
		if hut.lifecycle == hut.Lifecycle.COMPLETED:
			break
	result.hurt = hurt and result.back
	result["told"] = ", ".join(told)
	return result
