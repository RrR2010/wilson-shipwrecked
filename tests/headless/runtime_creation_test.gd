extends SceneTree

## Runtime create and destroy (#151): finite stock spent by content, by-products of a
## transformation, destruction, and seeded growth with derived ids and population caps.
## Wilson learns about what appears, changes or ends only by perceiving it.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const CapabilityInteractionReport = preload("res://src/domain/content/capability_interaction_report.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/runtime_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const TESTS := 9

var _failures: Array[String] = []
var _completed := false
var _finished := 0
var _runs := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS runtime_creation_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL runtime_creation_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_loader_rejects_bad_rules()
	_splitting_leaves_two_halves_that_share_the_water()
	_stock_is_finite_and_the_shell_remains()
	_destroying_ends_a_thing_but_keeps_its_identity()
	_growth_is_capped_and_replays()
	_growth_is_partition_invariant_and_bounded_over_a_long_run()
	_growth_survives_a_load()
	_wilson_learns_of_new_and_ended_things_only_by_perceiving()
	_the_report_counts_creation()
	_completed = _finished == TESTS


func _loader_rejects_bad_rules() -> void:
	var loaded = ContentPackLoader.new().load_dictionary(_pack())
	_expect(loaded.ok, "the fixture loads: %s" % str(loaded.diagnostics))
	var cases: Array = [
		["growth without a per-host cap", func(p): p.growth[0].erase("max_per_host")],
		["growth without a per-place cap", func(p): p.growth[0].erase("max_per_place")],
		["zero cap", func(p): p.growth[0].max_per_host = 0],
		["fractional cap", func(p): p.growth[0].max_per_place = 1.5],
		["unbounded cap", func(p): p.growth[0].max_per_place = 100000],
		["unknown product", func(p): p.growth[0].product = "nothing"],
		["no period", func(p): p.growth[0].seconds_per_attempt = 0],
		["chance without a cycle property", func(p): p.growth[0].erase("cycle_property")],
		["unknown progress property", func(p): p.growth[0].progress_property = "nowhere"],
		["unknown growth field", func(p): p.growth[0]["maximum"] = 3],
		["requirement about another role", func(p): p.growth[0].requirement.role = "target"],
		["condition no weather provides", func(p): p.growth[0].conditions[0].condition = "snow"],
		["by-product of the source kind", func(p): p.transformations[0].by_products[0].result = "coconut"],
		["by-product chain back to the source", func(p): p.transformations.append(
			{"id": "regrow", "source": "coconut_half", "trigger": "regrow", "result": "coconut", "quantity": "copy",
			"properties": {"portions": "drop"}, "relations": {"held_by": "keep", "grows_on": "keep"}})],
		["unknown by-product", func(p): p.transformations[0].by_products[0].result = "nothing"],
		["by-product without quantity", func(p): p.transformations[0].by_products[0].erase("quantity")],
		["remainder on the thing itself", func(p): p.transformations[0].quantity = "remainder"],
		["two remainders", func(p): p.transformations[0].by_products.append({"result": "coconut_half", "quantity": "remainder"})],
		["by-product without a property policy", func(p):
			p.resolutions[4].effects.push_front({"kind": "set_property", "subject_role": "target", "property": "dryness", "value": 1.0})
			p.transformations[0]["properties"] = {"dryness": "copy"}],
		["change of an unknown property", func(p): p.resolutions[2].effects[0].property = "nowhere"],
		["change on a role the action lacks", func(p): p.resolutions[3].effects[0].subject_role = "other"],
		["a later effect on the destroyed thing", func(p): p.resolutions[3].effects.append({"kind": "detach", "subject_role": "target", "relation": "grows_on"})],
		["fractional quantity change", func(p): p.resolutions[1].effects[0].delta = -0.5],
	]
	for case in cases:
		var pack := _pack()
		case[1].call(pack)
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects: %s" % case[0])
	_finished += 1


func _splitting_leaves_two_halves_that_share_the_water() -> void:
	var ids: Array = []
	for attempt in range(2):
		var rig = _rig()
		if rig == null:
			return
		rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _ref(&"coconut_1"), RuntimeWorldRef.wilson()))
		var result = _apply(rig, &"coconut_1", ActionEffect.transform(&"target", &"split"))
		_expect(result.ok, "splitting commits: %s" % str(result.diagnostics))
		var halves := _of_type(rig, &"coconut_half")
		_expect_equal(halves.size(), 2, "two halves")
		if halves.size() != 2:
			return
		ids.append(halves.map(func(entity): return entity.id.value))
		var born = halves.filter(func(entity): return entity.id.value != &"coconut_1")[0]
		var kept = rig.owners.entities.get_entity(DomainId.entity(&"coconut_1"))
		_expect_equal([int(kept.quantity), int(born.quantity)], [2, 2], "half the water each")
		_expect_equal(born.place_id.value, &"beach", "born where the source is")
		_expect(rig.runtime.world_query.find_relations(null, RuntimeWorldRef.entity(born.id)).is_empty(), "the new half is loose")
		_expect_equal(rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(&"coconut_1")).size(), 1, "he still holds the first")
		_expect_equal(_property(rig, born.id.value, &"portions"), 3, "with its own pulp")
		_expect(_apply(rig, born.id.value, _change(&"portions", -1)).ok, "eating one")
		_expect_equal([int(_property(rig, born.id.value, &"portions")), int(_property(rig, &"coconut_1", &"portions"))], [2, 3], "leaves the other")
	_expect_equal(ids[0], ids[1], "the same ids on replay")

	var odd = _rig(func(pack): pack.scenario.placements[0].quantity = 3.0)
	if odd == null:
		return
	_expect(_apply(odd, &"coconut_1", ActionEffect.transform(&"target", &"split")).ok, "odd stock splits")
	var amounts: Array = _of_type(odd, &"coconut_half").map(func(entity): return float(entity.quantity))
	amounts.sort()
	_expect_equal(amounts, [1.0, 2.0], "whole units, nothing lost or made")
	_finished += 1


func _stock_is_finite_and_the_shell_remains() -> void:
	var rig = _rig(func(pack): pack.scenario.placements = [{"id": "half_1", "type": "coconut_half", "place": "beach", "quantity": 1}])
	if rig == null:
		return
	for meal in range(3):
		_expect(_attemptable(rig, "eat", &"half_1"), "meal %d can start" % meal)
		_expect(_commit_action(rig, "eat", &"half_1").ok, "meal %d commits" % meal)
	_expect_equal(_property(rig, &"half_1", &"portions"), 0.0, "the pulp is gone")
	_expect(not _attemptable(rig, "eat", &"half_1"), "no more meals")
	_expect(not _apply(rig, &"half_1", _change(&"portions", -1)).ok, "the World refuses to go below empty")
	_expect(rig.runtime.world_query.has_authored_capability(_ref(&"half_1"), DomainId.capability(&"container")), "the shell is still a container")
	_expect(_commit_action(rig, "drink", &"half_1").ok, "the water is a stock of its own")
	_expect_equal(rig.owners.entities.get_quantity(DomainId.entity(&"half_1")), 0, "and finite")
	_expect(not _attemptable(rig, "drink", &"half_1"), "no more water")
	_finished += 1


func _destroying_ends_a_thing_but_keeps_its_identity() -> void:
	var rig = _rig(func(pack): pack.scenario.placements = [
		{"id": "log_1", "type": "log", "place": "beach"},
		{"id": "mushroom_1", "type": "mushroom", "place": "beach"},
	])
	if rig == null:
		return
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"grows_on"), _ref(&"mushroom_1"), _ref(&"log_1")))
	rig.owners.drives.set_value(&"hunger", 0.8)
	_expect(_commit_action(rig, "swallow", &"mushroom_1").ok, "swallowing commits")
	var entity = rig.owners.entities.get_entity(DomainId.entity(&"mushroom_1"))
	_expect(entity != null and entity.lifecycle == EntityInstance.Lifecycle.DESTROYED, "identity stays, lifecycle ends")
	_expect(rig.runtime.world_query.find_relations(null, _ref(&"mushroom_1")).is_empty(), "no relation survives")
	_expect(not _attemptable(rig, "swallow", &"mushroom_1"), "nothing can be done with it")
	_expect(not _apply(rig, &"mushroom_1", ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")).ok, "nor done to it")
	var taken = _rig()
	if taken == null:
		return
	_grow(taken, 400.0)
	var grown := _of_type(taken, &"mushroom")
	_expect(not grown.is_empty(), "something grew")
	if grown.is_empty():
		return
	_expect(_commit_action(taken, "take", grown[0].id.value).ok, "picking commits")
	var relations: Array = taken.runtime.world_query.find_relations(null, RuntimeWorldRef.entity(grown[0].id))
	_expect_equal(relations.map(func(relation): return relation.relation_type.value), [&"held_by"], "picked off the log")
	_finished += 1


func _growth_is_capped_and_replays() -> void:
	var histories: Array = []
	for attempt in range(2):
		var rig = _rig()
		if rig == null:
			return
		_grow(rig, 1000.0)
		var grown := _of_type(rig, &"mushroom")
		_expect_equal(grown.size(), 4, "the place cap holds")
		for host in [&"log_1", &"log_2"]:
			_expect(_on(rig, host) <= 3, "the host cap holds")
		histories.append(grown.map(func(entity): return [entity.id.value, _host_of(rig, entity)]))
		# A freed slot is filled by a new individual, never by the old id.
		var gone: StringName = grown[0].id.value
		_expect(_apply(rig, gone, ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")).ok, "one is destroyed")
		_grow(rig, 400.0)
		_expect_equal(_of_type(rig, &"mushroom").size(), 4, "regrown to the cap")
		_expect(rig.owners.entities.get_entity(DomainId.entity(gone)).lifecycle == EntityInstance.Lifecycle.DESTROYED, "the old one stays gone")
	_expect_equal(histories[0], histories[1], "replay gives the same ids on the same hosts")

	var one = _rig(func(pack): pack.scenario.placements = [{"id": "log_1", "type": "log", "place": "beach"}])
	var dry = _rig()
	if one == null or dry == null:
		return
	_grow(one, 1000.0)
	_expect_equal(_of_type(one, &"mushroom").size(), 3, "one host stops at its own cap")
	for host in [&"log_1", &"log_2"]:
		dry.owners.entities.set_property_override(DomainId.entity(host), DomainId.property(&"dryness"), 0.9)
	_grow(dry, 1000.0)
	_expect(_of_type(dry, &"mushroom").is_empty(), "nothing grows on a dry log")
	_finished += 1


func _growth_is_partition_invariant_and_bounded_over_a_long_run() -> void:
	var long = _rig()
	var short = _rig()
	if long == null or short == null:
		return
	# 70 s is mid-attempt, below the cap.
	for seconds in [70.0, 130.0, 400.0]:
		long.runtime.world_advance.advance(seconds, _context(seconds))
		for index in range(int(seconds)):
			short.runtime.world_advance.advance(1.0, _context(1.0))
		_expect_equal(_growth_state(long), _growth_state(short), "one long advance equals many short ones at %s" % seconds)
	var rig = _rig()
	for round in range(30):
		_grow(rig, 200.0)
		for entity in _of_type(rig, &"mushroom").slice(0, 2):
			_apply(rig, entity.id.value, ActionEffect.new(ActionEffect.Kind.DESTROY, &"target"))
		_expect(_of_type(rig, &"mushroom").size() <= 4, "never above the cap")
	_expect(rig.owners.entities.entities().size() <= 4 + 30 * 2 + 4, "records grow only with things ended")
	_expect(rig.owners.relations.find_relations().size() <= 4, "no relation is left behind")
	_finished += 1


func _growth_survives_a_load() -> void:
	var straight = _rig()
	var saved = _rig()
	if straight == null or saved == null:
		return
	_grow(straight, 70.0)
	_grow(saved, 70.0)
	var restored = saved.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_grow(straight, 500.0)
	_grow(restored, 500.0)
	_expect_equal(_growth_state(restored), _growth_state(straight), "a loaded run grows the same things")
	_finished += 1


func _wilson_learns_of_new_and_ended_things_only_by_perceiving() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_grow(rig, 400.0)
	var grown := _of_type(rig, &"mushroom")
	_expect(not grown.is_empty(), "something grew")
	if grown.is_empty():
		return
	var newborn = RuntimeWorldRef.entity(grown[0].id)
	_expect_equal(rig.believed().kind_of(newborn), &"", "not known before a look")
	_look(rig)
	_expect_equal(rig.believed().kind_of(newborn), &"mushroom", "known once seen")
	# Ended while he is elsewhere.
	rig.owners.wilson_world_state.place_id = DomainId.place(&"cave")
	_expect(_apply(rig, grown[0].id.value, ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")).ok, "destroyed out of sight")
	_look(rig)
	_expect_equal(rig.believed().kind_of(newborn), &"mushroom", "still there to him")
	rig.owners.wilson_world_state.place_id = DomainId.place(&"beach")
	_look(rig)
	_expect_equal(rig.believed().kind_of(newborn), &"", "gone once he looks")
	_expect(rig.believed().property_value(newborn, &"edible") != true, "with nothing to do with it")

	# Pulp is something he sees running out.
	var eater = _rig(func(pack): pack.scenario.placements = [{"id": "half_1", "type": "coconut_half", "place": "beach", "quantity": 1}])
	if eater == null:
		return
	_look(eater)
	_expect(_acts(eater).has("eat half_1"), "eating is offered")
	for meal in range(3):
		_expect(_apply(eater, &"half_1", _change(&"portions", -1)).ok, "meal")
		_look(eater)
	_expect_equal(float(eater.believed().property_value(_ref(&"half_1"), &"portions")), 0.0, "he sees it is empty")
	_expect(not _acts(eater).has("eat half_1"), "and does not try to eat it: %s" % str(_acts(eater).keys()))
	_finished += 1


func _the_report_counts_creation() -> void:
	var content = ContentPackLoader.new().load_dictionary(_pack()).value
	var report: Dictionary = CapabilityInteractionReport.analyse(content)
	_expect_equal(report.counts.growth_rules, 1, "the growth rule is counted")
	for flag in report.flags:
		_expect(not (flag.kind == "isolated_entity" and flag.subject in ["entity:mushroom", "entity:log", "entity:coconut_half"]), "created things are connected: %s" % str(flag))
	_finished += 1


# --- helpers ------------------------------------------------------------------

func _pack() -> Dictionary:
	var pack = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	return pack


func _rig(change_pack: Callable = Callable()):
	var pack := _pack()
	if change_pack.is_valid():
		change_pack.call(pack)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	return rig if failure.is_empty() else null


func _ref(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _change(property_name: StringName, delta: float):
	return ActionEffect.change_property(&"target", DomainId.property(property_name), delta)


func _apply(rig, target: StringName, effect):
	_runs += 1
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(target))
	return rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		StringName("direct_%d" % _runs), DomainId.action(&"strike"), bindings, [effect], DomainId.event_definition(&"split_open")
	))


func _bindings(target: StringName):
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"target", _ref(target))
	return bindings


func _attemptable(rig, action_name: String, target: StringName) -> bool:
	return rig.runtime.action_attemptability.query(rig.content.get_action_definition(DomainId.action(StringName(action_name))), _bindings(target)).attemptable


## Runs one action to its commit and applies the outcome.
func _commit_action(rig, action_name: String, target: StringName):
	_runs += 1
	var run := StringName("run_%d" % _runs)
	var started = rig.runtime.action_execution.start(
		run, rig.content.get_action_definition(DomainId.action(StringName(action_name))),
		rig.content.get_action_resolution_definition(StringName("%s_default" % action_name)), _bindings(target)
	)
	_expect(started != null, "%s starts" % action_name)
	return rig.runtime.world_commands.apply_outcome(rig.runtime.action_execution.advance(run, 5.0).new_outcome)


func _context(seconds: float):
	return SimulationStepContext.new(&"grow", seconds, 100.0, null, [])


func _grow(rig, seconds: float) -> void:
	rig.runtime.world_advance.advance(seconds, _context(seconds))


func _of_type(rig, type_name: StringName) -> Array:
	return rig.owners.entities.entities().filter(func(entity):
		return entity.type_id.value == type_name and entity.lifecycle == EntityInstance.Lifecycle.ACTIVE)


func _host_of(rig, entity) -> StringName:
	var relations: Array = rig.runtime.world_query.find_relations(DomainId.relation_type(&"grows_on"), RuntimeWorldRef.entity(entity.id))
	return &"" if relations.is_empty() else relations[0].object.id.value


func _on(rig, host: StringName) -> int:
	return rig.runtime.world_query.find_relations(DomainId.relation_type(&"grows_on"), null, _ref(host)).size()


func _growth_state(rig) -> Array:
	var state: Array = _of_type(rig, &"mushroom").map(func(entity): return [String(entity.id.value), String(_host_of(rig, entity))])
	for host in [&"log_1", &"log_2"]:
		state.append(snappedf(float(_property(rig, host, &"growth_progress") if _property(rig, host, &"growth_progress") != null else 0.0), 0.000001))
		state.append(int(_property(rig, host, &"growth_cycle") if _property(rig, host, &"growth_cycle") != null else 0))
	return state


func _property(rig, id: StringName, property_name: StringName):
	return rig.runtime.world_query.get_instance_property(_ref(id), DomainId.property(property_name))


func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"tool"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
