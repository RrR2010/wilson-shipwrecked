extends SceneTree

## How he paces himself on the first map, without a picture: what he does ends, he
## takes it in, and only then something else begins; something falling holds him until
## it lies still; he never holds more than his hands can; what he puts down stays
## there. A run saved in the middle of any of it goes on exactly as the first one.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const GroundPlan = preload("res://src/infrastructure/spatial/ground_plan.gd")
const SnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const HandRoom = preload("res://src/domain/world/hand_room.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")

const PACK := "res://content/first_island.json"

var _failures: Array[String] = []
var _completed := false
var _pack: Dictionary
var _content
var _maker: Callable


func _init() -> void:
	_pack = ContentPackLoader.read(PACK)
	var loaded = ContentPackLoader.new().load_dictionary(_pack)
	_expect(loaded.ok, "the pack loads: %s" % [loaded.diagnostics])
	if loaded.ok:
		_content = loaded.value
		_maker = GroundPlan.read("res://content/first_island_ground.json").motion_maker()
		_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS island_pacing_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL island_pacing_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_one_thing_after_the_other()
	_breaking_something_moves_him()
	_he_waits_for_what_falls()
	_two_hands()
	_completed = true


func _start(profile: StringName, run_seed: int, drives: Dictionary = {}):
	var rig = ExperienceRig.new(_maker)
	var failure: String = rig.start(_content, ScenarioLayoutLoader.new().load_dictionary(_pack).value, run_seed,
			_content.get_wilson_profile_definition(profile), drives)
	_expect(failure.is_empty(), "the run starts: %s" % failure)
	return rig


func _one_thing_after_the_other() -> void:
	var rig = _start(&"explorer", 5)
	var before := ""
	var at_once := 0
	var moments := {}
	var strolled := false
	var saved := {}
	var copies: Array = []
	for index in 360:
		var tried: Dictionary = _tries(rig)
		rig.step()
		for copy in copies:
			copy[0].step()
			_expect(_state(copy[0]) == _state(rig), "the run saved during %s differs at step %d" % [copy[1], index])
		copies = copies.filter(func(copy): return index < copy[2])
		if not _failures.is_empty():
			return
		var current = rig.owners.current_intention.current()
		var now: String = "" if current == null else String(current.selected_step_id)
		if before != "" and now != "" and now != before and rig.owners.current_intention.wants().all(func(want): return want.reason != &"jumped_from"):
			# Since A2b only what was new to him earns a look: a repeat lets him go straight on.
			var after_it: Dictionary = _tries(rig)
			if after_it.keys().any(func(key): return not tried.has(key)):
				at_once += 1
		before = now
		strolled = strolled or (current != null and current.intention_id.value in [&"stroll", &"look_at_sea", &"look_at_sky", &"admire"])
		var moment = rig.owners.attention.moment()
		if moment != null:
			_expect(rig.runtime.action_execution.active_states().all(func(state):
				return not state.bindings.get_subject(&"actor").equals(RuntimeWorldRef.wilson())), "he does nothing else while something holds him")
			moments[moment.kind] = true
		_expect(HandRoom.taken_by(rig.runtime.world_query, HandRoom.held(rig.runtime.world_query, RuntimeWorldRef.wilson())) <= 2, "he has two hands")
		var what: String = "nothing" if moment == null else String(moment.kind)
		if not saved.has(what) and saved.size() < 4:
			saved[what] = true
			copies.append([rig.restored_copy(), what, index + 30])
	print("moments: %s, at once: %d, leisure: %s" % [moments.keys(), at_once, strolled])
	_expect(at_once == 0, "%d activities began in the step a first try ended" % at_once)
	_expect(moments.has(&"look") and moments.size() >= 3, "he takes things in, in more than one way: %s" % [moments.keys()])


## Hitting something until it gives: annoyed while nothing comes of it, then startled.
func _breaking_something_moves_him() -> void:
	var rig = _start(&"explorer", 1)
	var tool = _thing("stone_1")
	var target = _thing("crate_1")
	rig.step()
	_bring(rig, [tool, target])
	_expect(rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), tool, RuntimeWorldRef.wilson())).ok, "he holds a stone")
	var felt: Array = []
	var broken := false
	for turn in 14:
		_make_him(rig, &"strike", {&"target": target, &"tool": tool}, &"strike_default")
		for index in 5:
			rig.step()
			for state in rig.emotions.active():
				if not felt.has(state.emotion):
					felt.append(state.emotion)
			if not broken and felt.has(&"surprise"):
				broken = true
				_expect(rig.owners.attention.watching != null, "he follows the pieces with his eyes")
		if broken:
			break
	_expect(broken, "it gave in the end")
	var kinds: Array = []
	for index in 14:
		if rig.owners.attention.moment() != null and not kinds.has(rig.owners.attention.moment().kind):
			kinds.append(rig.owners.attention.moment().kind)
		_expect(rig.owners.attention.moment() == null or rig.owners.current_intention.current() == null, "he takes nothing up meanwhile")
		if rig.owners.attention.moment() == null and not kinds.is_empty():
			break
		rig.step()
	print(rig.owners.experience.entries().map(func(entry): return [entry.action, entry.outcomes]))
	print("felt %s, showed %s" % [felt, kinds])
	_expect(kinds.has(&"surprise"), "his surprise shows: %s" % [kinds])
	_expect(felt.has(&"wonder"), "he found something out: %s" % [felt])


func _he_waits_for_what_falls() -> void:
	var rig = _start(&"cautious", 2)
	for index in 4:
		rig.step()
	rig.owners.current_intention.clear(&"test")
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	while not rig.runtime.action_execution.active_states().is_empty() or rig.owners.attention.moment() != null:
		rig.step()
		rig.owners.current_intention.clear(&"test")
	var nut = _thing("coconut_3")
	_bring(rig, [nut])
	rig.step()
	rig.owners.current_intention.clear(&"test")
	var bindings = RoleBinding.new()
	bindings.bind(&"target", nut)
	bindings.bind(&"source", _thing("big_palm_1"))
	rig.composition.orchestrator._happenings.begin_all([WorldEvent.new(DomainId.event_definition(&"came_down"), null, bindings, &"came_down:test")])
	_expect(rig.owners.happenings.left(nut) == 2.0, "it takes the time its event says")
	var copy = rig.restored_copy()
	_make_him(rig, &"take", {&"target": nut}, &"take_default")
	_make_him(copy, &"take", {&"target": nut}, &"take_default")
	for index in 3:
		rig.step()
		copy.step()
		_expect(rig.runtime.action_execution.active_states().is_empty(), "he does not grab what is still falling")
	for index in 6:
		rig.step()
		copy.step()
	_expect(_state(rig) == _state(copy), "a run saved in the middle of the fall ends the same")
	_expect(rig.owners.happenings.happenings().is_empty(), "it lies still in the end")


func _two_hands() -> void:
	var rig = _start(&"stubborn", 3)
	var things: Array = [_thing("coconut_1"), _thing("conch_1"), _thing("stone_1")]
	_bring(rig, things)
	rig.step()
	for thing in things:
		# An act of his own may still be running (he gazes at things since A2): let it end first.
		while rig.owners.attention.moment() != null or rig.runtime.action_execution.active_states().any(func(state):
				return state.bindings.get_subject(&"actor").equals(RuntimeWorldRef.wilson())):
			rig.owners.current_intention.clear(&"test")
			rig.step()
		_make_him(rig, &"take", {&"target": thing}, &"take_default")
		for index in 12:
			rig.step()
			if _holds(rig, thing):
				break
		_expect(_holds(rig, thing), "he has %s" % thing.sort_key())
	_expect(not _holds(rig, things[0]), "the first had to go")
	var where = rig.runtime.world_query.get_runtime_point(things[0])
	_expect(where != null and where.distance_to(rig.owners.wilson_world_state.point) < 1.5, "it lies beside him")
	rig.step()
	var remembered = rig.owners.beliefs.location_entry(things[0])
	_expect(remembered != null and remembered.point != null and remembered.point.distance_to(where) < 0.1, "and he knows where")
	_expect(HandRoom.needed_for(rig.runtime.world_query, _thing("crate_2")) == 2, "a crate takes both hands")


func _holds(rig, thing) -> bool:
	return HandRoom.held(rig.runtime.world_query, RuntimeWorldRef.wilson()).any(func(held): return held.equals(thing))


func _thing(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


## Within his reach.
func _bring(rig, things: Array) -> void:
	var at = rig.owners.wilson_world_state
	for index in things.size():
		_expect(rig.owners.entities.set_place(things[index].id, at.place_id, at.point + Vector2(0.6 + 0.3 * index, 0.4)).ok, "it is here")


func _make_him(rig, intention: StringName, bound: Dictionary, resolution: StringName) -> void:
	var bindings = RoleBinding.new()
	for role in bound:
		bindings.bind(role, bound[role])
	rig.owners.attention.drop_moments()
	rig.owners.current_intention.clear(&"test")
	rig.owners.current_intention.select(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, intention), bindings,
			StringName("made_%s_%d" % [intention, rig.clock]), [ActivityStep.act(resolution, &"target")])


## Every act on a kind he has tried so far, with how often.
func _tries(rig) -> Dictionary:
	var result := {}
	for entry in rig.owners.experience.entries():
		result["%s|%s" % [entry.action, entry.kinds]] = entry.outcomes.duplicate()
	return result


func _state(rig) -> String:
	return "%s %s" % [JSON.stringify(SnapshotService.new().capture_owners(rig.owners)), rig.motion.saved_state()]


func _expect(condition: bool, message: String) -> void:
	if not condition and not _failures.has(message):
		_failures.append(message)
