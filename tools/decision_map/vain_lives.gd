extends SceneTree

# Row 6 of the interaction and mind specification: a requirement that cannot be met stops
# being tried. The hut lacks its roof, the fronds hang and nothing ever comes down; counted
# are the acts he takes up for the hut, by act and thing, until it is shelved and after.
#
#   godot --headless --path . --script tools/decision_map/vain_lives.gd -- --pack=res://content/scenarios/coconut_scene.json --from=1 --to=20 --still=palm_frond [--steps=2400]
#
# --still names the product that nothing may grow and shed by itself.

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const CompositionLoader = preload("res://src/infrastructure/content_loading/composition_loader.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const VARIANT := "roof_hangs"
const FALLING := "let_fall"
const MOST := 3


func _init() -> void:
	var options := {"from": 1, "to": 1, "steps": 2400}
	var still := ""
	var path := ""
	for argument in OS.get_cmdline_user_args():
		var parts: PackedStringArray = argument.trim_prefix("--").split("=")
		if parts.size() == 2 and options.has(parts[0]):
			options[parts[0]] = int(parts[1])
		if argument.begins_with("--pack="):
			path = argument.trim_prefix("--pack=")
		if argument.begins_with("--still="):
			still = argument.trim_prefix("--still=")
	if not FileAccess.file_exists(path):
		print("USAGE: -- --pack=res://path.json --from=N --to=N [--still=product] [--steps=N]")
		quit(2)
		return
	var kept := 0
	var given := 0
	for run_seed in range(options.from, options.to + 1):
		var pack: Dictionary = ScenarioLayoutLoader.varied(ContentPackLoader.read(path), VARIANT).duplicate(true)
		# The shared reactions are written out in the pack, so that they can be changed here.
		var core: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CompositionLoader.CORE_PATH))
		var own: Dictionary = pack["composition"]
		own.erase(CompositionLoader.USES_CORE)
		for key in core:
			if core[key] is Array:
				own[key] = core[key] + own.get(key, [])
		_nothing_falls(pack)
		pack["growth"] = pack["growth"].filter(func(grown): return grown["product"] != still)
		pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(Probe.PROFILES_PATH))["profiles"]
		var content = ContentPackLoader.new().load_dictionary(pack)
		var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
		if not content.ok or not layout.ok:
			print("ERROR %s %s" % [content.diagnostics, layout.diagnostics])
			quit(3)
			return
		var rig = ExperienceRig.new()
		var error: String = rig.start(content.value, layout.value, run_seed, content.value.get_wilson_profile_definition(Probe.PROFILE), {})
		if error != "":
			print("ERROR %s" % error)
			quit(3)
			return
		rig.composition.decide_in_shadow().leads = true
		rig.composition.pull_over_time()
		rig.composition.show_needs()
		rig.composition.end_anger_for_a_reason()
		rig.composition.hold_pursuit()
		rig.composition.dream()
		var tries := {}
		var after := 0
		var shelved := -1
		var last = null
		for index in range(options.steps):
			rig.step()
			var work = rig.owners.projects.instances().filter(func(one): return one.subject_bindings.has(&"site"))[0]
			if work.blocked and shelved < 0:
				shelved = index
			var current = rig.owners.current_intention.current()
			if current == null or current == last:
				last = current
				continue
			last = current
			var pursuit = rig.owners.current_intention.pursuit()
			if pursuit == null or not String(pursuit.condition).begins_with(String(Motive.FILLED)) or pursuit.act != current.intention_id.value or not String(pursuit.condition).contains(String(work.id.value)):
				continue
			var key := "%s %s" % [pursuit.act, ",".join(current.bindings.role_names().map(func(role): return String(current.bindings.get_subject(role).id.value)))]
			tries[key] = tries.get(key, 0) + 1
			after += 1 if work.blocked else 0
		var most: int = 0 if tries.is_empty() else tries.values().max()
		var fits := most <= MOST and after == 0
		kept += 1 if fits else 0
		given += 1 if shelved >= 0 else 0
		print("seed %d: %s, shelved at step %d, tried after it %d %s" % [run_seed, tries, shelved, after, "" if fits else "MISSED"])
	print("ALL: %d of %d with at most %d tries of one act; %d shelved the hut" % [kept, options.to - options.from + 1, MOST, given])
	quit(0)


## Wherever the pack speaks of things coming down, none do.
func _nothing_falls(value) -> void:
	if value is Dictionary:
		if value.get("effect") is String and value["effect"] == FALLING:
			value["share"] = 0
		if value.get("id") is String and value["id"] == FALLING:
			value["parameters"]["share"]["default"] = 0
		for key in value:
			_nothing_falls(value[key])
	elif value is Array:
		for each in value:
			_nothing_falls(each)
