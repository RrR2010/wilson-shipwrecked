extends RefCounted

## Composes the real services of the ledger slice for headless runs: perception by
## sight, the generic candidate source, the decision core, the step executor,
## grounded drive relief and the ledger. It decides nothing itself. The living
## scene does not use it.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const BeliefLearningService = preload("res://src/domain/cognition/belief_learning_service.gd")
const BeliefReconciliationService = preload("res://src/domain/cognition/belief_reconciliation_service.gd")
const BeliefLearningCoordinator = preload("res://src/application/simulation/belief_learning_coordinator.gd")
const PerceivedOpportunityService = preload("res://src/domain/cognition/perceived_opportunity_service.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const PerceivableTagClaimSource = preload("res://src/application/simulation/perceivable_tag_claim_source.gd")
const CoarseSightPerceptionSource = preload("res://src/application/simulation/coarse_sight_perception_source.gd")
const ExperienceRecorder = preload("res://src/application/simulation/experience_recorder.gd")
const DecisionCoreRouter = preload("res://src/application/simulation/decision_core_router.gd")
const DecisionCommitCoordinator = preload("res://src/application/simulation/decision_commit_coordinator.gd")
const InterruptingDecisionCommitCoordinator = preload("res://src/application/simulation/interrupting_decision_commit_coordinator.gd")
const ActivityStepExecutor = preload("res://src/application/simulation/activity_step_executor.gd")
const GroundedDriveConsequenceService = preload("res://src/application/simulation/grounded_drive_consequence_service.gd")
const SimulationOrchestrator = preload("res://src/application/simulation/simulation_orchestrator.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")
const RunRuntimeRestoreService = preload("res://src/infrastructure/persistence/run_runtime_restore_service.gd")
const EmotionAppraisalService = preload("res://src/application/simulation/emotion_appraisal_service.gd")
const BodyWeakeningService = preload("res://src/application/simulation/body_weakening_service.gd")
const ActorActService = preload("res://src/application/simulation/actor_act_service.gd")
const ActorActWorldAdvance = preload("res://src/application/simulation/actor_act_world_advance.gd")
const SuspicionService = preload("res://src/application/simulation/suspicion_service.gd")
const LessonConsequenceCoordinator = preload("res://src/application/simulation/lesson_consequence_coordinator.gd")
const OwnInstallEvidenceSource = preload("res://src/application/simulation/own_install_evidence_source.gd")
const LocationPerceptionSource = preload("res://src/application/simulation/location_perception_source.gd")
const CoarseLocation = preload("res://tools/experience_trace/coarse_location.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const HeadlessMotion = preload("res://tools/experience_trace/headless_motion.gd")
const WilsonBodyImpactConsequenceResolver = preload("res://src/application/simulation/wilson_body_impact_consequence_resolver.gd")
const PhysicalConsequenceWorldAdvanceDecorator = preload("res://src/application/simulation/physical_consequence_world_advance_decorator.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const DriveProgressionService = preload("res://src/domain/cognition/drive_progression_service.gd")
const NeedExposureService = preload("res://src/application/simulation/need_exposure_service.gd")
const SiteProjectCandidateSource = preload("res://src/domain/projects/site_project_candidate_source.gd")
const SiteProjectProgressService = preload("res://src/domain/projects/site_project_progress_service.gd")
const ProjectIdeaService = preload("res://src/domain/projects/project_idea_service.gd")

const STEP_SECONDS := 0.5
## Steps between periodic reviews.
const REVIEW_STEPS := 10


## The world clock of content that composes no environment: nothing moves on its own.
class StillWorld:
	extends RefCounted
	const WorldAdvanceResult = preload("res://src/application/simulation/world_advance_result.gd")

	func advance(_elapsed: float, _step):
		return WorldAdvanceResult.new()


class OneTraceSink:
	extends RefCounted
	var last = null

	func record(trace) -> void:
		last = trace


## What Wilson holds is his own state, not a remembered fact.
class Hands:
	extends RefCounted
	var _query

	func _init(query) -> void:
		_query = query

	func holds(subject, relation_name: StringName) -> bool:
		return not _query.find_relations(
			preload("res://src/domain/core/domain_id.gd").relation_type(relation_name), subject, preload("res://src/domain/core/runtime_world_ref.gd").wilson()
		).is_empty()


var content
var owners
var runtime
var motion
var source
var project_source
var progress
var ideas
var router
var recorder
var executor
## His needs over time, weather and shelter included.
var needs
var commit
var emotions
var appraisal
var suspicion
var weakening
var orchestrator
var clock := 0
## WilsonBodyImpactRule list set before start; observations wait for the next step.
var impact_rules: Array = []
var pending_observations: Array = []
## The latest lesson a caller saw, kept for traces and tests.
var last_lesson = null
var _sink := OneTraceSink.new()


## `definition` is a DeterministicScenarioDefinition; the seed, profile and initial
## needs are bootstrap inputs. Returns "" or why it could not start.
func start(p_content, definition, run_seed: int, profile, drive_values: Dictionary = {}) -> String:
	content = p_content
	definition.simulation.traits = profile.create_traits()
	definition.simulation.profile_knowledge = profile.knowledge
	definition.simulation.drive_values = drive_values.duplicate()
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(
		DeterministicScenarioDefinition.new(definition.scenario_name, run_seed, definition.simulation), content
	)
	if not boot.ok:
		return "%s %s" % [boot.code, boot.diagnostics]
	owners = boot.owners
	runtime = boot.runtime
	_wire()
	return ""


func believed():
	return BelievedWorld.new(owners.beliefs)


## One simulation step. Returns its SimulationStepTrace.
func step():
	clock += 1
	motion.tick()
	_follow()
	var triggers: Array = []
	if clock % REVIEW_STEPS == 1:
		triggers.append(ReconsiderationGate.Trigger.PERIODIC_REVIEW)
	router.last_record = null
	orchestrator.advance(SimulationStepContext.new(
		StringName("step_%d" % clock), STEP_SECONDS, clock * STEP_SECONDS, null, triggers, pending_observations
	))
	pending_observations = []
	needs.advance(STEP_SECONDS)
	return _sink.last


## Having walked to a thing elsewhere, he is where it is.
func _follow() -> void:
	var wilson = RuntimeWorldRef.wilson()
	var target = motion.get_target(wilson)
	if target != null and target.kind == RuntimeWorldRef.Kind.ENTITY and motion.get_status(wilson) == MotionPort.MotionStatus.ARRIVED:
		var place = runtime.world_query.get_runtime_place(target)
		if place != null:
			owners.wilson_world_state.move_to(place)


## A saved and restored copy. Its host step counter starts over, as after a load.
func restored_copy():
	var simulation_snapshot = SimulationSnapshotService.new().capture(
		owners.entities, owners.relations, owners.wilson_world_state, owners.beliefs, owners.current_intention,
		owners.drives, owners.projects, owners.associations, owners.habits, owners.episodes, owners.presence,
		owners.environment, owners.dynamic_processes, owners.actors, _body(),
		owners.actor_relationships, owners.run_random, owners.traits, owners.experience, owners.emotions, owners.suspicions, owners.project_ideas
	)
	var action_snapshot = ActionExecutionSnapshotService.new().capture(runtime.action_execution)
	var result = RunRuntimeRestoreService.new().restore(
		JSON.parse_string(JSON.stringify(simulation_snapshot)),
		JSON.parse_string(JSON.stringify(action_snapshot)),
		content
	)
	if not result.ok:
		push_error("restore failed: %s %s" % [result.code, result.diagnostics])
		return null
	var copy = get_script().new()
	copy.content = content
	copy.impact_rules = impact_rules
	copy.owners = result.simulation
	copy.runtime = result.runtime
	copy._wire()
	return copy


## Fresh owners and a restored run name the body differently.
func _body():
	return owners.wilson_body_state if "wilson_body_state" in owners else owners.wilson_body


func _wire() -> void:
	motion = HeadlessMotion.new()
	needs = DriveProgressionService.new(owners.drives, content.need_set().rates(), NeedExposureService.new(
		owners.environment, owners.wilson_world_state, runtime.world_query, owners.entities, content
	))
	source = ExperienceCandidateSource.new(
		owners.beliefs, owners.experience, owners.drives, content, Hands.new(runtime.world_query),
		owners.run_random, owners.traits.curiosity, owners.traits.risk_tolerance, &"actor",
		owners.emotions, _body(), owners.associations, owners.habits
	)
	ideas = ProjectIdeaService.new(
		owners.project_ideas, owners.projects, owners.beliefs, owners.experience, owners.drives, content,
		Hands.new(runtime.world_query), owners.run_random, owners.traits.curiosity
	)
	project_source = SiteProjectCandidateSource.new(
		owners.projects, owners.beliefs, owners.experience, owners.drives, content, Hands.new(runtime.world_query),
		owners.run_random, ideas, _body()
	)
	progress = SiteProjectProgressService.new(
		owners.projects, owners.experience, owners.drives, runtime.world_query, owners.entities, content,
		owners.beliefs, Hands.new(runtime.world_query), ideas
	)
	router = DecisionCoreRouter.new(
		owners.drives, owners.experience, owners.run_random, runtime.action_execution,
		owners.traits.curiosity, content.need_set(), owners.current_intention, owners.emotions, content
	)
	emotions = owners.emotions
	appraisal = EmotionAppraisalService.new(
		emotions, content, owners.beliefs, owners.associations, owners.drives, owners.current_intention, &"actor", owners.projects
	)
	weakening = BodyWeakeningService.new(_body(), owners.drives, content.weakening_definitions())
	recorder = ExperienceRecorder.new(owners.experience, owners.beliefs, content, owners.drives)
	executor = ActivityStepExecutor.new(motion, runtime.action_execution, owners.current_intention, content, RuntimeWorldRef.wilson())
	commit = InterruptingDecisionCommitCoordinator.new(
		runtime.activity_query, runtime.action_execution,
		DecisionCommitCoordinator.new(owners.current_intention, owners.run_random)
	)
	var learner = BeliefLearningService.new()
	var learning = BeliefLearningCoordinator.new(learner, owners.beliefs, BeliefReconciliationService.new(learner))
	var sight = CoarseSightPerceptionSource.new(
		runtime.world_query, owners.entities,
		PerceivableTagClaimSource.new(runtime.world_query, owners.entities, content), owners.beliefs
	)
	var consequences = GroundedDriveConsequenceService.new(owners.drives, content.need_relief_definitions(), runtime.world_query)
	suspicion = SuspicionService.new(
		owners.suspicions, owners.beliefs, owners.presence, content, owners.run_random, owners.traits.presence_growth
	)
	# Weather, renewal, growth and wear, in the orchestrator's contracted order; with
	# other actors in the content, they act after it and he remembers where things are.
	var world = runtime.world_advance if runtime.world_advance != null else StillWorld.new()
	var passive = sight
	if content.has_actor_profiles():
		world = ActorActWorldAdvance.new(world, ActorActService.new(
			owners.actors, owners.entities, runtime.world_query, content, runtime.action_execution,
			runtime.world_commands, owners.run_random.run_seed
		))
		var view = CoarseLocation.View.new(runtime.world_query, owners.entities)
		passive = CoarseLocation.new(sight, LocationPerceptionSource.new(view, runtime.world_query, view, RuntimeWorldRef.wilson(), 4.0))
	if not impact_rules.is_empty():
		world = PhysicalConsequenceWorldAdvanceDecorator.new(world, WilsonBodyImpactConsequenceResolver.new(
			RuntimeWorldRef.wilson(), _body(), DomainId.property(&"wilson_vitality"), impact_rules
		))
	orchestrator = SimulationOrchestrator.new(
		world, runtime.action_execution, runtime.world_commands, runtime.derived_invalidator,
		runtime.activity_query, runtime.perception_access, runtime.perception, learning,
		PerceivedOpportunityService.new(), owners.beliefs, [], router, commit, _sink,
		null, null, progress, project_source, [source], null, null, passive, null, null, executor,
		null, consequences, null, null, null, recorder, weakening, appraisal, suspicion,
		LessonConsequenceCoordinator.new(owners.associations, owners.habits, owners.episodes, owners.beliefs),
		OwnInstallEvidenceSource.new(runtime.world_query, owners.entities, content)
	)
