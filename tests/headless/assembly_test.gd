extends SceneTree

## Assembly (#153): content declares a host and its slots; parts keep identity,
## material and wear; the host takes its capabilities from them; a destroyed or
## broken essential part takes it apart; Wilson learns of it only by perception.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DynamicProcessStore = preload("res://src/domain/world/dynamic_process_store.gd")
const DynamicProcessInstance = preload("res://src/domain/world/dynamic_process_instance.gd")
const DynamicProcessDefinition = preload("res://src/domain/world/dynamic_process_definition.gd")
const DynamicProcessAdvanceService = preload("res://src/domain/world/dynamic_process_advance_service.gd")
const EnvironmentalResponseDefinition = preload("res://src/domain/world/environmental_response_definition.gd")
const EnvironmentalResponseAdvanceService = preload("res://src/domain/world/environmental_response_advance_service.gd")
const CapabilityInteractionReport = preload("res://src/domain/content/capability_interaction_report.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/assembly_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const HOST := &"pole_1~hatchet_assembly~1"

var _failures: Array[String] = []
var _completed := false
var _finished := 0
var _runs := 0


class Rain:
	func condition(_id: StringName, fallback: float = 0.0) -> float:
		return fallback


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS assembly_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL assembly_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_loader_rejects_bad_assemblies()
	_assembling_makes_a_host_from_its_parts()
	_an_optional_part_comes_and_goes()
	_destroying_an_essential_part_takes_it_apart()
	_a_detached_part_leaves_it_incomplete()
	_use_wears_and_breaks_the_parts()
	_a_broken_part_takes_it_apart()
	_wrong_and_bound_parts_are_refused()
	_a_second_object_uses_the_same_rules()
	_wilson_builds_it_and_learns_it_by_sight()
	_the_report_counts_what_a_host_provides()
	_a_part_carried_from_elsewhere_is_where_its_carrier_is()
	_completed = _finished == 12


func _loader_rejects_bad_assemblies() -> void:
	var loaded = ContentPackLoader.new().load_dictionary(_pack())
	_expect(loaded.ok, "the fixture loads: %s" % str(loaded.diagnostics))
	var cases: Array = [
		["unknown host", func(p): p.assemblies[0].host = "nothing"],
		["two assemblies on one host", func(p): p.assemblies[1].host = "tool_improvised_hatchet"],
		["host with a material", func(p): p.entities[6]["material"] = "wood"],
		["no essential slot", func(p): for slot in p.assemblies[1].slots: slot["optional"] = true],
		["unknown provided capability", func(p): p.assemblies[0].slots[0].provides.capabilities = ["flying"]],
		["unknown provided property", func(p): p.assemblies[0].slots[1].provides.properties = ["nowhere"]],
		["socket not named as one", func(p): p.assemblies[0].slots[0].socket = "handle"],
		["shared socket", func(p): p.assemblies[0].slots[0].socket = "SOCKET_BINDING"],
		["assemble into an unknown slot", func(p): p.resolutions[1].outcomes[0].effects[0].parts = {"nowhere": "handle"}],
		["assemble a role the action lacks", func(p): p.resolutions[1].outcomes[0].effects[0].parts.handle = "other"],
		["assemble without an essential slot", func(p): p.resolutions[1].outcomes[0].effects[0].parts.erase("head")],
		["assemble with nothing to fall back to", func(p): p.resolutions[1] = {
			"id": "bind_tool_default", "action": "bind_tool", "duration": 1.0, "commit_fraction": 0.5, "event": "assembled",
			"effects": p.resolutions[1].outcomes[0].effects}],
		["aim at a slot no assembly has", func(p): for r in p.resolutions: if r.id == "bash_default": r.effects[0].part = "nowhere"],
		["aim a relation at a part", func(p): p.resolutions[0].effects[0]["part"] = "head"],
		["a host that transforms", func(p): p.transformations[0].source = "food_skewer"],
		["no policy for the binding a part holds", func(p): p.transformations[0].relations.erase("attached_to")],
		["no input left to derive from", func(p): for input in p.property_derivations[0].inputs: input["optional"] = true],
	]
	for case in cases:
		var pack := _pack()
		case[1].call(pack)
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects: %s" % case[0])
	_finished += 1


func _assembling_makes_a_host_from_its_parts() -> void:
	var rig = _rig()
	if rig == null:
		return
	_wear(rig, &"head_1", "hardness", 0.6)
	var head = rig.owners.entities.get_entity(DomainId.entity(&"head_1"))
	var result = _build(rig)
	_expect(result.ok, "assembles: %s" % str(result.diagnostics))
	var host = rig.owners.entities.get_entity(DomainId.entity(HOST))
	_expect(host != null and host.type_id.value == &"tool_improvised_hatchet", "a host entity of the declared kind")
	if host == null:
		return
	_expect_equal(host.place_id.value, &"beach", "where the parts were")
	_expect(rig.owners.entities.get_entity(DomainId.entity(&"head_1")) == head, "the head is the same entity")
	_expect_equal(head.type_id.value, &"tool_head_sharp_stone", "of its own kind and material")
	_expect(rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(&"head_1")).is_empty(), "no longer held")
	for capability in [&"graspable", &"cutting_edge", &"impact_surface"]:
		_expect(_has(rig, HOST, capability), "takes %s from a part" % capability)
	_expect(not _has(rig, HOST, &"binding_component"), "takes nothing its slots do not provide")
	_expect_equal(_property(rig, HOST, &"hardness"), 0.6, "the worn head shows through")
	_expect_float(_derived(rig, HOST, &"stability"), 0.8, "stability from the binding alone")
	_wear(rig, &"head_1", "hardness", 0.3)
	_expect_equal(_property(rig, HOST, &"hardness"), 0.3, "later wear shows through too")

	var parts: Array = rig.runtime.world_query.assembly_parts(_ref(HOST))
	_expect_equal(parts.map(func(part): return "%s@%s=%s/%s" % [part.slot_id.value, part.socket, part.part.id.value, part.material_id.value]), [
		"binding@SOCKET_BINDING=rope_1/fiber", "handle@SOCKET_HANDLE=pole_1/wood", "head@SOCKET_TOOL_HEAD=head_1/stone",
	], "each part says where it attaches")
	print("assembled: %s" % str(result.mutation_results[0].value))

	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_expect(_has(restored, HOST, &"cutting_edge"), "still one tool after a load")
	_expect_equal(restored.runtime.world_query.assembly_parts(_ref(HOST)).size(), 3, "with its parts")
	_expect_equal(_property(restored, HOST, &"hardness"), 0.3, "and their wear")
	_finished += 1


func _an_optional_part_comes_and_goes() -> void:
	var rig = _rig()
	if rig == null:
		return
	_wear(rig, &"rope_1", "binding_integrity", 0.3)
	_build(rig)
	_expect_float(_derived(rig, HOST, &"stability"), 0.3, "weak binding")
	_expect_equal(_act(rig, "lash", {&"target": HOST, &"wrap": &"vine_1"}), &"lashed", "the wrap goes on")
	_expect_float(_derived(rig, HOST, &"stability"), 0.8, "the reinforcement steadies it")
	_expect(_destroy(rig, &"vine_1").ok, "the wrap is destroyed")
	_expect(_alive(rig, HOST), "it stays whole")
	_expect(_has(rig, HOST, &"cutting_edge"), "and still cuts")
	_expect_float(_derived(rig, HOST, &"stability"), 0.3, "only the wrap's effect is gone")
	_finished += 1


func _destroying_an_essential_part_takes_it_apart() -> void:
	var rig = _rig()
	if rig == null:
		return
	_wear(rig, &"pole_1", "structural_integrity", 0.4)
	_build(rig)
	_act(rig, "lash", {&"target": HOST, &"wrap": &"vine_1"})
	# Held, so it is wherever Wilson is, whatever its stored place says.
	# Held, so it is wherever Wilson is, whatever its stored place says.
	rig.owners.entities.set_place(DomainId.entity(HOST), DomainId.place(&"grove"))
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _ref(HOST), RuntimeWorldRef.wilson()))
	# The wear of use names a part by its slot, not the part's id.
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(HOST))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"shatter", DomainId.action(&"chop"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DESTROY, &"target").on_part(DomainId.assembly_slot(&"head"))],
		DomainId.event_definition(&"struck")
	))
	_expect(result.ok, "commits: %s" % str(result.diagnostics))
	_expect(not _alive(rig, &"head_1"), "the head is destroyed")
	_expect(not _alive(rig, HOST), "the tool is no more")
	_expect(rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(HOST)).is_empty(), "nothing holds a thing that is gone")
	for part in [&"pole_1", &"rope_1", &"vine_1"]:
		_expect(_alive(rig, part), "%s survives" % part)
		_expect(rig.runtime.world_query.find_relations(DomainId.relation_type(&"attached_to"), _ref(part)).is_empty(), "%s is loose" % part)
		_expect_equal(rig.owners.entities.get_entity(DomainId.entity(part)).place_id.value, &"beach", "%s lies where the tool was" % part)
	_expect_equal(_property(rig, &"pole_1", &"structural_integrity"), 0.4, "its wear is kept")
	var detached: Array = []
	for mutation in result.mutation_results:
		if mutation.code == &"entity_destroyed_apart":
			detached = mutation.value
	_expect_equal(detached.map(func(part): return "%s@%s=%s" % [part.slot_id.value, part.socket, part.part.id.value]), [
		"binding@SOCKET_BINDING=rope_1", "handle@SOCKET_HANDLE=pole_1", "head@SOCKET_TOOL_HEAD=head_1", "reinforcement@SOCKET_ATTACHMENT_01=vine_1",
	], "the break tells where each part came from")

	# The other direction: the survivors and a new head make a tool again.
	rig.owners.entities.add_entity(EntityInstance.new(DomainId.entity(&"head_2"), DomainId.entity_type(&"tool_head_sharp_stone"), DomainId.place(&"beach")))
	_expect(_build(rig, &"head_2").ok, "rebuilt")
	_expect(_alive(rig, &"pole_1~hatchet_assembly~2"), "as a new tool")
	_expect_equal(_property(rig, &"pole_1", &"structural_integrity"), 0.4, "with the worn handle")
	_finished += 1


func _a_detached_part_leaves_it_incomplete() -> void:
	var rig = _rig()
	if rig == null:
		return
	_build(rig)
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(&"rope_1"))
	var loosen = ActionOutcome.new(
		&"loosen", DomainId.action(&"chop"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DETACH, &"target", DomainId.relation_type(&"attached_to"))],
		DomainId.event_definition(&"struck")
	)
	_expect(rig.runtime.world_commands.apply_outcome(loosen).ok, "comes loose")
	_expect(_alive(rig, HOST), "the tool waits for repair")
	_expect(not _has(rig, HOST, &"cutting_edge"), "but it is no tool meanwhile")
	_expect_equal(_property(rig, HOST, &"hardness"), null, "nor hard")
	_expect(_destroy(rig, &"vine_1").ok, "an unrelated loss")
	_expect(_alive(rig, HOST), "still waiting")
	var repair = RoleBinding.new()
	repair.bind(&"target", _ref(HOST))
	repair.bind(&"wrap", _ref(&"rope_1"))
	var attach = ActionEffect.new(ActionEffect.Kind.CREATE_RELATION, &"wrap", DomainId.relation_type(&"attached_to"), DomainId.assembly_slot(&"binding"), &"target")
	_expect(rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"repair", DomainId.action(&"lash"), repair, [attach], DomainId.event_definition(&"lashed")
	)).ok, "rebound")
	_expect(_has(rig, HOST, &"cutting_edge"), "a tool again")
	_finished += 1


func _use_wears_and_breaks_the_parts() -> void:
	var rig = _rig()
	if rig == null:
		return
	_build(rig)
	_expect_equal(_act(rig, "chop", {&"target": HOST}), &"default", "chops")
	_expect_float(_property(rig, &"head_1", &"sharpness"), 0.6, "the wear of use lands on the head")
	_expect_float(_property(rig, HOST, &"sharpness"), 0.6, "and shows on the tool")
	_expect(not rig.owners.entities.get_entity(DomainId.entity(HOST)).has_property_override(DomainId.property(&"sharpness")), "not on the whole")
	_expect_equal(_act(rig, "bash", {&"target": HOST}), &"default", "bashes")
	_expect(not _alive(rig, &"head_1") and not _alive(rig, HOST), "the head shattered and took the tool apart")
	_expect(_alive(rig, &"pole_1") and _alive(rig, &"rope_1"), "the rest is kept")

	# The World's own wear reaches the part once, never a copy on the whole.
	rig = _rig()
	_build(rig)
	var sharpness = DomainId.property(&"sharpness")
	var store = DynamicProcessStore.new()
	store.add(DynamicProcessInstance.new(&"rust", &"rusting", _ref(HOST)))
	DynamicProcessAdvanceService.new(
		store, [DynamicProcessDefinition.new(&"rusting", sharpness, -0.1, 0.0, 1.0)], rig.runtime.world_query, rig.owners.entities
	).advance(1.0)
	_expect_float(_property(rig, &"head_1", &"sharpness"), 0.7, "a process on the tool wears the head")
	var host = rig.owners.entities.get_entity(DomainId.entity(HOST))
	_expect(not host.has_property_override(sharpness), "not the whole")
	EnvironmentalResponseAdvanceService.new(
		Rain.new(), rig.runtime.world_query, rig.owners.entities,
		[EnvironmentalResponseDefinition.new(&"blunting", &"rain", sharpness, -0.1, 0.0, 1.0)]
	).advance(1.0, {&"rain": 1.0})
	_expect_float(_property(rig, &"head_1", &"sharpness"), 0.6, "weather wears the head once")
	_expect(not host.has_property_override(sharpness), "and still not the whole")
	_finished += 1


func _a_broken_part_takes_it_apart() -> void:
	var rig = _rig()
	if rig == null:
		return
	_build(rig)
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(&"head_1"))
	var crack = ActionOutcome.new(
		&"crack", DomainId.action(&"chop"), bindings, [ActionEffect.transform(&"target", &"crack")], DomainId.event_definition(&"struck")
	)
	var result = rig.runtime.world_commands.apply_outcome(crack)
	_expect(result.ok, "cracks: %s" % str(result.diagnostics))
	_expect(_alive(rig, &"head_1"), "the broken piece remains as what it now is")
	_expect(not _alive(rig, HOST), "no slot takes it, so the tool comes apart")
	for part in [&"head_1", &"pole_1", &"rope_1"]:
		_expect(rig.runtime.world_query.find_relations(DomainId.relation_type(&"attached_to"), _ref(part)).is_empty(), "%s is loose" % part)
	_finished += 1


func _wrong_and_bound_parts_are_refused() -> void:
	var rig = _rig()
	if rig == null:
		return
	# A part nobody holds lies where its own place says.
	_hold(rig, [&"pole_1", &"rope_1"])
	rig.owners.entities.set_place(DomainId.entity(&"head_1"), DomainId.place(&"grove"))
	var parts := RoleBinding.new()
	for role in [[&"handle", &"pole_1"], [&"head", &"head_1"], [&"binding", &"rope_1"]]:
		parts.bind(role[0], _ref(role[1]))
	_expect(not rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"far", DomainId.action(&"bind_tool"), parts,
		rig.content.get_action_resolution_definition(&"bind_tool_default").outcomes[0].effects, DomainId.event_definition(&"assembled")
	)).ok, "parts must be together")
	rig.owners.entities.set_place(DomainId.entity(&"head_1"), DomainId.place(&"beach"))
	_hold(rig, [&"head_1"])
	_expect_equal(_act(rig, "bind_tool", {&"handle": &"rope_1", &"head": &"head_1", &"binding": &"pole_1"}), &"", "a rope is no handle")
	_build(rig)
	_expect_equal(_act(rig, "lash", {&"target": &"head_1", &"wrap": &"vine_1"}), &"nothing", "a stone takes no wrap")
	_expect_equal(_act(rig, "lash", {&"target": HOST, &"wrap": &"rope_1"}), &"nothing", "a bound part cannot fill a second slot")
	_expect_equal(_act(rig, "take", {&"target": &"head_1"}), &"", "a bound part cannot be picked up")
	_expect_equal(_act(rig, "take", {&"target": HOST}), &"default", "the tool can")
	_finished += 1


func _a_second_object_uses_the_same_rules() -> void:
	var rig = _rig(func(pack): pack.scenario.placements.append({"id": "fruit_1", "type": "fruit_generic", "place": "beach"}))
	if rig == null:
		return
	_expect_equal(_act(rig, "skewer", {&"stick": &"pole_1", &"food": &"fruit_1"}), &"skewered", "skewered")
	var skewer := &"pole_1~skewer_assembly~1"
	_expect(_has(rig, skewer, &"edible") and _has(rig, skewer, &"graspable"), "edible and graspable from its parts")
	_expect(not _has(rig, skewer, &"cutting_edge"), "no tool")
	_expect_equal(_property(rig, skewer, &"satiety"), 0.4, "as filling as the fruit")
	_expect(_destroy(rig, &"fruit_1").ok, "the food is eaten")
	_expect(not _alive(rig, skewer), "comes apart")
	_expect(_alive(rig, &"pole_1"), "the stick is kept")
	_finished += 1


func _wilson_builds_it_and_learns_it_by_sight() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_expect_equal(rig.believed().kind_of(_ref(HOST)), &"", "he knows of no tool yet")
	rig.owners.drives.set_value(&"stimulation", 0.9)
	var offered := _acts(rig)
	var act := "bind_tool rope_1 pole_1 head_1"
	_expect(offered.has(act), "he can build it from parts he sees: %s" % str(offered.keys()))
	if not offered.has(act):
		return
	_expect_equal(offered[act].steps.size(), 4, "three fetches and one act")
	rig.commit.apply(DecisionSelectionResult.new(offered[act], &"test"), &"step")
	_run_until_free(rig)
	_expect(_alive(rig, HOST), "he built it")
	_look(rig)
	var believed = rig.believed()
	_expect_equal(believed.kind_of(_ref(HOST)), &"tool_improvised_hatchet", "he sees a new thing")
	_expect_equal(believed.property_value(_ref(HOST), &"cutting_edge"), true, "and sees that it has an edge")
	_expect_equal(believed.property_value(_ref(HOST), &"graspable"), true, "and can be grasped")
	print("he believes of the tool: %s" % str([&"graspable", &"cutting_edge", &"impact_surface"].filter(func(tag): return believed.property_value(_ref(HOST), tag) == true)))
	offered = _acts(rig)
	_expect(offered.has("chop %s" % HOST), "he may chop with it: %s" % str(offered.keys()))

	rig.owners.relations.remove_relation(rig.runtime.world_query.find_relations(DomainId.relation_type(&"attached_to"), _ref(&"rope_1"))[0])
	_look(rig)
	_expect(rig.believed().property_value(_ref(HOST), &"cutting_edge") != true, "loose binding: he sees it is no tool")
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"attached_to"), _ref(&"rope_1"), _ref(HOST), DomainId.assembly_slot(&"binding")))
	_look(rig)
	_expect_equal(rig.believed().property_value(_ref(HOST), &"cutting_edge"), true, "bound again: a tool again")

	_expect(_destroy(rig, &"head_1").ok, "the head breaks")
	_look(rig)
	believed = rig.believed()
	_expect_equal(believed.kind_of(_ref(HOST)), &"", "he sees the tool is gone")
	_expect(believed.property_value(_ref(HOST), &"cutting_edge") != true, "and no longer thinks it cuts")
	_expect(not _acts(rig).has("chop %s" % HOST), "nothing to chop with")
	_finished += 1


## A held part's stored place is where it was picked up, not where it is.
func _a_part_carried_from_elsewhere_is_where_its_carrier_is() -> void:
	var rig = _rig()
	if rig == null:
		return
	rig.owners.entities.set_place(DomainId.entity(&"rope_1"), DomainId.place(&"grove"))
	rig.owners.entities.set_place(DomainId.entity(&"vine_1"), DomainId.place(&"grove"))
	var apart = _build(rig)
	_expect(apart.ok, "a held part brought from the grove assembles: %s" % str(apart.diagnostics))
	if not apart.ok:
		return
	_expect_equal(rig.owners.entities.get_entity(DomainId.entity(&"rope_1")).place_id.value, &"beach", "and lies where the tool is")
	_hold(rig, [&"vine_1"])
	_expect_equal(_act(rig, "lash", {&"target": HOST, &"wrap": &"vine_1"}), &"lashed", "and a held part brought from elsewhere attaches in repair")
	_finished += 1


func _the_report_counts_what_a_host_provides() -> void:
	var content = ContentPackLoader.new().load_dictionary(_pack()).value
	for flag in CapabilityInteractionReport.analyse(content).flags:
		_expect(not (flag.kind == "isolated_entity" and String(flag.subject).ends_with("hatchet")), "a host is connected: %s" % str(flag))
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


func _hold(rig, parts: Array) -> void:
	for part in parts:
		if rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(part)).is_empty():
			rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _ref(part), RuntimeWorldRef.wilson()))


## Runs one action to its commit; the chosen outcome id, or "" when it cannot start.
func _act(rig, action_name: String, targets: Dictionary) -> StringName:
	_runs += 1
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	for role in targets:
		bindings.bind(role, _ref(targets[role]))
	var id := StringName("run_%d" % _runs)
	var started = rig.runtime.action_execution.start(
		id, rig.content.get_action_definition(DomainId.action(StringName(action_name))),
		rig.content.get_action_resolution_definition(StringName("%s_default" % action_name)), bindings
	)
	if started == null:
		return &""
	var outcome = rig.runtime.action_execution.advance(id, 5.0).new_outcome
	var result = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(result.ok, "%s commits: %s" % [action_name, result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)
	return outcome.outcome_id


func _build(rig, head: StringName = &"head_1"):
	var parts := {&"handle": &"pole_1", &"head": head, &"binding": &"rope_1"}
	_hold(rig, parts.values())
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	for role in parts:
		bindings.bind(role, _ref(parts[role]))
	var effects: Array = rig.content.get_action_resolution_definition(&"bind_tool_default").outcomes[0].effects
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"build", DomainId.action(&"bind_tool"), bindings, effects, DomainId.event_definition(&"assembled")
	))
	_expect(result.ok, "builds: %s" % str(result.diagnostics))
	rig.runtime.derived_invalidator.apply(result.change_set)
	return result


func _destroy(rig, id: StringName):
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(id))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"destroy", DomainId.action(&"chop"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")], DomainId.event_definition(&"struck")
	))
	rig.runtime.derived_invalidator.apply(result.change_set)
	return result


func _alive(rig, id: StringName) -> bool:
	var entity = rig.owners.entities.get_entity(DomainId.entity(id))
	return entity != null and entity.lifecycle == EntityInstance.Lifecycle.ACTIVE


func _has(rig, id: StringName, capability: StringName) -> bool:
	return rig.runtime.world_query.has_authored_capability(_ref(id), DomainId.capability(capability))


func _property(rig, id: StringName, property_name: StringName):
	return rig.runtime.world_query.get_instance_property(_ref(id), DomainId.property(property_name))


func _derived(rig, id: StringName, property_name: StringName):
	return rig.runtime.effective_physical_profiles.resolve(_ref(id)).get_property(DomainId.property(property_name))


func _wear(rig, id: StringName, property_name: String, value: float) -> void:
	rig.owners.entities.set_property_override(DomainId.entity(id), DomainId.property(StringName(property_name)), value)
	rig.runtime.effective_physical_profiles.clear_cache()


func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _acts(rig) -> Dictionary:
	var found := {}
	for candidate in rig.source.generate():
		var words: Array = [String(candidate.intention_id.value)]
		for role in candidate.bindings.role_names():
			if role != &"actor":
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


func _run_until_free(rig) -> void:
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(60):
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment:
			return
		rig.clock = 1
		rig.step()
	_failures.append("activity stalled")


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])


func _expect_float(actual, expected: float, label: String, tolerance: float = 0.0001) -> void:
	if actual == null or absf(float(actual) - expected) > tolerance:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
