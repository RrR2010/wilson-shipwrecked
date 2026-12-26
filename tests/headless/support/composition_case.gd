extends SceneTree

## Shared body of the composition tests: small packs over the shared catalogue,
## and a World advanced without Wilson's mind.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")
const RunRuntimeRestoreService = preload("res://src/infrastructure/persistence/run_runtime_restore_service.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")

const STEP_SECONDS := 0.5

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	var label: String = get_script().resource_path.get_file().get_basename()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS %s" % label)
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL %s: %d failure(s)" % [label, _failures.size()])
	quit(1)


func _run() -> void:
	pass


## One object of one part.
static func thing(id: String, form: String, material: String, size: String) -> Dictionary:
	return {"id": id, "parts": [{"role": "body", "form": form, "material": material, "size": size}]}


## `objects` are entity records; `composition` adds to the shared catalogue.
func pack_of(objects: Array, composition: Dictionary = {}, conditions: Dictionary = {}) -> Dictionary:
	var section := {"uses_core": true}
	section.merge(composition, true)
	return {
		"schema_version": 1, "composition": section, "entities": objects.duplicate(true),
		"weather": [{"id": "clear", "min_duration": 100000, "max_duration": 100000, "conditions": conditions}],
		"weather_transitions": [{"from": "clear", "to": "clear", "weight": 1.0}],
		"scenario": {"name": "composition", "gameplay_seed": 1, "wilson_place": "beach", "placements": []},
	}


func load_pack(pack: Dictionary):
	return ContentPackLoader.new().load_dictionary(pack)


func refused(pack: Dictionary, words: String, label: String) -> void:
	var result = load_pack(pack)
	expect(not result.ok, "%s is refused" % label)
	if not result.ok:
		expect(str(result.diagnostics).contains(words), "%s: says '%s': %s %s" % [label, words, result.code, result.diagnostics])


## A run over the pack with one of each entity in `placed` (id -> type), or null.
func start(pack: Dictionary, placed: Dictionary, order: Array = []):
	var ids: Array = placed.keys() if order.is_empty() else order
	pack.scenario.placements = ids.map(func(id): return {"id": id, "type": placed[id], "place": "beach"})
	var content = load_pack(pack)
	expect(content.ok, "the pack loads: %s %s" % [content.code, content.diagnostics])
	if not content.ok:
		return null
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(layout.ok, "the layout loads: %s" % [layout.diagnostics])
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(layout.value, content.value)
	expect(boot.ok, "the run starts: %s" % [boot.diagnostics])
	return {"owners": boot.owners, "runtime": boot.runtime, "content": content.value, "clock": 0} if boot.ok else null


func advance(run: Dictionary, steps: int = 1) -> Array:
	var events: Array = []
	for index in steps:
		run.clock += 1
		var step = SimulationStepContext.new(StringName("step_%d" % run.clock), STEP_SECONDS, run.clock * STEP_SECONDS, null, [], [])
		var result = run.runtime.world_advance.advance(STEP_SECONDS, step)
		expect(result.diagnostics.is_empty(), "nothing went wrong: %s" % [result.diagnostics])
		events.append_array(result.events)
	return events


## Saved, written as text, and loaded again.
func reloaded(run: Dictionary) -> Dictionary:
	var result = RunRuntimeRestoreService.new().restore(
		JSON.parse_string(JSON.stringify(saved(run))),
		JSON.parse_string(JSON.stringify(ActionExecutionSnapshotService.new().capture(run.runtime.action_execution))),
		run.content
	)
	expect(result.ok, "the run loads")
	return {"owners": result.simulation, "runtime": result.runtime, "content": run.content, "clock": run.clock}


func saved(run: Dictionary) -> Dictionary:
	return SimulationSnapshotService.new().capture_owners(run.owners)


func relate(run: Dictionary, subject: String, relation: String, object: String) -> void:
	expect(run.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(StringName(relation)), ref(subject), ref(object))).ok, "%s %s %s" % [subject, relation, object])


static func ref(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


static func can(run: Dictionary, id: String, capability: String) -> bool:
	return run.runtime.world_query.has_authored_capability(ref(id), DomainId.capability(StringName(capability)))


static func amount(run: Dictionary, id: String, axis: String = "moisture") -> float:
	return float(run.runtime.world_query.get_instance_property(ref(id), DomainId.property(StringName(axis))))


static func band(run: Dictionary, id: String, axis: String = "moisture") -> StringName:
	return run.runtime.world_query.state_band(ref(id), StringName(axis))


func set_amount(run: Dictionary, id: String, value: float, axis: String = "moisture") -> void:
	expect(run.owners.entities.set_state(DomainId.entity(StringName(id)), run.content.composition.axis(StringName(axis)), value).ok, "%s starts at %s" % [id, value])


func expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	expect(actual == expected, "%s: %s, expected %s" % [label, actual, expected])
