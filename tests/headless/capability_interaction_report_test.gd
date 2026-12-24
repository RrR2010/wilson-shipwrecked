extends SceneTree

# Derived capability/interaction report (#155, build step 18). Inline fixtures trigger each
# flag once and a clean pack triggers none; the island fixture is the sample report.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const CapabilityInteractionReport = preload("res://src/domain/content/capability_interaction_report.gd")

const ISLAND_PATH := "res://tests/headless/fixtures/content_island.json"

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run_tests()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS capability_interaction_report_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL capability_interaction_report_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_tests() -> void:
	_test_clean_pack_has_no_flags()
	_test_unused_admitted_tag_and_isolated_entity()
	_test_reserved_tag_without_consumer_is_exempt()
	_test_unprovided_capability_makes_requirement_unsatisfiable()
	_test_contradictory_requirement_is_unsatisfiable()
	_test_unprovided_term_inside_satisfiable_requirement_is_flagged()
	_test_negated_unprovided_term_is_satisfiable()
	_test_unprovided_assembly_slot_is_unsatisfiable()
	_test_unprovided_environmental_requirement_is_unsatisfiable()
	_test_property_consumption_connects_an_entity()
	_test_gaining_cycle_is_reported_as_not_evaluated()
	_test_island_sample_report()
	_test_report_is_independent_of_insertion_order()
	_completed = true


func _test_clean_pack_has_no_flags() -> void:
	var report = _report(_pack([_entity("rock", ["graspable"])], [_grab_action()]))
	_expect_equal(report.flags, [], "a fully used, satisfiable pack has no flags")
	_expect_equal(report.counts.isolated_entities, 0, "the connected entity is not isolated")


func _test_unused_admitted_tag_and_isolated_entity() -> void:
	var report = _report(_pack([_entity("basin", ["container"])]))
	_expect_equal(_subjects(report, "unused_tag"), ["capability:container"], "admitted tag with no consumer is unused")
	_expect_equal(_subjects(report, "isolated_entity"), ["entity:basin"], "entity connected to nothing is isolated")


func _test_reserved_tag_without_consumer_is_exempt() -> void:
	var report = _report(_pack([_entity("lamp", ["fuel"])]))
	_expect_equal(_subjects(report, "unused_tag"), [], "reserved tag without consumer is not flagged")
	_expect_equal(_subjects(report, "isolated_entity"), ["entity:lamp"], "reserved-only entity is still isolated")
	_expect_equal(report.counts.reserved_awaiting_consumer, 1, "reserved awaiting consumer is counted")


func _test_unprovided_capability_makes_requirement_unsatisfiable() -> void:
	var eat = _action("eat", [], {"kind": "has_capability", "role": "target", "capability": "edible"})
	var report = _report(_pack([_entity("rock", ["graspable"])], [eat]))
	_expect_equal(_subjects(report, "unsatisfiable_requirement"), ["action:eat"], "requirement no entity can meet is unsatisfiable")
	_expect_equal(_subjects(report, "unprovided_term"), ["action:eat"], "the unprovided term is named")


func _test_contradictory_requirement_is_unsatisfiable() -> void:
	var grab = _action("grab", [], {"kind": "all_of", "children": [
		{"kind": "has_capability", "role": "target", "capability": "graspable"},
		{"kind": "not", "child": {"kind": "has_capability", "role": "target", "capability": "graspable"}},
	]})
	var report = _report(_pack([_entity("rock", ["graspable"])], [grab]))
	_expect_equal(_subjects(report, "unsatisfiable_requirement"), ["action:grab"], "a requirement that contradicts itself is unsatisfiable")


func _test_unprovided_term_inside_satisfiable_requirement_is_flagged() -> void:
	var grab = _action("grab", [], {"kind": "any_of", "children": [
		{"kind": "has_capability", "role": "target", "capability": "edible"},
		{"kind": "has_capability", "role": "target", "capability": "graspable"},
	]})
	var report = _report(_pack([_entity("rock", ["graspable"])], [grab]))
	_expect_equal(_subjects(report, "unsatisfiable_requirement"), [], "an any_of with one satisfiable branch is satisfiable")
	_expect_equal(_subjects(report, "unprovided_term"), ["action:grab"], "the dead branch is flagged")


func _test_negated_unprovided_term_is_satisfiable() -> void:
	var grab = _action("grab", [], {"kind": "all_of", "children": [
		{"kind": "has_capability", "role": "target", "capability": "graspable"},
		{"kind": "not", "child": {"kind": "has_capability", "role": "target", "capability": "edible"}},
	]})
	var report = _report(_pack([_entity("rock", ["graspable"])], [grab]))
	_expect_equal(_subjects(report, "unsatisfiable_requirement"), [], "negating an unprovided capability is always true, not unsatisfiable")


func _test_unprovided_assembly_slot_is_unsatisfiable() -> void:
	var assemblies = [{"id": "bundle", "slots": [{
		"id": "binding", "role": "binder",
		"accepted_component": {"kind": "has_capability", "role": "component", "capability": "binding_component"},
		"min_count": 1,
	}]}]
	var report = _report(_pack([_entity("rock", ["graspable"])], [], assemblies))
	_expect_equal(_subjects(report, "unsatisfiable_requirement"), ["assembly:bundle/binding"], "slot no entity can fill is unsatisfiable")


func _test_unprovided_environmental_requirement_is_unsatisfiable() -> void:
	var pack = _pack([_entity("rock", ["graspable"])])
	pack["properties"] = [{"id": "wetness", "family": "number", "min": 0.0, "max": 1.0}]
	pack["environmental_responses"] = [{
		"id": "soak", "condition": "rain", "target_property": "wetness", "rate": 0.1,
		"required_capability": "absorbent",
	}]
	var report = _report(pack)
	_expect_equal(_subjects(report, "unsatisfiable_requirement"), ["environmental_response:soak"], "response requiring an unprovided capability is unsatisfiable")


func _test_property_consumption_connects_an_entity() -> void:
	var gauge = _entity("gauge", [])
	gauge["base_properties"] = {"level": 0.2}
	var pack = _pack([gauge], [_action("read", [], {"kind": "property_compare", "role": "target", "property": "level", "op": ">=", "value": 0.5})])
	pack["properties"] = [{"id": "level", "family": "number", "min": 0.0, "max": 1.0}]
	var report = _report(pack)
	_expect_equal(report.flags, [], "an entity whose base property an action reads is connected and the requirement is satisfiable")


func _test_gaining_cycle_is_reported_as_not_evaluated() -> void:
	var report = _report(_pack([_entity("rock", ["graspable"])], [_grab_action()]))
	_expect_equal(report.not_evaluated, ["gaining_cycle"], "gaining cycles are named as not evaluated, never silently passed")


func _test_island_sample_report() -> void:
	var pack = _island_pack()
	if pack.is_empty():
		return
	var report = _report(pack)
	var unused: Array = []
	for flag in report.flags:
		if flag.kind == "unused_tag":
			unused.append(flag.subject)
	unused.sort()
	_expect_equal(unused, [
		"capability:absorbent", "capability:binding_component", "capability:container",
		"capability:drinkable", "capability:edible", "capability:graspable", "capability:growth_substrate",
		"capability:impact_surface", "capability:receives_impact", "capability:structural_member",
	], "island: every admitted tag is unused because the island declares no actions yet")
	_expect_equal(_subjects(report, "isolated_entity").size(), 7, "island: all seven entities are isolated")
	_expect_equal(report.flags.size(), 17, "island: no other flags")
	_expect_equal(report.counts.unanalysed_sites, 0, "island: every site is analysed")


func _test_report_is_independent_of_insertion_order() -> void:
	var pack = _island_pack()
	if pack.is_empty():
		return
	var reversed = pack.duplicate(true)
	reversed["entities"].reverse()
	_expect_equal(_report(pack).flags, _report(reversed).flags, "flags do not depend on record order")


# --- helpers ------------------------------------------------------------------

func _pack(entities: Array, actions: Array = [], assemblies: Array = []) -> Dictionary:
	return {
		"schema_version": 1,
		"properties": [],
		"entities": entities,
		"actions": actions,
		"assemblies": assemblies,
	}


func _entity(id: String, capabilities: Array) -> Dictionary:
	return {"id": id, "capabilities": capabilities}


func _action(id: String, roles: Array, requirements: Dictionary) -> Dictionary:
	return {"id": id, "roles": roles, "requirements": requirements}


func _grab_action() -> Dictionary:
	return _action("grab", ["actor", "target"], {"kind": "has_capability", "role": "target", "capability": "graspable"})


func _island_pack() -> Dictionary:
	var text := FileAccess.get_file_as_string(ISLAND_PATH)
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		_failures.append("island fixture must decode to a Dictionary")
		return {}
	return parsed


func _report(pack: Dictionary) -> Dictionary:
	var loaded = ContentPackLoader.new().load_dictionary(pack)
	if not loaded.ok:
		_failures.append("fixture pack must load: %s" % str(loaded.diagnostics))
		return {"flags": [], "not_evaluated": [], "counts": {"isolated_entities": 0, "unanalysed_sites": 0, "reserved_awaiting_consumer": 0}}
	return CapabilityInteractionReport.analyse(loaded.value)


func _subjects(report: Dictionary, kind: String) -> Array:
	var result: Array = []
	for flag in report.flags:
		if flag.kind == kind:
			result.append(flag.subject)
	result.sort()
	return result


func _expect_equal(actual, expected, label: String) -> void:
	if actual != expected:
		_failures.append("%s: expected %s, got %s" % [label, str(expected), str(actual)])


func _expect_true(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
