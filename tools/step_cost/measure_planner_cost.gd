extends SceneTree

## Prints the work of the backward planner with everything of a pack in his sight:
##   godot --headless --path . --script res://tools/step_cost/measure_planner_cost.gd -- <pack> [copies] [rounds] [steps]
## Once with what he knows at the start, once with a hunch from every act to every
## feature. With `steps`, he plays that long on the pack as it is instead, and every
## fifth step is measured by the fastest of a few tries. The counts repeat exactly; the
## times depend on the machine.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const Probe = preload("res://tools/step_cost/step_cost_probe.gd")
const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const MotiveProjection = preload("res://src/domain/cognition/motive_projection.gd")
const BackwardPlanner = preload("res://src/domain/cognition/backward_planner.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

const DRIVES := {&"hunger": 0.8, &"thirst": 0.8, &"energy": 0.3}
## Of one decision in play, so that other programs do not count.
const TRIES := 3
const COLUMNS := 12
const SPACING := 0.3


var _pack: Dictionary


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Usage: -- <content pack path> [copies] [rounds] [steps]")
		quit(1)
		return
	var copies := int(args[1]) if args.size() > 1 else 1
	var rounds := int(args[2]) if args.size() > 2 else 30
	if args.size() > 3:
		quit(0 if _play(args[0], int(args[3])) else 1)
		return
	for every_hunch in [false, true]:
		if not _measure(args[0], copies, rounds, every_hunch):
			push_error("Could not run %s" % args[0])
			quit(1)
			return
	quit()


func _play(path: String, steps: int) -> bool:
	var rig = _started(path, 0)
	if rig == null:
		return false
	var times: Array = []
	var most := {}
	for step in steps:
		rig.step()
		if step % 5 != 0:
			continue
		var offers: Array = rig.source.generate()
		var view: Dictionary = rig.source.surroundings()
		var motives: Array = MotiveProjection.of_needs(rig.owners.drives, rig.content.need_set())
		var planner
		var fastest := INF
		for attempt in TRIES:
			var started := Time.get_ticks_usec()
			planner = BackwardPlanner.new(ActExpectations.new(rig.owners.experience, rig.content), rig.content, rig.owners.drives, view)
			planner.plan(motives, offers)
			fastest = minf(fastest, (Time.get_ticks_usec() - started) / 1000.0)
		times.append(fastest)
		for name in planner.counts:
			most[name] = maxi(planner.counts[name], most.get(name, 0))
	print("played %d steps, %d beliefs, most in one decision %s" % [steps, rig.owners.beliefs.entry_count(), most])
	_print_times(times)
	return true


func _print_times(times: Array) -> void:
	times.sort()
	print("  fastest %.2f ms, median %.2f ms, 99%% under %.2f ms, worst %.2f ms of %d (this machine)" % [
		times[0], times[times.size() / 2], times[int(times.size() * 0.99)], times[-1], times.size()])


## With no copies the things stay where the pack has them.
func _started(path: String, copies: int):
	var pack = ContentPackLoader.read(path)
	if not pack is Dictionary:
		return null
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(Probe.PROFILES_PATH))["profiles"]
	if copies > 0:
		pack.scenario.placements = _crowded(pack.scenario, copies)
	_pack = pack
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	if not content.ok or not layout.ok:
		push_error("%s %s" % [content.diagnostics, layout.diagnostics])
		return null
	var rig = ExperienceRig.new()
	var error: String = rig.start(content.value, layout.value, 1, content.value.get_wilson_profile_definition(Probe.PROFILE), DRIVES)
	if error != "":
		push_error(error)
		return null
	return rig


func _measure(path: String, copies: int, rounds: int, every_hunch: bool) -> bool:
	var rig = _started(path, copies)
	if rig == null:
		return false
	rig.clock = 1
	rig.step()
	if every_hunch:
		for action in _pack.actions:
			for feature in rig.content.capability_names():
				rig.owners.experience.seed_hunch(StringName(action.id), "gives:%s" % feature, "act", 0.5, 0.0)
	var offers: Array = rig.source.generate()
	var motives: Array = MotiveProjection.of_needs(rig.owners.drives, rig.content.need_set())
	var view: Dictionary = rig.source.surroundings()
	# He remembers where only so many things are. Here he sees all that hangs.
	view["hung"] = _hanging(_pack.scenario.placements)
	var times: Array = []
	var planner
	var found: Array = []
	for round in rounds:
		var started := Time.get_ticks_usec()
		planner = BackwardPlanner.new(ActExpectations.new(rig.owners.experience, rig.content), rig.content, rig.owners.drives, view)
		found = planner.plan(motives, offers)
		times.append((Time.get_ticks_usec() - started) / 1000.0)
	print("things %d, at hand %d, hung %d, offers %d, planned %d, every hunch %s" % [
		rig.owners.entities.entities().size(), view.present.size(), view.hung.size(), offers.size(), found.size(), every_hunch])
	print("  %s" % planner.counts)
	_print_times(times)
	return true


static func _hanging(placements: Array) -> Array:
	return placements.filter(func(placed): return placed.has("related") and RelationTypes.has_trait(StringName(placed.related.relation), RelationType.OUT_OF_REACH)).map(
		func(placed): return [_thing(placed.id), _thing(placed.related.to).key()])


static func _thing(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


## Every thing within his sight, `copies` times over; what hangs on something or lies
## in it goes with its own copy.
static func _crowded(scenario: Dictionary, copies: int) -> Array:
	var placements: Array = scenario.placements
	var around: Array = scenario.wilson_point
	var ids: Array = placements.map(func(placed): return placed.id)
	var result: Array = []
	for copy in copies:
		for placed in placements:
			var next: Dictionary = placed.duplicate(true)
			if copy > 0:
				next = _renamed(next, ids, "_x%d" % copy)
			next["place"] = scenario.wilson_place
			next["point"] = [around[0] + (result.size() % COLUMNS - COLUMNS / 2) * SPACING, around[1] + 1 + (result.size() / COLUMNS) * SPACING]
			result.append(next)
	return result


static func _renamed(value, ids: Array, suffix: String):
	if value is String:
		return value + suffix if ids.has(value) else value
	if value is Array:
		return value.map(func(part): return _renamed(part, ids, suffix))
	if value is Dictionary:
		var result := {}
		for key in value:
			result[key] = _renamed(value[key], ids, suffix)
		return result
	return value
