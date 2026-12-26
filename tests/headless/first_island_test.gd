extends SceneTree

## The first map: its content and ground agree, everything can be walked to, and
## Wilson lives on it, walking around what stands in the way, without being told where
## anything is. A run saved in the middle of a walk goes on exactly as the first one.
##
## A longer soak: --script res://tests/headless/first_island_test.gd -- --seeds=5 --seconds=1200

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

const PACK := "res://content/first_island.json"
const GROUND := "res://content/first_island_ground.json"
const PROFILES: Array[StringName] = [&"explorer", &"cautious", &"stubborn"]
## The longest walk there is takes under this; a walk that lasts longer is stuck.
const LONGEST_WALK := 60.0
const RESTORE_AT := 90.0
const RESTORED_FOR := 40.0

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS first_island_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL first_island_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var options := {"seeds": 2, "seconds": 400.0}
	for arg in OS.get_cmdline_user_args():
		var pair := arg.trim_prefix("--").split("=")
		if pair.size() == 2 and options.has(pair[0]):
			options[pair[0]] = float(pair[1])
	var pack: Dictionary = ContentPackLoader.read(PACK)
	var content = ContentPackLoader.new().load_dictionary(pack)
	_expect(content.ok, "the pack loads: %s" % [content.diagnostics])
	var plan = GroundPlan.read(GROUND)
	_expect(plan != null, "the ground loads")
	if not _failures.is_empty():
		return
	_everything_stands_in_its_region(pack)
	_everything_can_be_reached(pack, plan)
	var maker: Callable = plan.motion_maker()
	for run_seed in range(1, int(options.seeds) + 1):
		_lives(content.value, pack, maker, PROFILES[(run_seed - 1) % PROFILES.size()], run_seed, options.seconds)
	_completed = true


func _everything_stands_in_its_region(pack: Dictionary) -> void:
	for thing in pack.scenario.placements:
		var at := _vector(thing.point)
		var nearest = null
		for place in pack.places:
			if nearest == null or at.distance_to(_vector(place.point)) < at.distance_to(_vector(nearest.point)):
				nearest = place
		_expect(nearest.id == thing.place, "%s stands in %s, its region says %s" % [thing.id, nearest.id, thing.place])


func _everything_can_be_reached(pack: Dictionary, plan) -> void:
	var ground = plan.walk_ground()
	var solids: Array = []
	for thing in pack.scenario.placements:
		if plan.solid.has(thing.type):
			solids.append([_vector(thing.point), float(plan.solid[thing.type])])
	ground.set_solids(solids)
	var from := _vector(pack.places[0].point)
	for thing in pack.scenario.placements + pack.places:
		var to := _vector(thing.point)
		var way: PackedVector2Array = ground.route(from, to)
		var radius: float = plan.solid.get(thing.get("type", ""), 0.0)
		_expect(not way.is_empty() and way[-1].distance_to(to) < radius + 1.5, "%s can be walked to" % thing.id)


func _lives(content, pack: Dictionary, maker: Callable, profile: StringName, run_seed: int, seconds: float) -> void:
	var name := "%s seed %d" % [profile, run_seed]
	var rig = ExperienceRig.new(maker)
	var failure: String = rig.start(content, ScenarioLayoutLoader.new().load_dictionary(pack).value, run_seed,
			content.get_wilson_profile_definition(profile), {})
	_expect(failure.is_empty(), "%s starts: %s" % [name, failure])
	if not failure.is_empty():
		return
	var actor = preload("res://src/domain/core/runtime_world_ref.gd").wilson()
	var walking := 0.0
	var longest := 0.0
	var blocked := 0
	var walked := 0.0
	var relieved := {}
	var loaded = null
	var before: Dictionary = {}
	var loaded_until := -1.0
	for index in int(seconds / ExperienceRig.STEP_SECONDS):
		var time: float = index * ExperienceRig.STEP_SECONDS
		if loaded_until < 0.0 and time >= RESTORE_AT and rig.motion.get_status(actor) == MotionPort.MotionStatus.MOVING:
			loaded = rig.restored_copy()
			loaded_until = time + RESTORED_FOR
			_expect(loaded != null, "%s loads in the middle of a walk" % name)
		rig.step()
		if loaded != null:
			loaded.step()
			if _state(rig) != _state(loaded):
				_expect(false, "%s: the loaded run differs at %.1f s" % [name, time])
				loaded = null
			elif time > loaded_until:
				loaded = null
		var status: int = rig.motion.get_status(actor)
		walking = walking + ExperienceRig.STEP_SECONDS if status == MotionPort.MotionStatus.MOVING else 0.0
		longest = maxf(longest, walking)
		if status in [MotionPort.MotionStatus.BLOCKED, MotionPort.MotionStatus.ROUTE_INVALID] and rig.motion.saved_state().goal != before.get("blocked"):
			before["blocked"] = rig.motion.saved_state().goal
			blocked += 1
		var way: PackedVector2Array = rig.motion.walked()
		for turn in range(1, way.size()):
			walked += way[turn].distance_to(way[turn - 1])
		for need in [&"hunger", &"thirst"]:
			var value: float = rig.owners.drives.value(need)
			if value < before.get(need, 1.0) - 0.04:
				relieved[need] = int(relieved.get(need, 0)) + 1
			before[need] = value
	print("%s: walked %.0f m, longest walk %.1f s, blocked %d, relieved %s, body %.2f" % [
		name, walked, longest, blocked, relieved, rig.owners.wilson_body_state.vitality])
	_expect(longest < LONGEST_WALK, "%s: a walk lasted %.1f s" % [name, longest])
	_expect(blocked == 0, "%s: %d walks had no way" % [name, blocked])
	_expect(walked > seconds / 10.0, "%s: walked only %.0f m" % [name, walked])
	_expect(relieved.has(&"hunger") and relieved.has(&"thirst"), "%s: found food and water: %s" % [name, relieved])
	_expect(rig.owners.wilson_body_state.vitality > 0.5, "%s: his body fell to %.2f" % [name, rig.owners.wilson_body_state.vitality])
	_expect(loaded_until > 0.0, "%s: was saved in the middle of a walk" % name)


func _state(rig) -> String:
	return "%s %s" % [JSON.stringify(SimulationSnapshotService.new().capture_owners(rig.owners)), rig.motion.saved_state()]


func _vector(pair: Array) -> Vector2:
	return Vector2(pair[0], pair[1])


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
