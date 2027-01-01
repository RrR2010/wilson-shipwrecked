class_name AutonomyComposition
extends RefCounted

## The one composition of Wilson's autonomous loop over a bootstrapped run:
## perception by sight, the candidate sources, the decision core, the step
## executor, grounded consequences, emotions, lessons and the ledger. It owns no
## gameplay truth and decides nothing itself.
##
## The host provides the run (owners and runtime) and the ports that depend on
## presentation: `motion` (a MotionPort it progresses between steps) and, for
## content with other actors or with points, `view`, which answers `accessible_subjects()`,
## `metric_distance()` and `has_line_of_sight()`.

const OrchestratorParts = preload("res://src/application/simulation/orchestrator_parts.gd")
const DecisionParts = preload("res://src/application/simulation/decision_parts.gd")
const ShadowDecisions = preload("res://src/application/simulation/shadow_decisions.gd")
const BeliefLearningService = preload("res://src/domain/cognition/belief_learning_service.gd")
const BeliefReconciliationService = preload("res://src/domain/cognition/belief_reconciliation_service.gd")
const BeliefLearningCoordinator = preload("res://src/application/simulation/belief_learning_coordinator.gd")
const PerceivedOpportunityService = preload("res://src/domain/cognition/perceived_opportunity_service.gd")
const PerceivableTagClaimSource = preload("res://src/application/simulation/perceivable_tag_claim_source.gd")
const CoarseSightPerceptionSource = preload("res://src/application/simulation/coarse_sight_perception_source.gd")
const LocationPerceptionSource = preload("res://src/application/simulation/location_perception_source.gd")
const CompositePassivePerceptionSource = preload("res://src/application/simulation/composite_passive_perception_source.gd")
const ExperienceRecorder = preload("res://src/application/simulation/experience_recorder.gd")
const DecisionCommitCoordinator = preload("res://src/application/simulation/decision_commit_coordinator.gd")
const InterruptingDecisionCommitCoordinator = preload("res://src/application/simulation/interrupting_decision_commit_coordinator.gd")
const ActivityStepExecutor = preload("res://src/application/simulation/activity_step_executor.gd")
const GroundedDriveConsequenceService = preload("res://src/application/simulation/grounded_drive_consequence_service.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const EmotionAppraisalService = preload("res://src/application/simulation/emotion_appraisal_service.gd")
const FeltState = preload("res://src/application/simulation/felt_state.gd")
const BodyWeakeningService = preload("res://src/application/simulation/body_weakening_service.gd")
const ActorActService = preload("res://src/application/simulation/actor_act_service.gd")
const ActorActWorldAdvance = preload("res://src/application/simulation/actor_act_world_advance.gd")
const SuspicionService = preload("res://src/application/simulation/suspicion_service.gd")
const LessonConsequenceCoordinator = preload("res://src/application/simulation/lesson_consequence_coordinator.gd")
const OwnInstallEvidenceSource = preload("res://src/application/simulation/own_install_evidence_source.gd")
const RefusedAttemptEvidenceSource = preload("res://src/application/simulation/refused_attempt_evidence_source.gd")
const EpisodicMemoryService = preload("res://src/application/simulation/episodic_memory_service.gd")
const ThoughtService = preload("res://src/application/simulation/thought_service.gd")
const AttentionService = preload("res://src/application/simulation/attention_service.gd")
const HappeningService = preload("res://src/domain/world/happening_service.gd")
const MotionPort = preload("res://src/application/simulation/motion_port.gd")
const WilsonBodyImpactConsequenceResolver = preload("res://src/application/simulation/wilson_body_impact_consequence_resolver.gd")
const PhysicalConsequenceWorldAdvanceDecorator = preload("res://src/application/simulation/physical_consequence_world_advance_decorator.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const DriveProgressionService = preload("res://src/domain/cognition/drive_progression_service.gd")
const OngoingActRates = preload("res://src/application/simulation/ongoing_act_rates.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")
const NeedExposureService = preload("res://src/application/simulation/need_exposure_service.gd")
const SiteProjectProgressService = preload("res://src/domain/projects/site_project_progress_service.gd")
const SmellPerceptionSource = preload("res://src/application/simulation/smell_perception_source.gd")
const AreaSense = preload("res://src/domain/world/area_sense.gd")
const BoredomService = preload("res://src/application/simulation/boredom_service.gd")
const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const DreamService = preload("res://src/domain/projects/dream_service.gd")
const PlaceVisitPerceptionSource = preload("res://src/application/simulation/place_visit_perception_source.gd")

const STEP_SECONDS := 0.5
## Steps between periodic reviews.
const REVIEW_STEPS := 10
## How far a place is still in view, in the coarse spatial model.
const VIEW_DISTANCE := 4.0


## The world clock of content that composes no environment: nothing moves on its own.
class StillWorld:
	extends RefCounted
	const WorldAdvanceResult = preload("res://src/application/simulation/world_advance_result.gd")

	func advance(_elapsed: float, _step):
		return WorldAdvanceResult.new()


class LastTraceSink:
	extends RefCounted
	var last = null

	func record(trace) -> void:
		last = trace


var content
var owners
var runtime
var motion
var source
var project_source
## "Go look" and search.
var explore
## Location perception, for content that remembers where things are; else null.
var located
var progress
var ideas
var router
var recorder
var executor
## Whether he is running; the motion port's speed follows it.
var hurried := false
## His needs over time, weather and shelter included.
var needs
## Staying and discovering; null in content that says nothing of boredom.
var boredom = null
var commit
var emotions
var appraisal
var suspicion
var weakening
## What strong moments left him, and the thought to show; `thoughts.current` is null or a Thought.
var memory
var thoughts
## What he gives a moment to between one thing and the next; null in content without pace.
var attention = null
var orchestrator
var clock := 0
var _sink := LastTraceSink.new()


## `impact_rules` is a WilsonBodyImpactRule list for the host's physical observations.
func _init(p_content, p_owners, p_runtime, p_motion, view = null, impact_rules: Array = []) -> void:
	assert(p_content != null and p_owners != null and p_runtime != null, "AutonomyComposition requires content and a bootstrapped run")
	assert(p_motion != null, "AutonomyComposition requires a motion port")
	assert(view != null or not _remembers_locations(p_content, p_owners), "Content with other actors or points requires a view")
	content = p_content
	owners = p_owners
	runtime = p_runtime
	motion = p_motion
	_wire(view, impact_rules)
	_set_pace()


## One simulation step, with the host's physical observations since the last one.
## Returns its SimulationStepTrace.
func step(observations: Array = []):
	clock += 1
	_follow()
	var triggers: Array = []
	if clock % REVIEW_STEPS == 1:
		triggers.append(ReconsiderationGate.Trigger.PERIODIC_REVIEW)
	router.last_record = null
	orchestrator.advance(SimulationStepContext.new(
		StringName("step_%d" % clock), STEP_SECONDS, clock * STEP_SECONDS, null, triggers, observations
	))
	_set_pace()
	return _sink.last


## He walks, or runs while something hurries him. Read from what a save holds, so
## a restored run goes on at the same speed.
func _set_pace() -> void:
	if content.movement == null:
		return
	var affect := {}
	for state in owners.emotions.active():
		var name := String(state.emotion)
		affect[name] = maxf(affect.get(name, 0.0), state.intensity())
	var need := 0.0
	for definition in content.need_set().definitions():
		if definition.kind == NeedDefinition.KIND_BODILY and definition.hurries:
			need = maxf(need, owners.drives.value(definition.id))
	var current = owners.current_intention.current()
	hurried = content.movement.hurried(affect, need, &"" if current == null else current.intention_id.value)
	motion.speed = content.movement.run if hurried else content.movement.walk


## The switch of the shadow run: from now on each choice is also asked of the backward
## planner and noted in what this returns. What he does stays the same.
func decide_in_shadow() -> ShadowDecisions:
	router.shadow = ShadowDecisions.new(source, project_source, DecisionParts.Mind.of(owners), content)
	return router.shadow


## From now on a work left alone calls him, and is given up after two days. Nothing in
## the game asks for it until a save holds all that goes with it.
func pull_over_time() -> void:
	progress.pull_over_time = true


## From now on a need shows before it acts, and a large relief leaves him a pause.
## Nothing in the game asks for it until a save holds what goes with it.
func show_needs() -> void:
	if attention != null:
		attention.shows_needs = true


## From now on what he is after holds the acts of its plan together, in choices of the
## planner (decide_in_shadow, leading). Nothing in the game asks for it until a save
## holds what he is after.
func hold_pursuit() -> void:
	router.holds_pursuit = true


## From now on what he sees may leave the seed of a dream, which a pause brings to mind and
## which waits while a work is under way; a work every way has failed him for is shelved.
## Nothing in the game asks for it until a save holds what goes with it.
func dream() -> void:
	progress.dreams = DreamService.new(owners.project_ideas, owners.projects, owners.beliefs, content, DecisionParts.Hands.new(runtime.world_query))
	if attention != null:
		attention.dreams = progress.dreams


## From now on anger ends because what he is angry at gave way, he tried often enough or
## he was eased, not at his first answer. Nothing in the game asks for it until a save
## holds how often he tried.
func end_anger_for_a_reason() -> void:
	var beliefs = owners.beliefs
	var composed = content.composition
	var hands = DecisionParts.Hands.new(runtime.world_query)
	appraisal.answers_a_wrong = func(action, bindings) -> bool:
		return action.confronts != null and Evaluator.new(BelievedWorld.of(beliefs), hands, &"actor", composed).evaluate(action.confronts, bindings) == Evaluator.Truth.TRUE
	appraisal.ends_for_a_reason = true


## What a run carries from step to step and no owner holds: the step counter (it
## sets the periodic review and names each step), what location perception saw at
## its last look, and the motion port's walk. A save keeps it beside the owners
## (RunSaveService); without it a loaded run goes another way.
func session_state() -> Dictionary:
	return {
		"clock": clock,
		"sight": null if located == null else located.memory_state(),
		"motion": motion.saved_state(),
	}


## For a composition just built over a restored run.
func restore_session_state(state: Dictionary) -> void:
	clock = state["clock"]
	if located != null:
		located.restore_memory_state(state["sight"])
	motion.restore_state(state["motion"])
	_set_pace()


## The one way new evidence revises what he believes.
static func learning_for(beliefs, in_view = null) -> BeliefLearningCoordinator:
	var learner = BeliefLearningService.new()
	return BeliefLearningCoordinator.new(learner, beliefs, BeliefReconciliationService.new(learner), in_view)


## Repeating loses its fun: what an act he has been doing lately still relieves of boredom.
func _boredom_share(need_id: StringName, outcome) -> float:
	if not content.need_set().boredom_ids().has(need_id):
		return 1.0
	var believed = BelievedWorld.of(owners.beliefs)
	var kinds := {}
	for role in outcome.bindings.role_names():
		if role != &"actor":
			kinds[role] = believed.kind_of(outcome.bindings.get_subject(role))
	var entry = owners.experience.entry(outcome.action_id.value, kinds)
	return 1.0 if entry == null else entry.freshness()


static func _remembers_locations(p_content, p_owners) -> bool:
	return p_content.has_actor_profiles() or p_owners.wilson_world_state.point != null


## Having walked to a thing elsewhere, he is where it is. With points he is where
## the walk has taken him, and what he carries comes along.
func _follow() -> void:
	var wilson = RuntimeWorldRef.wilson()
	var target = motion.get_target(wilson)
	var arrived: bool = target != null and motion.get_status(wilson) == MotionPort.MotionStatus.ARRIVED
	if arrived:
		_end_search(target)
	var here = owners.wilson_world_state.point
	if here == null:
		if arrived and target.kind == RuntimeWorldRef.Kind.ENTITY:
			var place = runtime.world_query.get_runtime_place(target)
			if place != null:
				owners.wilson_world_state.move_to(place)
		return
	var at = motion.get_point(wilson)
	if at == null:
		return
	var place = null
	if arrived and at == runtime.world_query.get_runtime_point(target):
		place = runtime.world_query.get_runtime_place(target)
	elif at != here:
		place = runtime.world_query.place_nearest(at)
	if place != null:
		owners.wilson_world_state.move_to(place, at)
		_carry(wilson, place, at, {})


## Having walked to where he was searching, that place is searched.
func _end_search(target) -> void:
	var current = owners.current_intention.current()
	if current != null and current.bindings.has(&"place") and current.bindings.get_subject(&"place").equals(target):
		explore.record_outcome(current.intention_id, current.bindings)


## What is held by, in or on the mover is where the mover is.
func _carry(mover, place, point, seen: Dictionary) -> void:
	for name in RelationTypes.with_trait(RelationType.STORED):
		for relation in runtime.world_query.find_relations(DomainId.relation_type(name), null, mover):
			var subject = relation.subject
			if subject.kind != RuntimeWorldRef.Kind.ENTITY or seen.has(subject.key()):
				continue
			seen[subject.key()] = true
			owners.entities.set_place(subject.id, place, point)
			_carry(subject, place, point, seen)


func _wire(view, impact_rules: Array) -> void:
	var mind = DecisionParts.Mind.of(owners)
	var decisions = DecisionParts.new(content, mind, runtime.world_query)
	source = decisions.source
	ideas = decisions.ideas
	project_source = decisions.project_source
	explore = decisions.explore
	var exposure = NeedExposureService.new(
		owners.environment, owners.wilson_world_state, runtime.world_query, owners.entities, content
	)
	if content.boredom != null:
		boredom = BoredomService.new(content.boredom, owners.attention, owners.drives, owners.beliefs,
				runtime.world_query, content.need_set().boredom_ids(), exposure)
		exposure = boredom
	needs = DriveProgressionService.new(owners.drives, content.need_set().rates(),
			OngoingActRates.new(runtime.action_execution, content, exposure, &"actor", runtime.world_query, owners.entities))
	progress = SiteProjectProgressService.new(
		owners.projects, owners.experience, owners.drives, runtime.world_query, owners.entities, content,
		owners.beliefs, decisions.hands, ideas
	)
	router = DecisionParts.router(content, mind, runtime.action_execution, owners.current_intention, owners.run_random, decisions.hands, decisions.cover)
	emotions = owners.emotions
	appraisal = EmotionAppraisalService.new(
		emotions, content, owners.beliefs, owners.associations, owners.drives, owners.current_intention, &"actor", owners.projects,
		owners.attention if content.attention != null else null
	)
	if content.feelings != null:
		appraisal.felt_state = FeltState.new(content, owners.drives, emotions, owners.associations, owners.beliefs, owners.environment, decisions.hands)
	weakening = BodyWeakeningService.new(mind.body, owners.drives, content.weakening_definitions(), content.knocks)
	var reactor = runtime.world_advance.get("reactor") if runtime.world_advance != null else null
	if reactor != null and reactor.luck != null:
		var bodily: Array = content.weakening_definitions().map(func(each): return each.need_id).filter(func(need_id): return need_id != &"")
		# Capture the drives store only: capturing owners closes a cycle back to this lambda and leaks the whole run.
		var drives = owners.drives
		reactor.luck.worst_need = func(): return bodily.reduce(func(most, need_id): return maxf(most, drives.value(need_id)), 0.0)
	recorder = ExperienceRecorder.new(owners.experience, owners.beliefs, content, owners.drives)
	executor = ActivityStepExecutor.new(motion, runtime.action_execution, owners.current_intention, content, RuntimeWorldRef.wilson(), &"actor", owners.happenings,
		runtime.world_query, owners.attention if content.attention != null else null)
	commit = InterruptingDecisionCommitCoordinator.new(
		runtime.activity_query, runtime.action_execution,
		DecisionCommitCoordinator.new(owners.current_intention, owners.run_random)
	)
	var tag_claims = PerceivableTagClaimSource.new(runtime.world_query, owners.entities, content)
	var sight = CoarseSightPerceptionSource.new(runtime.world_query, owners.entities, tag_claims, owners.beliefs)
	memory = EpisodicMemoryService.new(owners.episodes, emotions, owners.beliefs, content)
	thoughts = ThoughtService.new(content, owners.beliefs, owners.current_intention, &"actor", owners.attention if content.attention != null else null)
	suspicion = SuspicionService.new(
		owners.suspicions, owners.beliefs, owners.presence, content, owners.run_random, owners.traits.presence_growth
	)
	# Weather, renewal, growth and wear, in the orchestrator's contracted order; with
	# other actors in the content, they act after it and he remembers where things are.
	var world = runtime.world_advance if runtime.world_advance != null else StillWorld.new()
	var sources: Array = [sight]
	if AreaSense.is_used_by(content):
		sources.append(SmellPerceptionSource.new(AreaSense.new(owners.entities, runtime.world_query, content), owners.beliefs, content))
	located = null
	if content.has_actor_profiles():
		world = ActorActWorldAdvance.new(world, ActorActService.new(
			owners.actors, owners.entities, runtime.world_query, content, runtime.action_execution,
			runtime.world_commands, owners.run_random.run_seed
		))
	if _remembers_locations(content, owners):
		located = LocationPerceptionSource.new(view, runtime.world_query, view, RuntimeWorldRef.wilson(), VIEW_DISTANCE)
		sources.append(located)
		if owners.wilson_world_state.point != null:
			sources.append(PlaceVisitPerceptionSource.new(runtime.world_query, owners.beliefs))
	var passive = sight if sources.size() == 1 else CompositePassivePerceptionSource.new(sources)
	if not impact_rules.is_empty():
		world = PhysicalConsequenceWorldAdvanceDecorator.new(world, WilsonBodyImpactConsequenceResolver.new(
			RuntimeWorldRef.wilson(), mind.body, DomainId.property(&"wilson_vitality"), impact_rules
		))

	var parts := OrchestratorParts.new()
	parts.world_advance = world
	# The decision core's sources already offer what answers a need, so there is
	# no drive candidate source; crossing an urgency band only asks him to think.
	parts.drive_progression = needs
	parts.action_execution = runtime.action_execution
	parts.world_commands = runtime.world_commands
	parts.derived_invalidator = runtime.derived_invalidator
	parts.activity_query = runtime.activity_query
	parts.perception_access = runtime.perception_access
	parts.perception = runtime.perception
	parts.learning = learning_for(owners.beliefs, located)
	parts.opportunity_service = PerceivedOpportunityService.new()
	parts.belief_store = owners.beliefs
	parts.decision_router = router
	parts.decision_commit = commit
	parts.trace_sink = _sink
	parts.project_contribution = progress
	parts.project_candidate_source = project_source
	parts.additional_candidate_sources = [source, explore]
	if content.attention != null:
		parts.additional_candidate_sources.append(decisions.leisure)
	if decisions.cover_source != null:
		parts.additional_candidate_sources.append(decisions.cover_source)
	parts.passive_perception_source = passive
	parts.selected_intention_executor = executor
	parts.grounded_drive_consequence = GroundedDriveConsequenceService.new(
		owners.drives, content.need_relief_definitions(), runtime.world_query,
		Callable() if boredom == null else _boredom_share
	)
	parts.boredom = boredom
	parts.experience_recorder = recorder
	parts.body_weakening = weakening
	parts.emotion_appraisal = appraisal
	parts.suspicion = suspicion
	parts.lesson_consequences = LessonConsequenceCoordinator.new(owners.associations, owners.habits, owners.episodes, owners.beliefs)
	parts.own_act_evidence = OwnInstallEvidenceSource.new(runtime.world_query, owners.entities, content)
	for axis in [] if content.composition == null else content.composition.axes():
		if not axis.perceived_by.has(&"look"):
			owners.beliefs.unseen_states[axis.property_id.value] = true
	parts.refused_attempt_evidence = RefusedAttemptEvidenceSource.new(tag_claims, content, owners.beliefs)
	parts.episodic_memory = memory
	parts.thoughts = thoughts
	parts.happenings = HappeningService.new(owners.happenings, content, owners.entities)
	if content.attention != null:
		attention = AttentionService.new(
			owners.attention, owners.happenings, content, owners.current_intention, owners.beliefs, owners.drives,
			owners.traits, executor, emotions, decisions.hands, null if content.composition == null else ThingLikeness.new(content)
		)
		parts.attention = attention
	orchestrator = parts.build()
