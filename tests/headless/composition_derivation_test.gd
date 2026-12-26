extends "res://tests/headless/support/composition_case.gd"

## Block 1 of the composition design: what a thing can do comes from its form, its
## material and its size, and a new item is one data entry.

const CompositionReport = preload("res://src/domain/composition/composition_report.gd")

## [form, material, size, the capabilities expected, others that must be absent]
const EXPECTED := [
	["chunk", "stone", "L", ["impact_surface"], ["sittable", "graspable"]],
	["block", "stone", "L", ["impact_surface", "sittable", "work_surface"], ["graspable"]],
	["log", "wood", "L", ["sittable", "structural_member", "impact_surface", "rolls"], ["graspable"]],
	["plate", "stone", "M", ["graspable", "work_surface", "impact_surface", "keeps_off", "structural_member", "sittable"], ["covering"]],
	["block", "clay", "M", ["graspable"], ["sittable", "work_surface", "receives_impact", "stackable"]],
	["block", "ceramic", "M", ["graspable", "work_surface", "receives_impact", "stackable"], ["sittable"]],
	["bowl", "shell", "S", ["container", "liquid_container"], []],
	["sack", "cloth", "M", ["container"], ["liquid_container"]],
	["tube", "iron", "M", ["rolls"], ["container", "liquid_container"]],
	["box", "wood", "M", ["container", "liquid_container"], []],
	["shard", "glass", "S", ["cutting_edge", "graspable"], ["impact_surface"]],
	["cord", "fiber", "M", ["binding_component", "graspable"], ["structural_member"]],
	["sheet", "cloth", "L", ["covering", "keeps_off", "absorbent", "graspable"], ["structural_member"]],
	["sphere", "rubber", "M", ["rolls"], ["receives_impact"]],
	["chunk", "flesh", "S", ["edible", "graspable"], []],
]
const FORM_TRAITS := {"axis": "compact", "thinness": 0.4, "flatness": 0.0, "roll": 0.0, "cavity": 0.6, "mouth": "wide", "edge": 0.0, "point": 0.0, "gaps": 0.0}
const BAMBOO := {"id": "bamboo", "family": "plant", "traits": {
	"density": 0.3, "hardness": 0.5, "toughness": 0.7, "flexibility": 0.3, "absorbency": 0.3, "watertight": 0.7, "breaks": "cracks", "shine": 0.0}}


func _run() -> void:
	_things_do_what_they_are_made_for()
	_a_material_is_one_entry()
	_a_form_and_an_affordance_are_one_entry_each()
	_parts_add_up()
	_an_exception_is_written_on_the_object()
	_content_without_composition_has_none()
	_nonsense_does_not_load()
	_the_order_of_the_data_changes_nothing()
	_the_report_says_what_each_item_does()
	_completed = true


func _things_do_what_they_are_made_for() -> void:
	var objects: Array = []
	for row in EXPECTED:
		objects.append(thing("%s_%s_%s" % [row[0], row[1], row[2]], row[0], row[1], row[2]))
	var content = load_pack(pack_of(objects))
	expect(content.ok, "the shared catalogue loads: %s" % [content.diagnostics])
	if not content.ok:
		return
	for row in EXPECTED:
		var definition = content.value.get_entity_definition(DomainId.entity_type(StringName("%s_%s_%s" % [row[0], row[1], row[2]])))
		for name in row[3]:
			expect(definition.has_capability(DomainId.capability(StringName(name))), "%s is %s" % [definition.id.value, name])
		for name in row[4]:
			expect(not definition.has_capability(DomainId.capability(StringName(name))), "%s is not %s" % [definition.id.value, name])
	expect_equal(_quality(content.value, "log_wood_L", "sittable"), 1.0, "a big log is a good seat")
	expect_equal(_quality(content.value, "plate_stone_M", "sittable"), 0.5, "a small slab is a poor one")
	expect_equal(_quality(content.value, "chunk_stone_L", "sittable"), 0.0, "a boulder is none")


func _quality(content, id: String, capability: String) -> float:
	return content.get_entity_definition(DomainId.entity_type(StringName(id))).composition.quality_of(StringName(capability))


func _a_material_is_one_entry() -> void:
	var pack := pack_of([thing("cane", "rod", "bamboo", "M"), thing("cup", "bowl", "bamboo", "S")])
	pack["materials"] = [BAMBOO]
	var run = start(pack, {"cane_1": "cane", "cup_1": "cup"})
	if run == null:
		return
	expect(can(run, "cane_1", "structural_member"), "a cane made of a new material holds things up")
	expect(can(run, "cup_1", "liquid_container"), "and a cup of it holds water")
	expect(not can(run, "cane_1", "binding_component"), "and it does not tie")
	expect_equal(band(run, "cane_1"), &"dry", "it can get wet, so it has that state")


func _a_form_and_an_affordance_are_one_entry_each() -> void:
	var ladle := FORM_TRAITS.duplicate()
	ladle["point"] = 0.9
	var pack := pack_of([thing("scoop", "ladle", "wood", "S")], {
		"forms": [{"id": "ladle", "family": "hollow", "traits": ladle}],
		"affordances": [{"id": "stirs", "perceived_by": "look", "when": {"form": {"cavity": {"min": 0.4}, "point": {"min": 0.8}}}}],
	})
	pack["events"] = [{"id": "stirred", "perceptible_roles": ["actor", "target"], "modalities": ["vision"]}]
	pack["actions"] = [{"id": "stir", "roles": ["actor", "target"], "requirements": {"kind": "has_capability", "role": "target", "capability": "stirs"}}]
	pack["resolutions"] = [{"id": "stir_default", "action": "stir", "event": "stirred"}]
	var run = start(pack, {"scoop_1": "scoop"})
	if run == null:
		return
	expect(can(run, "scoop_1", "stirs"), "a new affordance is derived for a new form")
	expect(run.content.capability_names().has(&"stirs"), "and is known like any other")
	var tags: Array = run.content.get_entity_definition(DomainId.entity_type(&"scoop")).perceivable_tags()
	expect(tags.any(func(tag): return tag.target.value == &"stirs" and tag.route == &"look"), "and can be seen")


func _parts_add_up() -> void:
	var axe := {"id": "axe", "parts": [
		{"role": "handle", "form": "rod", "material": "wood", "size": "M"},
		{"role": "blade", "form": "shard", "material": "flint", "size": "S", "joined_to": "handle"},
		{"role": "binding", "form": "cord", "material": "fiber", "size": "S", "joins": ["handle", "blade"]}]}
	var nut := {"id": "nut", "parts": [
		{"role": "shell", "form": "flask", "material": "husk", "size": "S"},
		{"role": "inside", "form": "chunk", "material": "flesh", "size": "S", "within": "shell"}]}
	var run = start(pack_of([axe, nut, thing("rod", "rod", "wood", "M"), thing("flint", "shard", "flint", "S"), thing("tie", "cord", "fiber", "S")]), {"axe_1": "axe", "nut_1": "nut"})
	if run == null:
		return
	expect(can(run, "axe_1", "cutting_edge"), "the axe cuts by its blade")
	expect(can(run, "axe_1", "graspable"), "and is held")
	expect(not can(run, "axe_1", "binding_component"), "what ties it is in use")
	expect(not can(run, "nut_1", "edible"), "the flesh is out of reach inside the shell")
	expect(can(run, "nut_1", "receives_impact"), "the shell can be struck")
	var weight := func(id): return run.content.get_entity_definition(DomainId.entity_type(StringName(id))).composition.weight
	expect(absf(weight.call("axe") - weight.call("rod") - weight.call("flint") - weight.call("tie")) < 0.000001, "its weight is that of its parts")


func _an_exception_is_written_on_the_object() -> void:
	var stool := thing("stool", "block", "stone", "L")
	stool["remove_capabilities"] = ["work_surface"]
	stool["capabilities"] = ["drinkable"]
	var run = start(pack_of([stool]), {"stool_1": "stool"})
	if run == null:
		return
	expect(not can(run, "stool_1", "work_surface") and can(run, "stool_1", "drinkable"), "an object may differ from what is derived")
	stool["remove_capabilities"] = ["edible"]
	refused(pack_of([stool]), "edible", "an exception that takes away what is not there")


func _content_without_composition_has_none() -> void:
	var pack := pack_of([{"id": "rock", "capabilities": ["graspable"]}])
	pack.erase("composition")
	var run = start(pack, {"rock_1": "rock"})
	if run == null:
		return
	expect(run.content.composition == null and run.content.get_entity_definition(DomainId.entity_type(&"rock")).composition == null, "old content has no composition")
	expect_equal(run.runtime.world_query.capability_quality(ref("rock_1"), DomainId.capability(&"graspable")), 1.0, "and what it does, it does fully")


func _nonsense_does_not_load() -> void:
	var good := thing("cup", "bowl", "wood", "S")
	expect(load_pack(pack_of([good])).ok, "the base of these cases loads")
	refused(pack_of([thing("cup", "bowll", "wood", "S")]), "bowll", "an unknown form")
	refused(pack_of([thing("cup", "bowl", "woood", "S")]), "woood", "an unknown material")
	refused(pack_of([thing("cup", "bowl", "wood", "XL")]), "XL", "an unknown size")
	refused(pack_of([thing("wall", "block", "sand", "M")]), "sand", "a form its material cannot take")
	refused(pack_of([{"id": "cup", "parts": []}]), "part", "an object of no parts")
	var twice := {"id": "cup", "parts": [good.parts[0], good.parts[0]]}
	refused(pack_of([twice]), "body", "two parts of one role")
	var loose := {"id": "cup", "parts": [good.parts[0].merged({"joined_to": "lid"})]}
	refused(pack_of([loose]), "lid", "a part joined to nothing")
	for name in FORM_TRAITS:
		var traits := FORM_TRAITS.duplicate()
		traits.erase(name)
		refused(pack_of([], {"forms": [{"id": "ladle", "family": "hollow", "traits": traits}]}), name, "a form without %s" % name)
	refused(pack_of([], {"forms": [{"id": "ladle", "traits": FORM_TRAITS}]}), "family", "a form without a family")
	refused(pack_of([], {"forms": [{"id": "ladle", "family": "hollow", "traits": FORM_TRAITS.merged({"mouth": "none"}, true)}]}), "mouth", "a hollow with no mouth")
	refused(pack_of([], {"forms": [{"id": "bowl", "family": "hollow", "traits": FORM_TRAITS}]}), "bowl", "a form the catalogue already has")
	for name in BAMBOO.traits:
		var material := BAMBOO.duplicate(true)
		material.traits.erase(name)
		var pack := pack_of([])
		pack["materials"] = [material]
		refused(pack, name, "a material without %s" % name)
	var heavy := BAMBOO.duplicate(true)
	heavy.traits["density"] = 3
	var pack := pack_of([])
	pack["materials"] = [heavy]
	refused(pack, "density", "a trait out of range")
	for bad in [{"form": {"cavityy": {"min": 0.4}}}, {"form": {"cavity": {"mn": 0.4}}}, {"form": {"cavity": {"min": 0.6, "max": 0.2}}}, {"form": {"mouth": "wise"}}, {"shape": {}}, {}]:
		refused(pack_of([], {"affordances": [{"id": "stirs", "when": bad}]}), "stirs", "an affordance when %s" % [bad])
	refused(pack_of([], {"affordances": [{"id": "stirs", "when": {"form": {"cavity": {"min": 0.4}}}, "blocked_by": {"moisture": ["wettish"]}}]}), "wettish", "a block by an unknown band")
	var tag := good.duplicate(true)
	tag["capabilities"] = ["grasspable"]
	refused(pack_of([tag]), "grasspable", "a capability nobody declares")
	var parts := good.duplicate(true)
	parts["material"] = "wood"
	refused(pack_of([parts]), "parts", "an object with parts and a material of its own")
	refused(pack_of([], {"shapes": []}), "shapes", "an unknown section")


func _the_order_of_the_data_changes_nothing() -> void:
	var objects := [thing("a", "bowl", "wood", "S"), thing("b", "log", "wood", "L"), thing("c", "sheet", "cloth", "M")]
	var forward = load_pack(pack_of(objects))
	objects.reverse()
	var backward = load_pack(pack_of(objects))
	for id in ["a", "b", "c"]:
		var type_id = DomainId.entity_type(StringName(id))
		expect_equal(forward.value.get_entity_definition(type_id).describe(), backward.value.get_entity_definition(type_id).describe(), "%s is the same" % id)


func _the_report_says_what_each_item_does() -> void:
	var content = load_pack(pack_of([thing("cup", "bowl", "glass", "S"), thing("rag", "sheet", "cloth", "M")], {
		"affordances": [{"id": "stirs", "when": {"form": {"cavity": {"min": 0.99}}}}]}))
	if not content.ok:
		expect(false, "the report pack loads: %s" % [content.diagnostics])
		return
	var report: Dictionary = CompositionReport.analyse(content.value)
	expect(report.edges.has("material:glass -> affordance:receives_impact"), "it says what glass gives")
	expect(report.notices.has("affordance:stirs: no form, material and size gives it"), "and what nothing gives: %s" % [report.notices])
	expect(report.reach["affordance:container"].has("cup"), "and which objects a rule reaches")
