extends SceneTree

## Transformation with transfer policies (#150): content declares what a thing turns
## into and what carries over; the entity keeps its identity and Wilson learns the
## new form only by perceiving it.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const CapabilityInteractionReport = preload("res://src/domain/content/capability_interaction_report.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const FIXTURE := "res://tests/headless/fixtures/transformation_island.json"
const PROFILES := "res://content/wilson_profiles.json"

var _failures: Array[String] = []
var _completed := false
var _finished := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS transformation_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL transformation_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_loader_rejects_bad_transformations()
	_transforms_in_place_by_declared_policies()
	_quantity_and_requirement_policies()
	_an_object_without_a_form_is_not_split()
	_the_renewal_rule_fills_the_new_form_and_it_survives_a_load()
	_wilson_learns_the_new_form_only_by_perceiving_it()
	_the_report_counts_transformations()
	_completed = _finished == 7


func _loader_rejects_bad_transformations() -> void:
	_expect(ContentPackLoader.new().load_dictionary(_pack()).ok, "the fixture loads: %s" % str(ContentPackLoader.new().load_dictionary(_pack()).diagnostics))
	var cases: Array = [
		["no quantity policy", func(p): p.transformations[0].erase("quantity")],
		["no property policy", func(p): p.transformations[0].properties.erase("dryness")],
		["no policy for a property an action writes", func(p): p.resolutions[0].effects.append({"kind": "set_property", "subject_role": "target", "property": "cracks", "value": 1.0})],
		["no policy for renewal progress", func(p): p.entities[0].capabilities.append("drinkable")],
		["no relation policy", func(p): p.transformations[0].erase("relations")],
		["scale above one", func(p): p.transformations[0].properties.dryness.scale = 1.5],
		["negative scale", func(p): p.transformations[0].quantity = {"scale": -0.1}],
		["unknown policy", func(p): p.transformations[0].quantity = "keep"],
		["unknown relation policy", func(p): p.transformations[0].relations.held_by = "copy"],
		["unknown source", func(p): p.transformations[0].source = "nothing"],
		["unknown result", func(p): p.transformations[0].result = "nothing"],
		["result equal to source", func(p): p.transformations[0].result = "coconut"],
		["unknown policy property", func(p): p.transformations[0].properties["nowhere"] = "copy"],
		["by-products that are not a list", func(p): p.transformations[0]["by_products"] = {}],
		["trigger nothing declares", func(p): p.resolutions[2].outcomes[0].effects[0].trigger = "melt"],
		["effect on a role the action lacks", func(p): p.resolutions[2].outcomes[0].effects[0].subject_role = "other"],
		["a later effect on the transformed thing", func(p): p.resolutions[2].outcomes[0].effects.append({"kind": "set_property", "subject_role": "target", "property": "soot", "value": 1.0})],
		["requirement about another role", func(p): p.transformations[0]["requirement"] = {"kind": "has_capability", "role": "tool", "capability": "fuel"}],
		["duplicate id", func(p): p.transformations[1].id = "split_coconut"],
	]
	for case in cases:
		var pack := _pack()
		case[1].call(pack)
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "loader rejects: %s" % case[0])
	_finished += 1


func _transforms_in_place_by_declared_policies() -> void:
	var rig = _rig()
	if rig == null:
		return
	var coconut = DomainId.entity(&"coconut_1")
	rig.owners.entities.set_property_override(coconut, DomainId.property(&"dryness"), 0.8)
	# An override nothing in content writes has no policy: it is not carried over.
	rig.owners.entities.set_property_override(coconut, DomainId.property(&"soot"), 0.4)
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _ref(&"coconut_1"), RuntimeWorldRef.wilson()))
	var entity = rig.owners.entities.get_entity(coconut)
	var result = _apply(rig, &"coconut_1", "split")
	_expect(result.ok, "the transformation commits: %s" % str(result.diagnostics))
	_expect(rig.owners.entities.get_entity(coconut) == entity, "same entity")
	_expect_equal(entity.type_id.value, &"coconut_half", "another definition")
	_expect_equal(entity.place_id.value, &"beach", "same place")
	_expect_equal(entity.quantity, 1, "the water is kept")
	_expect_float(_property(rig, &"coconut_1", &"dryness"), 0.4, "scaled")
	_expect(not entity.has_property_override(DomainId.property(&"soot")), "undeclared state is dropped")
	_expect_equal(_property(rig, &"coconut_1", &"satiety"), 0.3, "the result definition supplies the rest")
	_expect_equal(rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _ref(&"coconut_1")).size(), 1, "he still holds it")
	var query = rig.runtime.world_query
	_expect(query.has_authored_capability(_ref(&"coconut_1"), DomainId.capability(&"edible")), "it can be eaten")
	_expect(not query.has_authored_capability(_ref(&"coconut_1"), DomainId.capability(&"impact_surface")), "it no longer strikes")
	_expect(not query.has_authored_capability(_ref(&"coconut_1"), DomainId.capability(&"receives_impact")), "it cannot be split again")
	_expect(not _apply(rig, &"coconut_1", "split").ok, "a second split is refused")
	var strike = RoleBinding.new()
	strike.bind(&"actor", RuntimeWorldRef.wilson())
	strike.bind(&"target", _ref(&"coconut_1"))
	strike.bind(&"tool", _ref(&"stone_1"))
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _ref(&"stone_1"), RuntimeWorldRef.wilson()))
	_expect(not rig.runtime.action_attemptability.query(rig.content.get_action_definition(DomainId.action(&"strike")), strike).attemptable, "striking the half cannot start")
	_finished += 1


func _quantity_and_requirement_policies() -> void:
	var cases: Array = [
		["copy", 3, 3], [{"scale": 0.5}, 3, 1], ["reset", 3, 0], ["drop", 3, null],
	]
	for case in cases:
		var rig = _rig(func(pack): pack.transformations[0].quantity = case[0])
		if rig == null:
			return
		rig.owners.entities.get_entity(DomainId.entity(&"coconut_1")).quantity = case[1]
		_expect(_apply(rig, &"coconut_1", "split").ok, "commits with %s" % str(case[0]))
		_expect_equal(rig.owners.entities.get_quantity(DomainId.entity(&"coconut_1")), case[2], "quantity under %s" % str(case[0]))
	var gated = _rig(func(pack):
		pack.transformations[0]["requirement"] = {"kind": "property_compare", "role": "subject", "property": "dryness", "op": ">=", "value": 0.5}
	)
	if gated == null:
		return
	_expect(not _apply(gated, &"coconut_1", "split").ok, "requirement unmet")
	gated.owners.entities.set_property_override(DomainId.entity(&"coconut_1"), DomainId.property(&"dryness"), 0.9)
	_expect(_apply(gated, &"coconut_1", "split").ok, "requirement met")
	_finished += 1


func _an_object_without_a_form_is_not_split() -> void:
	var rig = _rig(func(pack): pack.scenario.placements = [
		{"id": "plank_1", "type": "plank", "place": "beach"},
		{"id": "stone_1", "type": "stone", "place": "beach"},
		{"id": "stick_1", "type": "stick", "place": "beach"},
	])
	if rig == null:
		return
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _ref(&"stone_1"), RuntimeWorldRef.wilson()))
	_expect_equal(_act(rig, "strike", {&"target": &"plank_1", &"tool": &"stone_1"}).outcome_id, &"nothing", "no form to split into: nothing useful happens")
	# The same machinery burns a stick, from content alone.
	var burnt = _act(rig, "hold_to_fire", {&"target": &"stick_1"})
	_expect(rig.runtime.world_commands.apply_outcome(burnt).ok, "burning commits")
	_expect_equal(rig.owners.entities.get_entity(DomainId.entity(&"stick_1")).type_id.value, &"charred_stick", "the burnt version")
	_finished += 1


func _the_renewal_rule_fills_the_new_form_and_it_survives_a_load() -> void:
	var rig = _rig()
	if rig == null:
		return
	_rain(rig)
	_expect_equal(rig.owners.entities.get_quantity(DomainId.entity(&"coconut_1")), 1, "rain does not fill the closed one")
	_expect(_apply(rig, &"coconut_1", "split").ok, "split")
	_rain(rig)
	_expect_equal(rig.owners.entities.get_quantity(DomainId.entity(&"coconut_1")), 3, "rain fills the half")
	var restored = rig.restored_copy()
	if restored == null:
		_failures.append("restore failed")
		return
	_expect_equal(restored.owners.entities.get_entity(DomainId.entity(&"coconut_1")).type_id.value, &"coconut_half", "the new form is persisted")
	_expect_equal(restored.owners.entities.get_quantity(DomainId.entity(&"coconut_1")), 3, "with its water")
	_finished += 1


func _wilson_learns_the_new_form_only_by_perceiving_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	# Transformed while out of sight: his beliefs stay as he last saw it.
	var hidden = WorldRelation.new(DomainId.relation_type(&"inside"), _ref(&"coconut_1"), _ref(&"stone_1"))
	rig.owners.relations.add_relation(hidden)
	var unseen = _rig()
	_look(unseen)
	unseen.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"inside"), _ref(&"coconut_1"), _ref(&"stone_1")))
	_apply(unseen, &"coconut_1", "split")
	_look(unseen)
	_expect_equal(unseen.believed().kind_of(_ref(&"coconut_1")), &"coconut", "unseen: still the closed one to him")
	_expect_equal(unseen.believed().property_value(_ref(&"coconut_1"), &"receives_impact"), true, "unseen: still strikeable to him")
	rig.owners.relations.remove_relation(rig.owners.relations.get_relation(hidden.key()))

	rig.owners.drives.set_value(&"stimulation", 0.9)
	_choose(rig, "strike coconut_1 stone_1")
	_run_until_free(rig)
	_expect_equal(rig.owners.entities.get_entity(DomainId.entity(&"coconut_1")).type_id.value, &"coconut_half", "he opened it")
	_expect_float(rig.owners.drives.value(&"stimulation"), 0.4, "he felt the relief once", 0.02)
	var believed = rig.believed()
	_expect_equal(believed.kind_of(_ref(&"coconut_1")), &"coconut_half", "he sees what it is now")
	_expect(believed.property_value(_ref(&"coconut_1"), &"receives_impact") != true, "he no longer believes it can be split")
	_expect(believed.property_value(_ref(&"coconut_1"), &"impact_surface") != true, "nor that it strikes")
	_expect_equal(believed.property_value(_ref(&"coconut_1"), &"drinkable"), true, "he sees it holds a drink")
	var entry = rig.owners.experience.entry(&"strike", {&"target": &"coconut", &"tool": &"stone"})
	_expect(entry != null and entry.outcomes == {&"split_open": 1}, "what he did is remembered about the thing he did it to: %s" % str(rig.owners.experience.to_record()))
	_expect(rig.owners.experience.entry(&"strike", {&"target": &"coconut_half", &"tool": &"stone"}) == null, "not about the half")
	var offered := _acts(rig)
	_expect(not offered.has("strike coconut_1 stone_1"), "splitting it again is not offered: %s" % str(offered.keys()))
	_expect(offered.has("drink coconut_1"), "drinking from it is: %s" % str(offered.keys()))
	_finished += 1


func _the_report_counts_transformations() -> void:
	var content = ContentPackLoader.new().load_dictionary(_pack()).value
	var report: Dictionary = CapabilityInteractionReport.analyse(content)
	_expect_equal(report.counts.transformations, 2, "both transformations are counted")
	_expect_equal(report.not_evaluated, ["gaining_cycle"], "gaining cycles stay unevaluated")
	for flag in report.flags:
		_expect(not (flag.kind == "isolated_entity" and flag.subject == "entity:charred_stick"), "a transformation result is connected")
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


func _apply(rig, target: StringName, trigger: String):
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _ref(target))
	return rig.runtime.world_commands.apply_outcome(ActionOutcome.new(
		&"direct", DomainId.action(&"strike"), bindings,
		[ActionEffect.transform(&"target", StringName(trigger))], DomainId.event_definition(&"split_open")
	))


## Runs one action to its commit and returns the chosen ActionOutcome.
func _act(rig, action_name: String, targets: Dictionary):
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	for role in targets:
		bindings.bind(role, _ref(targets[role]))
	var started = rig.runtime.action_execution.start(
		StringName("run_%s" % action_name), rig.content.get_action_definition(DomainId.action(StringName(action_name))),
		rig.content.get_action_resolution_definition(StringName("%s_default" % action_name)), bindings
	)
	_expect(started != null, "%s starts" % action_name)
	return rig.runtime.action_execution.advance(StringName("run_%s" % action_name), 5.0).new_outcome


func _rain(rig) -> void:
	for index in range(2):
		rig.runtime.world_advance.advance(100.0, SimulationStepContext.new(&"rain", 100.0, 100.0, null, []))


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


func _choose(rig, act: String) -> void:
	var offered := _acts(rig)
	_expect(offered.has(act), "%s is offered: %s" % [act, offered.keys()])
	if offered.has(act):
		rig.commit.apply(DecisionSelectionResult.new(offered[act], &"test"), &"step")


func _run_until_free(rig) -> void:
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(40):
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
