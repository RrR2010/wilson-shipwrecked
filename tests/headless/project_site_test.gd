extends SceneTree

## Project system, PR 1 (#154): a site that keeps its host. It is born with its first
## part, survives losing essential parts, is filled by installing (which attaches or
## visibly does not stay up), and Wilson holds a belief per slot.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/project_site_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const SITE := &"pole_1~frame_assembly~1"

var _failures: Array[String] = []
var _finished := 0
var _completed := false
var _runs := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS project_site_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL project_site_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_loader_generates_install_and_rejects_bad_content()
	_the_first_part_makes_the_site()
	_a_part_with_the_feature_fits_and_another_does_not_stay_up()
	_a_new_thing_of_content_only_fits_too()
	_the_site_survives_losing_essential_parts()
	_he_knows_each_slot_only_from_what_he_perceives()
	_saving_mid_stage_and_mid_act()
	_wilson_builds_it_through_the_real_loop()
	_completed = _finished == 8


func _loader_generates_install_and_rejects_bad_content() -> void:
	var loaded = ContentPackLoader.new().load_dictionary(_pack())
	_expect(loaded.ok, "the fixture loads: %s" % str(loaded.diagnostics))
	if not loaded.ok:
		return
	var content = loaded.value
	for slot in ["post_a", "post_b", "cover", "tie"]:
		for form in ["found", "add"]:
			var resolution = content.get_action_resolution_definition(StringName("install/frame_assembly/%s/%s" % [slot, form]))
			_expect(resolution != null and resolution.outcomes.size() == 2, "%s/%s has two ordered outcomes" % [slot, form])
	var cases: Array = [
		["keeps_host without a host", func(p): p.assemblies[0].erase("host")],
		["keeps_host that is not a flag", func(p): p.assemblies[0].keeps_host = "yes"],
		["install without keeps_host", func(p): p.assemblies[0].erase("keeps_host")],
		["a slot for more than one part", func(p): p.assemblies[0].slots[3].erase("socket"); p.assemblies[0].slots[3]["max_count"] = 2],
		["install with an unknown field", func(p): p.assemblies[0].install["x"] = 1],
		["install without a failed event", func(p): p.assemblies[0].install.erase("failed")],
		["install with an unknown action", func(p): p.assemblies[0].install.found = "nothing"],
		["a founding action with a target", func(p): p.assemblies[0].install.found = "fix"],
		["an adding action without a target", func(p): p.assemblies[0].install.add = "raise"],
		["install with no duration", func(p): p.assemblies[0].install.duration = 0.0],
	]
	for case in cases:
		var pack := _pack()
		case[1].call(pack)
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects: %s" % case[0])
	_finished += 1


func _the_first_part_makes_the_site() -> void:
	var rig = _rig()
	if rig == null:
		return
	_expect_equal(_install(rig, "post_a", &"pole_2"), &"", "a part he does not hold cannot be installed")
	rig.owners.entities.set_place(DomainId.entity(&"pole_2"), DomainId.place(&"beach"))
	_expect_equal(_install(rig, "cover", &"pebble_1", &"", true), &"failed", "nothing stands on a wrong part")
	_expect(not _alive(rig, &"pebble_1~frame_assembly~1"), "and no site is born")
	_expect_equal(_install(rig, "post_a", &"pole_1", &"", true), &"fitted", "the first part stands")
	_expect(_alive(rig, SITE), "and the site is born with it")
	_expect_equal(_slots(rig), ["post_a=pole_1"], "one part, in its slot")
	_expect_equal(rig.owners.entities.get_entity(DomainId.entity(SITE)).place_id.value, &"beach", "where he is")
	_expect(not _has(rig, SITE, &"structural_member"), "lends nothing until the essential slots are full")
	_finished += 1


func _a_part_with_the_feature_fits_and_another_does_not_stay_up() -> void:
	var rig = _rig()
	if rig == null:
		return
	_install(rig, "post_a", &"pole_1", &"", true)
	_expect_equal(_install(rig, "cover", &"pebble_1", SITE, true), &"failed", "a pebble does not stay up as a cover")
	_expect_equal(_slots(rig), ["post_a=pole_1"], "and nothing changes")
	_expect(_held(rig, &"pebble_1"), "he still has it")
	_expect_equal(_install(rig, "cover", &"leaf_1", SITE, true), &"fitted", "a leaf covers")
	_expect_equal(_slots(rig), ["cover=leaf_1", "post_a=pole_1"], "attached")
	_expect(not _held(rig, &"leaf_1"), "no longer in his hand")
	# A part carried from elsewhere lands at the site, whatever its stored place said.
	_expect_equal(_install(rig, "post_b", &"pole_2", SITE, true), &"fitted", "a carried part fits")
	_expect_equal(rig.owners.entities.get_entity(DomainId.entity(&"pole_2")).place_id.value, &"beach", "and is at the site now")
	_expect(_has(rig, SITE, &"covering") and _has(rig, SITE, &"structural_member"), "the finished site lends what its parts give")
	_expect_equal(_install(rig, "post_a", &"vine_1", SITE, true), &"failed", "a full slot takes nothing")
	_finished += 1


func _a_new_thing_of_content_only_fits_too() -> void:
	var rig = _rig(func(pack):
		pack.entities.append({"id": "turtle_shell", "material": "stone", "capabilities": ["covering"],
			"perceivable": [{"capability": "covering", "how": "look"}, {"capability": "graspable", "how": "look"}]})
		pack.scenario.placements.append({"id": "shell_1", "type": "turtle_shell", "place": "beach"}))
	if rig == null:
		return
	_install(rig, "post_a", &"pole_1", &"", true)
	_expect_equal(_install(rig, "cover", &"shell_1", SITE, true), &"fitted", "a shell covers without code")
	_finished += 1


func _the_site_survives_losing_essential_parts() -> void:
	var rig = _rig()
	if rig == null:
		return
	_full_site(rig)
	_expect(_destroy(rig, &"leaf_1").ok, "the cover is destroyed")
	_expect(_alive(rig, SITE), "the site stays")
	_expect_equal(_slots(rig), ["post_a=pole_1", "post_b=pole_2"], "with its other parts")
	_expect(not _has(rig, SITE, &"covering"), "lending nothing while incomplete")
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(&"pole_1"))
	_expect(rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"loosen", DomainId.action(&"take"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DETACH, &"target", DomainId.relation_type(&"attached_to"))],
		DomainId.event_definition(&"struck")
	)).ok, "a post comes loose")
	_expect(_destroy(rig, &"pole_2").ok, "and the other post is destroyed")
	_expect(_alive(rig, SITE), "an empty site stays")
	_expect_equal(_slots(rig), [], "with nothing on it")

	# The same content without the flag is a tool: it comes apart.
	rig = _rig(func(pack):
		pack.assemblies[0].erase("install")
		pack.assemblies[0].erase("keeps_host")
		for slot in pack.assemblies[0].slots:
			slot.erase("install"))
	if rig == null:
		return
	var parts := RoleBinding.new()
	parts.bind(&"a", _ref(&"pole_1"))
	parts.bind(&"b", _ref(&"leaf_1"))
	rig.owners.entities.set_place(DomainId.entity(&"pole_2"), DomainId.place(&"beach"))
	parts.bind(&"c", _ref(&"pole_2"))
	_expect(rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"tool", DomainId.action(&"take"), parts,
		[ActionEffect.assemble(DomainId.assembly_definition(&"frame_assembly"), &"a", {&"post_a": [&"a"], &"cover": [&"b"], &"post_b": [&"c"]})],
		DomainId.event_definition(&"part_set")
	)).ok, "assembled as a tool")
	_destroy(rig, &"leaf_1")
	_expect(not _alive(rig, SITE), "a tool comes apart")
	_finished += 1


func _he_knows_each_slot_only_from_what_he_perceives() -> void:
	var rig = _rig()
	if rig == null:
		return
	# His own install tells him, before he looks at anything.
	_go(rig, &"beach")
	_look(rig)
	var candidate = _candidate(rig, "post_a", &"pole_1", &"")
	rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
	_run_until_free(rig)
	_expect_equal(rig.believed().slot_filled(_ref(SITE), &"post_a"), true, "the slot he filled")
	_look(rig)
	var believed = rig.believed()
	_expect_equal(believed.kind_of(_ref(SITE)), &"frame_site", "he sees the site")
	_expect_equal([&"post_a", &"post_b", &"cover", &"tie"].map(func(slot): return believed.slot_filled(_ref(SITE), slot)),
		[true, false, false, false], "one full, the rest empty")
	_expect(believed.features_of(_ref(SITE)).keys().all(func(name): return not String(name).begins_with("slot:")), "slots are not features of the thing")

	# A part taken while he is away stays in his mind until he looks again.
	_go(rig, &"grove")
	_destroy(rig, &"pole_1")
	_look(rig)
	_expect_equal(rig.believed().slot_filled(_ref(SITE), &"post_a"), true, "out of sight: still full to him")
	_go(rig, &"beach")
	_look(rig)
	_expect_equal(rig.believed().slot_filled(_ref(SITE), &"post_a"), false, "he looks and it is empty")
	_look(rig)
	_expect_equal(_act(rig, "install/frame_assembly/post_a/add", {&"component": &"pole_2", &"target": SITE}, true), &"fitted", "filled again")
	_look(rig)
	_expect_equal(rig.believed().slot_filled(_ref(SITE), &"post_a"), true, "and full again")
	_finished += 1


func _saving_mid_stage_and_mid_act() -> void:
	var rig = _rig()
	if rig == null:
		return
	_install(rig, "post_a", &"pole_1", &"", true)
	_install(rig, "cover", &"leaf_1", SITE, true)
	_look(rig)
	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_expect_equal(_slots(restored), ["cover=leaf_1", "post_a=pole_1"], "half built after a load")
	_expect_equal(restored.believed().slot_filled(_ref(SITE), &"post_b"), false, "and his belief of it")
	_expect_equal(_install(restored, "post_b", &"pole_2", SITE, true), &"fitted", "and it goes on")
	_expect(_has(restored, SITE, &"covering"), "to the end")

	_hold(rig, &"vine_1")
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"component", _ref(&"vine_1"))
	bindings.bind(&"target", _ref(SITE))
	var resolution = rig.content.get_action_resolution_definition(&"install/frame_assembly/tie/add")
	_expect(rig.runtime.action_execution.start(&"mid", rig.content.get_action_definition(resolution.action_id), resolution, bindings) != null, "starts")
	rig.runtime.action_execution.advance(&"mid", 0.3)
	restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore mid-act failed")
		return
	var progress = restored.runtime.action_execution.advance(&"mid", 1.0)
	_expect(progress.new_outcome != null and progress.new_outcome.outcome_id == &"fitted", "the act resumes and commits")
	if progress.new_outcome != null:
		_expect(restored.runtime.world_commands.apply_outcome(progress.new_outcome).ok, "commits")
	_expect_equal(_slots(restored), ["cover=leaf_1", "post_a=pole_1", "tie=vine_1"], "tied after the load")
	_finished += 1


func _wilson_builds_it_through_the_real_loop() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_expect(_acts(rig).all(func(name): return not ["raise", "fix", "lay_", "knot_"].any(func(verb): return name.begins_with(verb))),
		"installing is not a thing to experiment with; a project will offer it")
	var plan: Array = [["post_a", &"pole_1", &""], ["cover", &"pebble_1", SITE], ["cover", &"leaf_1", SITE], ["post_b", &"pole_2", SITE]]
	for entry in plan:
		var candidate = _candidate(rig, entry[0], entry[1], entry[2])
		rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
		_run_until_free(rig)
		_look(rig)
		var believed = rig.believed()
		print("install %s with %s -> world %s; he believes %s" % [
			entry[0], entry[1], str(_slots(rig)),
			str([&"post_a", &"post_b", &"cover"].filter(func(slot): return believed.slot_filled(_ref(SITE), slot) == true)),
		])
	_expect_equal(_slots(rig), ["cover=leaf_1", "post_a=pole_1", "post_b=pole_2"], "built")
	_expect_equal(rig.believed().property_value(_ref(SITE), &"covering"), true, "and he sees it covers")
	var failed = rig.owners.experience.entry(&"lay_over", {&"component": &"pebble", &"target": &"frame_site"})
	var fitted = rig.owners.experience.entry(&"lay_over", {&"component": &"broad_leaf", &"target": &"frame_site"})
	_expect(rig.owners.experience.entry(&"fix", {&"component": &"pebble", &"target": &"frame_site"}) == null,
		"a pebble failing as a cover says nothing about it as a post")
	_expect(failed != null and failed.outcomes.has(&"did_not_stay"), "he remembers the pebble did not stay")
	_expect(fitted != null and fitted.outcomes.has(&"part_set"), "and that the leaf did")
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


func _held(rig, id: StringName) -> bool:
	return not rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(id)).is_empty()


func _hold(rig, id: StringName) -> void:
	if not _held(rig, id):
		_expect_equal(_act(rig, "take_default", {&"target": id}, false), &"default", "picks up %s" % id)


## Holds the part (when asked) and installs it; "" when the act cannot start.
func _install(rig, slot: String, part: StringName, site: StringName = &"", hold: bool = false) -> StringName:
	var targets := {&"component": part}
	if site != &"":
		targets[&"target"] = site
	return _act(rig, "install/frame_assembly/%s/%s" % [slot, "found" if site == &"" else "add"], targets, hold)


func _act(rig, resolution_id: String, targets: Dictionary, hold: bool) -> StringName:
	if hold:
		_hold(rig, targets[&"component"])
	_runs += 1
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	for role in targets:
		bindings.bind(role, _ref(targets[role]))
	var resolution = rig.content.get_action_resolution_definition(StringName(resolution_id))
	var id := StringName("run_%d" % _runs)
	if rig.runtime.action_execution.start(id, rig.content.get_action_definition(resolution.action_id), resolution, bindings) == null:
		return &""
	var outcome = rig.runtime.action_execution.advance(id, 5.0).new_outcome
	var result = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(result.ok, "%s commits: %s" % [resolution_id, result.diagnostics])
	rig.runtime.derived_invalidator.apply(result.change_set)
	return outcome.outcome_id


func _full_site(rig) -> void:
	_install(rig, "post_a", &"pole_1", &"", true)
	_install(rig, "post_b", &"pole_2", SITE, true)
	_install(rig, "cover", &"leaf_1", SITE, true)


func _candidate(rig, slot: String, part: StringName, site: StringName):
	var resolution = rig.content.get_action_resolution_definition(
		StringName("install/frame_assembly/%s/%s" % [slot, "found" if site == &"" else "add"]))
	var bindings = RoleBinding.new()
	bindings.bind(&"component", _ref(part))
	if site != &"":
		bindings.bind(&"target", _ref(site))
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, resolution.action_id.value), bindings, DecisionRules.Rung.ROUTINE
	)
	candidate.steps = [
		ActivityStep.fetch(&"component", &"take_default"),
		ActivityStep.act(resolution.definition_id, &"" if site == &"" else &"target"),
	]
	return candidate


func _slots(rig) -> Array:
	return rig.runtime.world_query.assembly_parts(_ref(SITE)).map(func(part): return "%s=%s" % [part.slot_id.value, part.part.id.value])


func _destroy(rig, id: StringName):
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(id))
	var result = rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"destroy", DomainId.action(&"take"), bindings,
		[ActionEffect.new(ActionEffect.Kind.DESTROY, &"target")], DomainId.event_definition(&"struck")
	))
	rig.runtime.derived_invalidator.apply(result.change_set)
	return result


func _alive(rig, id: StringName) -> bool:
	var entity = rig.owners.entities.get_entity(DomainId.entity(id))
	return entity != null and entity.lifecycle == EntityInstance.Lifecycle.ACTIVE


func _has(rig, id: StringName, capability: StringName) -> bool:
	return rig.runtime.world_query.has_authored_capability(_ref(id), DomainId.capability(capability))


## Walks away: without dropping the old walk the rig would put him back beside its target.
func _go(rig, place: StringName) -> void:
	rig.motion.cancel_move(RuntimeWorldRef.wilson())
	rig.owners.wilson_world_state.move_to(DomainId.place(place))


func _look(rig) -> void:
	rig.clock = 1
	rig.step()


func _acts(rig) -> Array:
	return rig.offers(rig.source.generate()).map(func(candidate): return String(candidate.intention_id.value))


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
