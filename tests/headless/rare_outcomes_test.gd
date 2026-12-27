extends "res://tests/headless/support/composition_case.gd"

## Rare results: a cause to be seen raises the chance, each comes once a day and one
## that costs once a day in all, none costs him in need or takes the last of a kind, and
## a load remembers when they came.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RareChance = preload("res://src/domain/composition/rare_chance.gd")

const DAY := 960.0


func _run() -> void:
	_a_cause_raises_the_chance()
	_limits()
	_a_load_remembers()
	_it_happens_and_is_marked()
	_bad_records_are_refused()
	_completed = true


func _begin(rules: Array = []):
	var pack := pack_of([{"id": "mast", "parts": [{"role": "trunk", "form": "trunk", "material": "wood", "size": "L"}]},
		thing("ball", "sphere", "stone", "S"), thing("nut", "flask", "husk", "S"), thing("hammer", "chunk", "stone", "M"), thing("shard", "shard", "glass", "S")],
		{"rules": rules})
	pack["events"] = [{"id": "kicked", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "emits": [{"stimulus": "kicked", "strength": 1.0, "to": "target"}]}]
	pack["places"] = [{"id": "beach", "point": [0, 0]}]
	pack.scenario["wilson_point"] = [0, 0]
	var spots := {"mast": 2.5, "ball": 1.0, "ball_b": -4.0, "nut": 1.0, "nut_b": 5.0, "hammer": 6.0, "shard": 7.0}
	pack.scenario.placements = spots.keys().map(func(id): return {"id": id, "type": id.trim_suffix("_b"), "place": "beach", "point": [spots[id], 0]})
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value)
	expect(boot.ok, "the run starts: %s" % [boot.diagnostics])
	return {"owners": boot.owners, "runtime": boot.runtime, "content": content.value, "clock": 0} if boot.ok else null


static func _rare(when: Variant, costs: bool) -> RareChance:
	return RareChance.new({"base": 0.02, "raised": 0.2, "when": when, "costs": costs})


static func _bound(target: String, tool: String = "") -> RoleBinding:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"target", ref(target))
	if tool != "":
		bindings.bind(&"tool", ref(tool))
	return bindings


func _a_cause_raises_the_chance() -> void:
	var run = _begin()
	if run == null:
		return
	var luck = run.runtime.world_advance.reactor.luck
	expect_equal(luck.chance(&"a", _rare("heavy_blow", false), _bound("nut", "hammer"), ref("nut")), 0.2, "a heavy hard tool")
	expect_equal(luck.chance(&"a", _rare("heavy_blow", false), _bound("nut", "ball"), ref("nut")), 0.02, "a small stone")
	expect_equal(luck.chance(&"a", _rare("weaker_tool", false), _bound("nut", "shard"), ref("shard")), 0.2, "a brittle tool")
	expect_equal(luck.chance(&"a", _rare("weaker_tool", false), _bound("nut", "hammer"), ref("hammer")), 0.02, "a tough one")
	expect_equal(luck.chance(&"a", _rare("something_behind", false), _bound("ball"), ref("ball")), 0.2, "a trunk behind the ball")
	expect_equal(luck.chance(&"a", _rare("something_behind", false), _bound("ball_b"), ref("ball_b")), 0.02, "nothing behind the other")
	var damp := _rare({"state": {"moisture": ["damp", "soaked"]}}, false)
	expect_equal(luck.chance(&"a", damp, _bound("nut"), ref("nut")), 0.02, "a dry one")
	set_amount(run, "nut", 1.0)
	expect_equal(luck.chance(&"a", damp, _bound("nut"), ref("nut")), 0.2, "a soaked one")


func _limits() -> void:
	var run = _begin()
	if run == null:
		return
	var luck = run.runtime.world_advance.reactor.luck
	var dear := _rare("heavy_blow", true)
	var chance := func(id: StringName, of: RareChance, target: String) -> float: return luck.chance(id, of, _bound(target), ref(target))
	expect(chance.call(&"a", dear, "nut") > 0.0, "one that costs may come")
	expect_equal(chance.call(&"a", dear, "hammer"), 0.0, "but not to the last of its kind")
	luck.worst_need = func(): return 0.9
	expect_equal(chance.call(&"a", dear, "nut"), 0.0, "nor while his body is in need")
	expect(chance.call(&"b", _rare("heavy_blow", false), "nut") > 0.0, "a harmless one may")
	luck.worst_need = func(): return 0.0
	luck.came_about(&"a", dear)
	expect_equal(chance.call(&"c", dear, "nut"), 0.0, "no second one that costs on that day")
	expect(chance.call(&"b", _rare("heavy_blow", false), "nut") > 0.0, "a harmless one still")
	run.owners.environment.pass_time(DAY + 1.0)
	expect(chance.call(&"a", dear, "nut") > 0.0, "the next day it may come again")


func _a_load_remembers() -> void:
	var run = _begin()
	if run == null:
		return
	run.runtime.world_advance.reactor.luck.came_about(&"a", _rare("heavy_blow", true))
	var after = reloaded(run).runtime.world_advance.reactor.luck
	expect_equal(after.chance(&"b", _rare("heavy_blow", true), _bound("nut"), ref("nut")), 0.0, "the costly one of the day is kept")
	expect_equal(after.chance(&"a", _rare("heavy_blow", false), _bound("nut"), ref("nut")), 0.0, "and which it was")


func _it_happens_and_is_marked() -> void:
	const WorldEvent = preload("res://src/domain/actions/world_event.gd")
	var run = _begin([{"id": "jinx", "stimulus": "kicked", "receiver": {"form": {"id": "flask"}}, "effects": [{"effect": "roll_off"}],
		"rare": {"base": 0.25, "raised": 0.25, "when": "heavy_blow"}}])
	if run == null:
		return
	var marked := 0
	for turn in 60:
		for event in run.runtime.world_advance.react([WorldEvent.new(DomainId.event_definition(&"kicked"), null, _bound("nut"), &"kick")]).events:
			marked += int(event.rare_id == &"jinx")
		advance(run)
	expect_equal(marked, 1, "it came once that day, and its event says so")


func _bad_records_are_refused() -> void:
	expect(RareChance.problem({"base": 0.02, "raised": 0.1, "when": "bad_moon"}) != "", "an unknown cause is refused")
	expect(RareChance.problem({"base": 0.3, "raised": 0.4, "when": "laden"}) != "", "what is not rare is refused")
	expect(RareChance.problem({"base": 0.1, "raised": 0.02, "when": "laden"}) != "", "a cause that lowers it is refused")
	expect_equal(RareChance.problem({"base": 0.02, "raised": 0.1, "when": {"state": {"moisture": ["damp"]}}}), "", "a state is a cause")
