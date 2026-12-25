extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const CoreRouter = preload("res://tests/support/core_router.gd")
const PerceivedOpportunityService = preload("res://src/domain/cognition/perceived_opportunity_service.gd")
const DecisionCommitCoordinator = preload("res://src/application/simulation/decision_commit_coordinator.gd")
const ActivityStepExecutor = preload("res://src/application/simulation/activity_step_executor.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const SimulationOrchestrator = preload("res://src/application/simulation/simulation_orchestrator.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")
const RunRuntimeRestoreService = preload("res://src/infrastructure/persistence/run_runtime_restore_service.gd")
const StaticWorldAdvance = preload("res://tests/headless/fixtures/static_world_advance.gd")
const InMemoryTraceSink = preload("res://tests/headless/fixtures/in_memory_trace_sink.gd")

const FIXTURE := "res://tests/headless/fixtures/step_executor_island.json"
const MAX_STEPS := 60

var _failures: Array[String] = []
var _completed := false


## Headless movement: a requested move arrives on the next tick, unless the
## target's route is blocked or the request is refused.
class FakeMotion:
	extends RefCounted
	var status: int = MotionPort.MotionStatus.IDLE
	var target = null
	var blocked: Array = []
	var refused: Array = []
	var never_arrives := false
	var requests: Array = []

	func request_move(_actor, target_ref) -> bool:
		if refused.has(String(target_ref.id.value)):
			return false
		requests.append(String(target_ref.id.value))
		target = target_ref
		status = MotionPort.MotionStatus.MOVING
		return true

	func cancel_move(_actor) -> void:
		target = null
		status = MotionPort.MotionStatus.CANCELLED

	func get_status(_actor) -> int:
		return status

	func get_target(_actor):
		return target

	func tick() -> void:
		if status != MotionPort.MotionStatus.MOVING or never_arrives:
			return
		status = MotionPort.MotionStatus.BLOCKED if blocked.has(String(target.id.value)) else MotionPort.MotionStatus.ARRIVED


class OneShotSource:
	extends RefCounted
	var pending: Array = []

	func generate() -> Array:
		var result := pending
		pending = []
		return result


class World:
	extends RefCounted
	var content
	var entities
	var relations
	var wilson_world
	var beliefs
	var intentions
	var random
	var runtime
	var motion
	var source
	var executor
	var orchestrator
	var trace_sink
	var clock := 0
	var results: Array = []

	func wire() -> void:
		motion = FakeMotion.new()
		source = OneShotSource.new()
		trace_sink = InMemoryTraceSink.new()
		executor = ActivityStepExecutor.new(motion, runtime.action_execution, intentions, content, RuntimeWorldRef.wilson())
		orchestrator = SimulationOrchestrator.new(
			StaticWorldAdvance.new(), runtime.action_execution, runtime.world_commands, runtime.derived_invalidator,
			runtime.activity_query, runtime.perception_access, runtime.perception, runtime.learning,
			PerceivedOpportunityService.new(), beliefs, [], CoreRouter.make(runtime.action_execution),
			DecisionCommitCoordinator.new(intentions, random), trace_sink,
			null, null, null, null, [source], null, null, null, null, null, executor
		)

	func step(triggers: Array = []):
		clock += 1
		motion.tick()
		var result = orchestrator.advance(SimulationStepContext.new(StringName("step_%d" % clock), 0.5, clock * 0.5, null, triggers))
		results.append(trace_sink.traces.back())
		return result


func _init() -> void:
	_run_slice()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS activity_step_executor_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL activity_step_executor_test: %d failure(s)" % _failures.size())
	quit(1)


func _run_slice() -> void:
	var loaded = ContentPackLoader.new().load_json(FileAccess.get_file_as_string(FIXTURE))
	_expect(loaded.ok, "fixture loads: %s" % str(loaded.diagnostics))
	if not loaded.ok:
		return
	var content = loaded.value

	_fetch_then_act(content, &"hard_thing", 7)
	_failed_attempt_is_perceived(content)
	_failure_case(content, "blocked route", func(world): world.motion.blocked = ["tool_1"], &"route_blocked")
	_failure_case(content, "refused move", func(world): world.motion.refused = ["tool_1"], &"move_rejected")
	_failure_case(content, "movement that never ends", func(world): world.motion.never_arrives = true, &"step_timed_out")
	_failure_case(content, "rejected start", func(world): pass, &"action_start_rejected", [ActivityStep.act(&"strike_default")])
	_refused_commit(content)
	_choosing_again_continues(content)
	_restore_mid_activity(content)
	_completed = true


func _build(content, tool_type: StringName, run_seed: int) -> World:
	var world = World.new()
	world.content = content
	world.entities = EntityStore.new()
	world.relations = WorldRelationStore.new()
	var place = DomainId.place(&"beach")
	world.entities.add_entity(EntityInstance.new(DomainId.entity(&"tool_1"), DomainId.entity_type(tool_type), place))
	world.entities.add_entity(EntityInstance.new(DomainId.entity(&"closed_1"), DomainId.entity_type(&"closed_thing"), place))
	world.wilson_world = WilsonWorldState.new(place)
	world.beliefs = BeliefStore.new()
	world.intentions = CurrentIntentionStore.new()
	world.random = RunRandomState.new(run_seed)
	world.runtime = RunRuntimeComposer.new().compose(
		world.entities, world.relations, world.wilson_world, world.beliefs, world.intentions,
		content, null, null, world.random
	).composition
	world.wire()
	return world


func _ref(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _candidate(steps: Array):
	var bindings = RoleBinding.new()
	bindings.bind(&"tool", _ref(&"tool_1"))
	bindings.bind(&"target", _ref(&"closed_1"))
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"try_opening"), bindings, DecisionRules.Rung.ROUTINE,
		[WorthReason.new(DecisionRules.Term.BODILY_NEED, 0.8, &"test", &"thirst")]
	)
	candidate.steps = steps
	return candidate


func _plan() -> Array:
	return [ActivityStep.fetch(&"tool", &"take_default"), ActivityStep.act(&"strike_default", &"target")]


func _choose(world: World, steps: Array) -> void:
	world.source.pending = [_candidate(steps)]
	world.step([ReconsiderationGate.Trigger.PERIODIC_REVIEW])


func _run_until_free(world: World) -> int:
	for count in range(MAX_STEPS):
		if not world.intentions.has_current():
			return count
		world.step()
	_failures.append("activity stalled")
	return MAX_STEPS


func _is_open(world: World) -> bool:
	return world.runtime.world_query.get_instance_property(_ref(&"closed_1"), DomainId.property(&"opened"))


func _perceived_events(world: World) -> Array:
	var names: Array = []
	for trace in world.results:
		for observed in trace.stage_results[&"perception"].observed_events:
			names.append(String(observed.event_type.value))
	return names


func _triggers(world: World) -> Array:
	var result: Array = []
	for trace in world.results:
		result.append_array(trace.stage_results[&"reconsideration_triggers"])
	return result


func _failure_reasons(world: World) -> Array:
	var reasons: Array = []
	for trace in world.results:
		var progress = trace.stage_results.get(&"intention_execution_progression")
		if progress != null and progress.get("trigger", -1) == ReconsiderationGate.Trigger.ACTION_INVALIDATION:
			reasons.append(progress.reason)
	return reasons


func _fetch_then_act(content, tool_type: StringName, run_seed: int) -> void:
	var world = _build(content, tool_type, run_seed)
	_choose(world, _plan())
	_expect(world.intentions.has_current() and world.intentions.current().steps.size() == 2, "activity committed with two steps")
	_run_until_free(world)
	_expect_equal(world.motion.requests, ["tool_1", "closed_1"], "moves to the tool, then to the target")
	_expect_equal(_perceived_events(world).size(), 2, "fetch and act are both perceived")
	_expect_equal(_perceived_events(world)[0], "item_taken", "the tool is taken first")
	var completions := _triggers(world).count(ReconsiderationGate.Trigger.ACTION_OR_INTENTION_COMPLETION)
	_expect_equal(completions, 1, "only the end of the activity asks what to do now")
	_expect_equal(_failure_reasons(world), [], "no failure in the working plan")


func _failed_attempt_is_perceived(content) -> void:
	var world = _build(content, &"soft_thing", 3)
	_choose(world, _plan())
	_run_until_free(world)
	_expect(not _is_open(world), "a soft tool opens nothing")
	_expect(_perceived_events(world).has("attempt_missed"), "the failed attempt is perceived: %s" % str(_perceived_events(world)))
	_expect(
		world.beliefs.entries().any(func(entry): return str(entry.proposition.claim.semantic_id.value) == "attempt_missed"),
		"the failed attempt reaches Wilson's beliefs"
	)


func _failure_case(content, label: String, break_world: Callable, reason: StringName, steps: Array = []) -> void:
	var world = _build(content, &"hard_thing", 3)
	break_world.call(world)
	_choose(world, steps if not steps.is_empty() else _plan())
	# The step's time limit is the slowest way out.
	for index in range(200):
		if not world.intentions.has_current():
			break
		world.step()
	_expect(not world.intentions.has_current(), "%s ends the activity" % label)
	_expect_equal(_failure_reasons(world), [reason], "%s raises invalidation with its reason" % label)
	_expect(_triggers(world).has(ReconsiderationGate.Trigger.ACTION_INVALIDATION), "%s is admitted for reconsideration" % label)
	_expect(world.motion.status != MotionPort.MotionStatus.MOVING, "%s leaves no movement behind" % label)


## The World refuses the committed effects: the item is already inside something.
func _refused_commit(content) -> void:
	var world = _build(content, &"hard_thing", 3)
	world.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"inside"), _ref(&"tool_1"), _ref(&"closed_1")))
	_choose(world, _plan())
	_run_until_free(world)
	_expect_equal(_failure_reasons(world), [&"world_commit_rejected"], "a refused commit ends the activity with its reason")
	_expect_equal(world.motion.requests, ["tool_1"], "the next step is not attempted")


func _choosing_again_continues(content) -> void:
	var world = _build(content, &"hard_thing", 3)
	_choose(world, _plan())
	for index in range(3):
		world.step()
	var before = world.intentions.current()
	var remaining: int = before.steps.size()
	_choose(world, _plan())
	_expect(world.intentions.current() == before, "choosing the running activity again keeps it")
	_expect(world.intentions.current().steps.size() <= remaining, "its steps do not restart")


## Saves after every step of a run and resumes from that save; each resumed run
## must end like the uninterrupted one.
func _restore_mid_activity(content) -> void:
	var reference = _build(content, &"hard_thing", 7)
	_choose(reference, _plan())
	var total := _run_until_free(reference)
	_expect(total > 3, "the activity spans several steps (%d)" % total)
	for saved_after in range(total):
		var world = _build(content, &"hard_thing", 7)
		_choose(world, _plan())
		for index in range(saved_after):
			world.step()
		var restored = _round_trip(world)
		if restored == null:
			return
		_expect_equal(restored.intentions.current().steps.size(), world.intentions.current().steps.size(), "steps restore (%d)" % saved_after)
		_expect_equal(restored.intentions.current().step_elapsed, world.intentions.current().step_elapsed, "step time restores (%d)" % saved_after)
		_run_until_free(restored)
		_expect_equal(_is_open(restored), _is_open(reference), "restored run ends like the reference (%d)" % saved_after)
		var events := _perceived_events(world) + _perceived_events(restored)
		_expect_equal(events, _perceived_events(reference), "no event is lost or repeated (%d)" % saved_after)


func _round_trip(world: World) -> World:
	var simulation_snapshot = SimulationSnapshotService.new().capture(
		world.entities, world.relations, world.wilson_world, world.beliefs, world.intentions,
		null, null, null, null, null, null, null, null, null, null, null, world.random
	)
	var action_snapshot = ActionExecutionSnapshotService.new().capture(world.runtime.action_execution)
	var result = RunRuntimeRestoreService.new().restore(
		JSON.parse_string(JSON.stringify(simulation_snapshot)),
		JSON.parse_string(JSON.stringify(action_snapshot)),
		world.content
	)
	_expect(result.ok, "restore succeeds: %s" % str(result.diagnostics))
	if not result.ok:
		return null
	var restored = World.new()
	restored.content = world.content
	restored.entities = result.simulation.entities
	restored.relations = result.simulation.relations
	restored.wilson_world = result.simulation.wilson_world_state
	restored.beliefs = result.simulation.beliefs
	restored.intentions = result.simulation.current_intention
	restored.random = result.simulation.run_random
	restored.runtime = result.runtime
	restored.wire()
	restored.clock = world.clock
	return restored


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
