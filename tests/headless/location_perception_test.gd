extends SceneTree

## Location claims come only from perception; MISSING needs coverage (#133).

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const DefaultWorldQuery = preload("res://src/domain/world/default_world_query.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const BeliefLearningService = preload("res://src/domain/cognition/belief_learning_service.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const PerceivedOpportunityService = preload("res://src/domain/cognition/perceived_opportunity_service.gd")
const CoreRouter = preload("res://tests/support/core_router.gd")
const BeliefLearningCoordinator = preload("res://src/application/simulation/belief_learning_coordinator.gd")
const PassiveSpatialPerceptionSource = preload("res://src/application/simulation/passive_spatial_perception_source.gd")
const LocationPerceptionSource = preload("res://src/application/simulation/location_perception_source.gd")
const CompositePassivePerceptionSource = preload("res://src/application/simulation/composite_passive_perception_source.gd")
const SemanticPerceptualExposureResolver = preload("res://src/application/simulation/semantic_perceptual_exposure_resolver.gd")
const SpatialQueryPort = preload("res://src/application/simulation/spatial_query_port.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const SimulationOrchestrator = preload("res://src/application/simulation/simulation_orchestrator.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const DecisionCommitCoordinator = preload("res://src/application/simulation/decision_commit_coordinator.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const StaticWorldAdvance = preload("res://tests/headless/fixtures/static_world_advance.gd")
const InMemoryTraceSink = preload("res://tests/headless/fixtures/in_memory_trace_sink.gd")

const CONTENT := """
{
	"schema_version": 1,
	"properties": [{"id": "open", "family": "boolean"}],
	"entities": [
		{"id": "first_kind"},
		{"id": "second_kind"},
		{"id": "lidded", "capabilities": ["container"], "base_properties": {"open": false}}
	]
}
"""


class Candidates:
	extends RefCounted
	var refs: Array = []
	func has_pending_refresh() -> bool:
		return true
	func consume_refresh_candidates() -> Array:
		return refs.duplicate()


## Everything at Wilson's place is near and in sight; everything else is not.
class Spatial:
	extends SpatialQueryPort
	var world
	func metric_distance(from_ref, to_ref) -> float:
		return 1.0 if world.are_co_located(from_ref, to_ref) else 100.0
	func has_line_of_sight(_from_ref, _to_ref) -> bool:
		return true


class Island:
	extends RefCounted
	var entities
	var relations
	var wilson_world
	var query
	var candidates
	var beliefs
	var memory
	var source
	var coordinator
	var orchestrator
	var trace_sink
	var clock := 0

	func step() -> Array:
		clock += 1
		candidates.refs = []
		for entity in entities.entities():
			var ref = RuntimeWorldRef.entity(entity.id)
			if query.are_co_located(RuntimeWorldRef.wilson(), ref):
				candidates.refs.append(ref)
		orchestrator.advance(SimulationStepContext.new(StringName("step_%d" % clock), 0.5, clock * 0.5, null, []))
		return trace_sink.traces.back().stage_results[&"reconsideration_triggers"]

	func wilson_goes(place: StringName) -> Array:
		wilson_world.move_to(DomainId.place(place))
		return step()


var failures: Array[String] = []
var completed := false
var content


func _init() -> void:
	var loaded = ContentPackLoader.new().load_json(CONTENT)
	_check(loaded.ok, "content loads: %s" % str(loaded.diagnostics))
	if loaded.ok:
		content = loaded.value
		# A second object type needs no code.
		_moved_object(&"first_kind")
		_moved_object(&"second_kind")
		_containers()
		completed = true
	if not completed:
		failures.append("Test body did not complete")
	if failures.is_empty():
		print("PASS location_perception_test")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	print("FAIL location_perception_test")
	quit(1)


func _moved_object(kind: StringName) -> void:
	var island = _island()
	var thing = _add(island, &"thing_1", kind, &"beach")
	island.step()
	var seen: Dictionary = island.memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.KNOWN and seen.location.equals(_place(&"beach")), "seen thing is remembered at its place")
	island.wilson_goes(&"cliff")
	island.entities.set_place(thing.id, DomainId.place(&"grotto"))
	island.step()
	seen = island.memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.KNOWN and seen.location.equals(_place(&"beach")), "a thing moved unseen keeps its old place")
	var triggers: Array = island.wilson_goes(&"beach")
	seen = island.memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.MISSING and seen.location.equals(_place(&"beach")), "at the old place it is missed")
	_check(triggers.has(ReconsiderationGate.Trigger.ACTION_INVALIDATION), "the mismatch asks for reconsideration")
	_check(not island.step().has(ReconsiderationGate.Trigger.ACTION_INVALIDATION), "only once")
	_check(island.memory.query_last_seen(thing).searched.is_empty(), "looking around is not searching")
	island.wilson_goes(&"grotto")
	seen = island.memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.KNOWN and seen.location.equals(_place(&"grotto")), "finding it restores KNOWN")


func _containers() -> void:
	var island = _island()
	var box = _add(island, &"box_1", &"lidded", &"beach")
	var thing = _add(island, &"thing_1", &"first_kind", &"beach")
	var inside = WorldRelation.new(DomainId.relation_type(&"inside"), thing, box)
	island.entities.set_property_override(box.id, DomainId.property(&"open"), true)
	island.relations.add_relation(inside)
	island.step()
	_check(island.memory.query_last_seen(thing).location.equals(box), "seen in an open container")
	# Closed: the inside has no coverage, so nothing is contradicted.
	island.wilson_goes(&"cliff")
	island.entities.set_property_override(box.id, DomainId.property(&"open"), false)
	island.relations.remove_relation(inside)
	island.entities.set_place(thing.id, DomainId.place(&"grotto"))
	island.wilson_goes(&"beach")
	_check(island.memory.query_last_seen(thing).status == LocationMemory.Status.KNOWN, "a closed container contradicts nothing")
	island.entities.set_property_override(box.id, DomainId.property(&"open"), true)
	island.step()
	_check(island.memory.query_last_seen(thing).status == LocationMemory.Status.MISSING, "opened and empty, it is missed")


func _island() -> Island:
	var island = Island.new()
	island.entities = EntityStore.new()
	island.relations = WorldRelationStore.new()
	island.wilson_world = WilsonWorldState.new(DomainId.place(&"beach"))
	island.beliefs = BeliefStore.new()
	island.memory = LocationMemory.new(island.beliefs)
	var intentions = CurrentIntentionStore.new()
	var runtime = RunRuntimeComposer.new().compose(
		island.entities, island.relations, island.wilson_world, island.beliefs, intentions, content
	).composition
	island.query = runtime.world_query
	island.candidates = Candidates.new()
	var spatial = Spatial.new()
	spatial.world = island.query
	var exposure = SemanticPerceptualExposureResolver.new(
		island.query, DomainId.relation_type(&"inside"), DomainId.capability(&"container"), DomainId.property(&"open")
	)
	var passive = PassiveSpatialPerceptionSource.new(
		island.candidates, spatial, RuntimeWorldRef.wilson(), DomainId.relation_type(&"perceptibly_near"), 4.0,
		&"vision", 0.9, island.query, exposure
	)
	var locations = LocationPerceptionSource.new(passive, island.query, spatial, RuntimeWorldRef.wilson(), 4.0, exposure)
	island.coordinator = BeliefLearningCoordinator.new(BeliefLearningService.new(), island.beliefs, null, passive)
	island.trace_sink = InMemoryTraceSink.new()
	island.orchestrator = SimulationOrchestrator.new(
		StaticWorldAdvance.new(), runtime.action_execution, runtime.world_commands, runtime.derived_invalidator,
		runtime.activity_query, runtime.perception_access, runtime.perception, island.coordinator,
		PerceivedOpportunityService.new(), island.beliefs, [], CoreRouter.make(runtime.action_execution),
		DecisionCommitCoordinator.new(intentions), island.trace_sink,
		null, null, null, null, [], null, null,
		CompositePassivePerceptionSource.new([passive, locations])
	)
	return island


func _add(island: Island, id: StringName, kind: StringName, place: StringName):
	island.entities.add_entity(EntityInstance.new(DomainId.entity(id), DomainId.entity_type(kind), DomainId.place(place)))
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _place(id: StringName):
	return RuntimeWorldRef.place(DomainId.place(id))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
