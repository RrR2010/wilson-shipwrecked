extends SceneTree

# What Wilson does in free runs of one positioned scenario, per profile: the
# activities he commits to, the walks he leaves or forgets, the places he reaches,
# whether he finds a given thing and whether a given thing gets made.
#
#   godot --headless --path . --script tools/experience_trace/measure_exploration.gd -- --pack=res://path/pack.json
#     [--seeds=5] [--seconds=900] [--find=<placement id>] [--made=<entity type>]
#     [--teach=<action>,<role>=<kind>,...,gives=<capability>]
#
# --teach records one try of his own before the run, as if he had made the thing
# and used it once (the ledger's normal command).

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")

const PROFILES_PATH := "res://content/wilson_profiles.json"
const START_NEEDS := {&"hunger": 0.4, &"thirst": 0.5, &"stimulation": 0.5}
## How close to a place's point counts as having been there, for this report only.
const REACHED := 8.0


func _init() -> void:
	var options := {"pack": "", "seeds": "5", "seconds": "900", "find": "", "made": "", "teach": ""}
	for argument in OS.get_cmdline_user_args():
		var cut: int = argument.find("=")
		if cut > 0 and options.has(argument.substr(2, cut - 2)):
			options[argument.substr(2, cut - 2)] = argument.substr(cut + 1)
	var text := FileAccess.get_file_as_string(options.pack)
	var pack = ContentPackLoader.read(options.pack)
	var profiles = JSON.parse_string(FileAccess.get_file_as_string(PROFILES_PATH))
	if not (pack is Dictionary) or not (profiles is Dictionary):
		print("USAGE: -- --pack=<content JSON with a scenario>")
		quit(2)
		return
	pack["profiles"] = profiles["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(text)
	if not content.ok or not layout.ok:
		print("ERROR does not load: %s %s" % [content.diagnostics, layout.diagnostics])
		quit(3)
		return
	for record in profiles["profiles"]:
		var profile = content.value.get_wilson_profile_definition(StringName(record["id"]))
		var total := {}
		for run_seed in range(1, int(options.seeds) + 1):
			var found: Dictionary = _run(content.value, ScenarioLayoutLoader.new().load_json(text).value, run_seed, profile, options)
			print("%s seed=%d %s" % [record["id"], run_seed, JSON.stringify(found, "", false)])
			for key in found:
				if found[key] is int:
					total[key] = total.get(key, 0) + found[key]
		print("TOTAL %s %s" % [record["id"], JSON.stringify(total)])
	quit()


func _run(content, definition, run_seed: int, profile, options: Dictionary) -> Dictionary:
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content, definition, run_seed, profile, START_NEEDS)
	if not failure.is_empty():
		return {"error": failure}
	_teach(rig, options.teach)
	var places := {}
	var started := {}
	var walks_reached := 0
	var walks_left := 0
	var found_at := -1.0
	var made_at := -1.0
	var last_key := ""
	var walk = null  # the place ref of the walk under way
	var steps := int(float(options.seconds) / ExperienceRig.STEP_SECONDS)
	for step in range(steps):
		rig.step()
		var at = rig.owners.wilson_world_state.point
		for place in content.place_definitions():
			if at != null and place.point != null and at.distance_to(place.point) <= REACHED:
				places[String(place.id.value)] = true
		var current = rig.owners.current_intention.current()
		var key := "" if current == null else "%s|%s" % [current.intention_id.value, current.bindings.stable_key()]
		if key != last_key:
			if walk != null:
				if at.distance_to(rig.runtime.world_query.get_runtime_point(walk)) <= REACHED:
					walks_reached += 1
				else:
					walks_left += 1
				walk = null
			last_key = key
			if current != null:
				var name := String(current.intention_id.value)
				started[name] = int(started.get(name, 0)) + 1
				if current.bindings.has(&"place"):
					walk = current.bindings.get_subject(&"place")
		if found_at < 0.0 and not String(options.find).is_empty():
			var subject = RuntimeWorldRef.entity(DomainId.entity(StringName(options.find)))
			if rig.believed().kind_of(subject) != &"":
				found_at = (step + 1) * ExperienceRig.STEP_SECONDS
		if made_at < 0.0 and not String(options.made).is_empty():
			if rig.owners.entities.entities().any(func(entity): return String(entity.type_id.value) == options.made):
				made_at = (step + 1) * ExperienceRig.STEP_SECONDS
	return {
		"places": places.size(),
		"walks": walks_reached + walks_left,
		"walks_reached": walks_reached,
		"walks_left": walks_left,
		"go_look": int(started.get("go_look", 0)),
		"search": int(started.get("search_place", 0)),
		"drink": int(started.get("drink", 0)),
		"found": int(found_at >= 0.0),
		"found_at": found_at,
		"made": int(made_at >= 0.0),
		"made_at": made_at,
		"started": started,
	}


func _teach(rig, description: String) -> void:
	if description.is_empty():
		return
	var parts: PackedStringArray = description.split(",")
	var kinds := {}
	var gives: Array = []
	for index in range(1, parts.size()):
		var pair: PackedStringArray = parts[index].split("=")
		if pair[0] == "gives":
			gives.append(StringName(pair[1]))
		else:
			kinds[StringName(pair[0])] = StringName(pair[1])
	rig.owners.experience.teach(StringName(parts[0]), kinds, [HunchTable.BASE], {"gives": gives})
