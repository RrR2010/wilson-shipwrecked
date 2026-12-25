# FROZEN (#156): this is the old living scene. No new features; delete right after build step 19 (see docs/PROJECT_CONTROL.md).
extends Node3D

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")
const EventDefinition = preload("res://src/domain/content/event_definition.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const QuantityReplenishmentDefinition = preload("res://src/domain/world/quantity_replenishment_definition.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const BeliefBootstrapSeed = preload("res://src/application/bootstrap/belief_bootstrap_seed.gd")
const ProjectBootstrapSeed = preload("res://src/application/bootstrap/project_bootstrap_seed.gd")
const HabitBootstrapSeed = preload("res://src/application/bootstrap/habit_bootstrap_seed.gd")
const ActorStateBootstrapSeed = preload("res://src/application/bootstrap/actor_state_bootstrap_seed.gd")
const ActorRelationshipBootstrapSeed = preload("res://src/application/bootstrap/actor_relationship_bootstrap_seed.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const ActionDefinition = preload("res://src/domain/actions/action_definition.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionResolutionDefinition = preload("res://src/domain/actions/action_resolution_definition.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const AuthoredToolOpportunitySource = preload("res://src/domain/cognition/authored_tool_opportunity_source.gd")
const AuthoredChestOpportunitySource = preload("res://src/domain/cognition/authored_chest_opportunity_source.gd")
const GroundedContainerInspectionEvidenceSource = preload("res://src/application/simulation/grounded_container_inspection_evidence_source.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DriveProgressionService = preload("res://src/domain/cognition/drive_progression_service.gd")
const DriveCandidateDefinition = preload("res://src/domain/cognition/drive_candidate_definition.gd")
const DriveCandidateSource = preload("res://src/domain/cognition/drive_candidate_source.gd")
const NeedDrivenInvestigationCandidateSource = preload("res://src/domain/cognition/need_driven_investigation_candidate_source.gd")
const ObservableAmbientWeatherSource = preload("res://src/application/simulation/observable_ambient_weather_source.gd")
const ObservablePropertyCueRule = preload("res://src/domain/cognition/observable_property_cue_rule.gd")
const CompositePassivePerceptionSource = preload("res://src/application/simulation/composite_passive_perception_source.gd")
const AlreadyProtectedCandidateFilter = preload("res://src/application/simulation/already_protected_candidate_filter.gd")
const DriveConsequenceDefinition = preload("res://src/domain/cognition/drive_consequence_definition.gd")
const IntentionCompletionDefinition = preload("res://src/domain/cognition/intention_completion_definition.gd")
const PerceivedOpportunityDefinition = preload("res://src/domain/cognition/perceived_opportunity_definition.gd")
const PerceivedOpportunityService = preload("res://src/domain/cognition/perceived_opportunity_service.gd")
const DriveBackedBelievedOpportunityCandidateSource = preload("res://src/domain/cognition/drive_backed_believed_opportunity_candidate_source.gd")
const PerceivedCueService = preload("res://src/domain/cognition/perceived_cue_service.gd")
const ObservedEventCueRule = preload("res://src/domain/cognition/observed_event_cue_rule.gd")
const PerceivedHabitCandidateSource = preload("res://src/domain/cognition/perceived_habit_candidate_source.gd")
const DecisionRouter = preload("res://src/domain/cognition/decision_router.gd")
const ProjectDefinition = preload("res://src/domain/projects/project_definition.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ProjectContributionService = preload("res://src/domain/projects/project_contribution_service.gd")
const ProjectCandidateSource = preload("res://src/domain/projects/project_candidate_source.gd")
const WeatherDefinition = preload("res://src/domain/world/weather_definition.gd")
const WeatherTransitionDefinition = preload("res://src/domain/world/weather_transition_definition.gd")
const ActorProfileDefinition = preload("res://src/domain/actors/actor_profile_definition.gd")
const ActorBehaviorRule = preload("res://src/domain/actors/actor_behavior_rule.gd")
const ShallowActorAdvanceService = preload("res://src/domain/actors/shallow_actor_advance_service.gd")
const DecisionCommitCoordinator = preload("res://src/application/simulation/decision_commit_coordinator.gd")
const InterruptingDecisionCommitCoordinator = preload("res://src/application/simulation/interrupting_decision_commit_coordinator.gd")
const TargetedActionExecutionCoordinator = preload("res://src/application/simulation/targeted_action_execution_coordinator.gd")
const DirectTargetMotionExecutionCoordinator = preload("res://src/application/simulation/direct_target_motion_execution_coordinator.gd")
const CompositeSelectedIntentionExecutor = preload("res://src/application/simulation/composite_selected_intention_executor.gd")
const GroundedDriveConsequenceService = preload("res://src/application/simulation/grounded_drive_consequence_service.gd")
const GroundedIntentionCompletionService = preload("res://src/application/simulation/grounded_intention_completion_service.gd")
const PerceivedContextTransitionTriggerSource = preload("res://src/application/simulation/perceived_context_transition_trigger_source.gd")
const SemanticDueScheduler = preload("res://src/application/simulation/semantic_due_scheduler.gd")
const DueElapsedGate = preload("res://src/application/simulation/due_elapsed_gate.gd")
const ShallowActorMotionCoordinator = preload("res://src/application/simulation/shallow_actor_motion_coordinator.gd")
const SimulationOrchestrator = preload("res://src/application/simulation/simulation_orchestrator.gd")
const PassiveSpatialPerceptionSource = preload("res://src/application/simulation/passive_spatial_perception_source.gd")
const GodotSpatialQueryAdapter = preload("res://src/infrastructure/spatial/godot_spatial_query_adapter.gd")
const BeliefLearningService = preload("res://src/domain/cognition/belief_learning_service.gd")
const BeliefReconciliationService = preload("res://src/domain/cognition/belief_reconciliation_service.gd")
const BeliefLearningCoordinator = preload("res://src/application/simulation/belief_learning_coordinator.gd")
const GodotSceneSpatialRegistry = preload("res://src/infrastructure/spatial/godot_scene_spatial_registry.gd")
const GodotMotionAdapter = preload("res://src/infrastructure/spatial/godot_motion_adapter.gd")
const GodotSimulationHost = preload("res://src/infrastructure/spatial/godot_simulation_host.gd")

const SCENARIO_NAME := &"living_island_playground"
const GAMEPLAY_SEED := 61007
const MAX_NAVIGATION_SYNC_FRAMES := 120
const SHELTER_REQUIRED_CONTRIBUTIONS := 100
const FOOD_INITIAL_QUANTITY := 3
const SECOND_FOOD_INITIAL_QUANTITY := 8
const SHELTER_RESOURCE_QUANTITY := 100
const FOOD_VISIBILITY_RADIUS := 4.0
const CLEAR_DURATION_SECONDS := 24.0
const RAIN_DURATION_SECONDS := 12.0

var _owners
var _motion
var _host
var _action_execution
var _activity_query
var _wilson_ref
var _food_ref
var _second_food_ref
var _shelter_ref
var _rest_ref
var _curiosity_ref
var _spyglass_ref
var _chest_ref
var _chest_item_ref
var _tool_world_query
var _gerald_ref
var _shelter_project_id
var _gerald_service
var _gerald_motion_coordinator
var _gerald_last_semantic_time := 0.0
var _gerald_motion_requests := 0
var _gerald_arrivals := 0
var _trace_sink := TraceSink.new()
var _regrowth_observer
var _boot_error := ""


class TraceSink:
	extends RefCounted
	var traces: Array = []
	var grounded_consumptions := 0
	var grounded_rests := 0
	var grounded_explorations := 0
	var grounded_intention_completions := 0
	var grounded_project_contributions := 0
	var latest_committed_decision
	var need_driven_investigation_offers := 0
	## Optional read-only observer (diagnostics). Receives every step trace before
	## the bounded buffer drops it. Never a gameplay input.
	var observer := Callable()

	func record(trace) -> void:
		if observer.is_valid():
			observer.call(trace)
		traces.append(trace)
		for candidate in trace.stage_results.get(&"decision_candidates", []):
			if candidate != null and candidate.provenance.get("source", "") == "need_driven_investigation":
				need_driven_investigation_offers += 1
		var decision_commit = trace.stage_results.get(&"intention_commit")
		if decision_commit != null and decision_commit.ok:
			latest_committed_decision = trace
		var action_progress = trace.stage_results.get(&"action_progress")
		if action_progress != null and action_progress.new_outcome != null:
			var action_value := String(action_progress.new_outcome.action_id.value)
			match action_value:
				"consume_food":
					grounded_consumptions += 1
				"rest":
					grounded_rests += 1
				"inspect_curiosity":
					grounded_explorations += 1
		var intention_result = trace.stage_results.get(&"intention_completion")
		if intention_result != null and intention_result.code == &"intention_completion_applied":
			grounded_intention_completions += 1
		var project_result = trace.stage_results.get(&"project_progression")
		if project_result is Dictionary:
			grounded_project_contributions += project_result.get("applied", []).size()
		if traces.size() > 64:
			traces.pop_front()


## Only the movement destination is swapped. The base executor still copies the
## original intention bindings into ActionExecution, including the real target.
## Different motion refs distinguish construction from rain sheltering even
## when both intentions name the same semantic shelter.
class ApproachActionExecutor extends TargetedActionExecutionCoordinator:
	var _subject: RuntimeWorldRef
	var _approach: RuntimeWorldRef

	func approach_from(subject: RuntimeWorldRef, approach: RuntimeWorldRef) -> ApproachActionExecutor:
		_subject = subject
		_approach = approach
		return self

	func _admit(intention_state) -> Dictionary:
		var admission := super._admit(intention_state)
		if admission.valid and _subject.equals(admission.target_ref):
			admission.target_ref = _approach
		return admission


## Bounded broadphase of authored exposed objects, including portable tools.
## Metric distance and line-of-sight remain validated by SpatialQueryPort.
class ExposedWorldCandidates:
	extends RefCounted
	var foods: Array
	func _init(p_foods: Array) -> void:
		foods = p_foods.duplicate()
	func has_pending_refresh() -> bool:
		return true
	func consume_refresh_candidates() -> Array:
		return foods.duplicate()
	func request_refresh() -> void:
		pass


func _ready() -> void:
	call_deferred("_bootstrap_and_start")


func _physics_process(_delta: float) -> void:
	_advance_gerald()


func _bootstrap_and_start() -> void:
	var content = ContentRegistry.new()
	var weather_worsened = DomainId.event_definition(&"weather_worsened")
	var weather_improved = DomainId.event_definition(&"weather_improved")
	var hunger_relief_property = DomainId.property(&"hunger_relief")
	var chest_open_property = DomainId.property(&"chest_open")
	var regrowth_capacity_property = DomainId.property(&"regrowth_capacity")
	var regrowth_progress_property = DomainId.property(&"regrowth_progress")
	var visual_variant_property = DomainId.property(&"visual_variant")
	var authored_results: Array = [
		content.register_property_definition(PropertyDefinition.new(hunger_relief_property, PropertyDefinition.ValueFamily.NUMBER, 0.0, 1.0)),
		content.register_property_definition(PropertyDefinition.new(regrowth_capacity_property, PropertyDefinition.ValueFamily.NUMBER, 0.0)),
		content.register_property_definition(PropertyDefinition.new(regrowth_progress_property, PropertyDefinition.ValueFamily.NUMBER, 0.0, 1.0)),
		content.register_property_definition(PropertyDefinition.new(visual_variant_property, PropertyDefinition.ValueFamily.SYMBOL)),
		content.register_quantity_replenishment_definition(QuantityReplenishmentDefinition.new(&"food_patch_regrowth", regrowth_capacity_property, regrowth_progress_property)),
		content.register_property_definition(PropertyDefinition.new(chest_open_property, PropertyDefinition.ValueFamily.BOOLEAN)),
		content.register_event_definition(EventDefinition.new(
			weather_worsened,
			[] as Array[StringName],
			[&"hearing"] as Array[StringName],
			1.0,
			EventDefinition.AccessScope.AMBIENT,
			true
		)),
		content.register_event_definition(EventDefinition.new(
			weather_improved,
			[] as Array[StringName],
			[&"hearing"] as Array[StringName],
			1.0,
			EventDefinition.AccessScope.AMBIENT,
			true
		)),
		content.register_weather_definition(WeatherDefinition.new(&"clear", CLEAR_DURATION_SECONDS, CLEAR_DURATION_SECONDS, {&"rain": 0.0})),
		content.register_weather_definition(WeatherDefinition.new(&"rain", RAIN_DURATION_SECONDS, RAIN_DURATION_SECONDS, {&"rain": 1.0})),
		content.register_weather_transition_definition(WeatherTransitionDefinition.new(&"clear", &"rain", 1.0, weather_worsened)),
		content.register_weather_transition_definition(WeatherTransitionDefinition.new(&"rain", &"clear", 1.0, weather_improved)),
	]
	for authored_result in authored_results:
		if authored_result == null or not authored_result.ok:
			_fail_boot("Living-island content registration failed")
			return
	var seal_result = content.seal()
	if not seal_result.ok:
		_fail_boot("Content registry failed to seal: %s" % str(seal_result.diagnostics))
		return

	var island_place_id = DomainId.place(&"living_island")
	var food_entity_id = DomainId.entity(&"food_patch_001")
	var second_food_entity_id = DomainId.entity(&"food_patch_002")
	var shelter_entity_id = DomainId.entity(&"shelter_001")
	var plank_entity_id = DomainId.entity(&"plank_stack_001")
	var fiber_entity_id = DomainId.entity(&"fiber_bundle_001")
	var receipt_relation_type = DomainId.relation_type(&"project_placement_receipt")
	var rest_entity_id = DomainId.entity(&"rest_mat_001")
	var curiosity_entity_id = DomainId.entity(&"shipwreck_relic_001")
	var spyglass_entity_id = DomainId.entity(&"spyglass_001")
	var chest_entity_id = DomainId.entity(&"opaque_chest_001")
	var chest_item_id = DomainId.entity(&"chest_food_001")
	var inside_relation = DomainId.relation_type(&"inside")
	var chest_cycle_receipt = DomainId.relation_type(&"chest_cycle_completed")
	var collectible_property = DomainId.property(&"collectible")
	var held_by_relation = DomainId.relation_type(&"held_by")
	var explored_with_tool_receipt = DomainId.relation_type(&"tool_exploration_receipt")
	var gerald_entity_id = DomainId.entity(&"gerald")
	var gerald_roost = DomainId.place(&"gerald_roost")
	var gerald_beach = DomainId.place(&"gerald_beach")
	var gerald_camp = DomainId.place(&"gerald_camp")
	var gerald_lookout = DomainId.place(&"gerald_lookout")

	var edible_property = DomainId.property(&"edible")
	var restful_property = DomainId.property(&"restful")
	var interesting_property = DomainId.property(&"interesting")
	var seek_food = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_food")
	var seek_rest = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_rest")
	var seek_stimulation = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_stimulation")
	var continue_shelter = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"continue_shelter_project")
	var seek_cover = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_safer_cover")
	var collect_tool = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"collect_spyglass")
	var investigate_with_tool = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"investigate_with_spyglass")
	var inspect_chest_intention = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"inspect_chest")
	var withdraw_chest_intention = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"withdraw_chest_item")
	var deposit_chest_intention = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"deposit_chest_item")
	var consume_food = DomainId.action(&"consume_food")
	var rest_action = DomainId.action(&"rest")
	var inspect_curiosity = DomainId.action(&"inspect_curiosity")
	var contribute_shelter = DomainId.action(&"contribute_shelter")
	var pick_up_tool = DomainId.action(&"pick_up_tool")
	var use_spyglass = DomainId.action(&"use_spyglass")
	var tool_picked_up = DomainId.event_definition(&"tool_picked_up")
	var tool_inspected = DomainId.event_definition(&"tool_inspected")
	var inspect_chest_action = DomainId.action(&"inspect_chest")
	var withdraw_chest_action = DomainId.action(&"withdraw_chest_item")
	var deposit_chest_action = DomainId.action(&"deposit_chest_item")
	var chest_opened_event = DomainId.event_definition(&"chest_opened")
	var chest_withdrawn_event = DomainId.event_definition(&"chest_withdrawn")
	var chest_deposited_event = DomainId.event_definition(&"chest_deposited")
	var food_consumed = DomainId.event_definition(&"food_consumed")
	var rest_completed = DomainId.event_definition(&"rest_completed")
	var curiosity_inspected = DomainId.event_definition(&"curiosity_inspected")
	var shelter_contribution = DomainId.event_definition(&"shelter_contribution_committed")
	var shelter_project_definition_id = DomainId.new(DomainId.Kind.PROJECT_DEFINITION, &"build_shelter")
	_shelter_project_id = DomainId.new(DomainId.Kind.PROJECT_INSTANCE, &"build_shelter_001")
	_wilson_ref = RuntimeWorldRef.wilson()
	_food_ref = RuntimeWorldRef.entity(food_entity_id)
	_second_food_ref = RuntimeWorldRef.entity(second_food_entity_id)
	_shelter_ref = RuntimeWorldRef.entity(shelter_entity_id)
	_rest_ref = RuntimeWorldRef.entity(rest_entity_id)
	_curiosity_ref = RuntimeWorldRef.entity(curiosity_entity_id)
	_spyglass_ref = RuntimeWorldRef.entity(spyglass_entity_id)
	_chest_ref = RuntimeWorldRef.entity(chest_entity_id)
	_chest_item_ref = RuntimeWorldRef.entity(chest_item_id)
	_gerald_ref = RuntimeWorldRef.entity(gerald_entity_id)

	var known_food = BeliefProposition.new(EpistemicClaim.property_claim(_food_ref, edible_property, true))
	var known_rest = BeliefProposition.new(EpistemicClaim.property_claim(_rest_ref, restful_property, true))
	var known_curiosity = BeliefProposition.new(EpistemicClaim.property_claim(_curiosity_ref, interesting_property, true))
	var known_spyglass = BeliefProposition.new(EpistemicClaim.relation_claim(_wilson_ref, DomainId.relation_type(&"perceptibly_near"), _spyglass_ref))
	var known_chest = BeliefProposition.new(EpistemicClaim.relation_claim(_wilson_ref, DomainId.relation_type(&"perceptibly_near"), _chest_ref))
	var known_chest_content = BeliefProposition.new(EpistemicClaim.relation_claim(_chest_item_ref, inside_relation, _chest_ref))
	var shelter_project_bindings = RoleBinding.new()
	shelter_project_bindings.bind(&"target", _shelter_ref)
	shelter_project_bindings.bind(&"planks", RuntimeWorldRef.entity(plank_entity_id))
	shelter_project_bindings.bind(&"fiber", RuntimeWorldRef.entity(fiber_entity_id))
	var project_seed = ProjectBootstrapSeed.new(
		_shelter_project_id,
		shelter_project_definition_id,
		shelter_project_bindings,
		ProjectInstance.Lifecycle.ACTIVE,
		0
	)
	var cover_bindings = RoleBinding.new()
	cover_bindings.bind(&"target", _shelter_ref)
	var weather_habit = HabitBootstrapSeed.new(
		&"dangerous_weather",
		seek_cover,
		cover_bindings,
		0.95,
		4,
		&"weather_routine_history"
	)
	var simulation = SimulationBootstrapDefinition.new(
		island_place_id,
		[
			EntityBootstrapSeed.new(food_entity_id, DomainId.entity_type(&"food_patch"), island_place_id, 0, {edible_property.key(): true, hunger_relief_property.key(): 0.20, regrowth_capacity_property.key(): FOOD_INITIAL_QUANTITY, regrowth_progress_property.key(): 0.0}, FOOD_INITIAL_QUANTITY),
			EntityBootstrapSeed.new(second_food_entity_id, DomainId.entity_type(&"food_patch"), island_place_id, 0, {edible_property.key(): true, hunger_relief_property.key(): 0.45, regrowth_capacity_property.key(): SECOND_FOOD_INITIAL_QUANTITY, visual_variant_property.key(): &"large_crimson", regrowth_progress_property.key(): 0.0}, SECOND_FOOD_INITIAL_QUANTITY),
			EntityBootstrapSeed.new(shelter_entity_id, DomainId.entity_type(&"shelter"), island_place_id),
			EntityBootstrapSeed.new(plank_entity_id, DomainId.entity_type(&"plank_stack"), island_place_id, 0, {}, SHELTER_RESOURCE_QUANTITY),
			EntityBootstrapSeed.new(fiber_entity_id, DomainId.entity_type(&"fiber_bundle"), island_place_id, 0, {}, SHELTER_RESOURCE_QUANTITY),
			EntityBootstrapSeed.new(rest_entity_id, DomainId.entity_type(&"rest_spot"), island_place_id, 0, {restful_property.key(): true}),
			EntityBootstrapSeed.new(curiosity_entity_id, DomainId.entity_type(&"shipwreck_relic"), island_place_id, 0, {interesting_property.key(): true}),
			EntityBootstrapSeed.new(spyglass_entity_id, DomainId.entity_type(&"spyglass"), island_place_id, 0, {collectible_property.key(): true}),
			EntityBootstrapSeed.new(chest_entity_id, DomainId.entity_type(&"opaque_chest"), island_place_id, 0, {chest_open_property.key(): false}),
			EntityBootstrapSeed.new(chest_item_id, DomainId.entity_type(&"stored_food"), island_place_id, 0, {edible_property.key(): true, hunger_relief_property.key(): 0.30}, 2),
			EntityBootstrapSeed.new(gerald_entity_id, DomainId.entity_type(&"seagull"), gerald_roost),
		],
		[RelationBootstrapSeed.new(inside_relation, _chest_item_ref, _chest_ref)],
		[
			BeliefBootstrapSeed.new(known_food, 0.9, 1, &"new_run_seed", &"memory"),
			BeliefBootstrapSeed.new(known_rest, 0.9, 1, &"new_run_seed", &"memory"),
			BeliefBootstrapSeed.new(known_curiosity, 0.85, 1, &"new_run_seed", &"memory"),
		],
		null,
		1.0,
		{
			DriveState.HUNGER: 0.54,
			DriveState.ENERGY: 0.05,
			DriveState.STIMULATION: 0.05,
		},
		[project_seed],
		[],
		[weather_habit],
		[],
		null,
		&"clear",
		&"day",
		[],
		[ActorStateBootstrapSeed.new(_gerald_ref, &"gerald", &"roost")],
		[ActorRelationshipBootstrapSeed.new(_gerald_ref, _wilson_ref, 0.45, 3, &"shared_island_history")]
	)
	var definition = DeterministicScenarioDefinition.new(SCENARIO_NAME, GAMEPLAY_SEED, simulation)
	var boot = DeterministicScenarioBootstrapService.new().bootstrap(definition, content)
	if not boot.ok:
		_fail_boot("Scenario bootstrap failed: %s %s" % [String(boot.code), str(boot.diagnostics)])
		return
	_owners = boot.owners
	var runtime = boot.runtime
	_action_execution = runtime.action_execution
	_activity_query = runtime.activity_query
	if runtime.world_advance == null:
		_fail_boot("Runtime composition did not provide authoritative World advance")
		return

	var registry = GodotSceneSpatialRegistry.new()
	var wilson_body: CharacterBody3D = $Wilson
	var wilson_navigation_agent: NavigationAgent3D = $Wilson/NavigationAgent3D
	var gerald_body: CharacterBody3D = $Gerald
	var gerald_navigation_agent: NavigationAgent3D = $Gerald/NavigationAgent3D
	var spyglass_marker = Marker3D.new()
	spyglass_marker.name = "SpyglassLocation"
	add_child(spyglass_marker)
	spyglass_marker.global_position = $CuriositySpot.global_position + Vector3(1.65, 0.0, 0.14)

	# These registry-only refs are route goals, not entities or perception targets.
	var work_approach: RuntimeWorldRef = RuntimeWorldRef.region(DomainId.region(&"diorama_shelter_work_approach"))
	var inspect_approach: RuntimeWorldRef = RuntimeWorldRef.region(DomainId.region(&"diorama_wreck_inspect_approach"))
	var chest_approach: RuntimeWorldRef = RuntimeWorldRef.region(DomainId.region(&"diorama_chest_approach"))
	var rest_approach: RuntimeWorldRef = RuntimeWorldRef.region(DomainId.region(&"diorama_cot_rest_approach"))
	var spatial_bindings: Array = [
		[_wilson_ref, wilson_body],
		[_food_ref, $FoodPatch],
		[_second_food_ref, $FoodPatchFar],
		[_shelter_ref, $Shelter],
		[_rest_ref, $RestSpot],
		[_curiosity_ref, $CuriositySpot],
		[work_approach, $Shelter/WorkApproach],
		[inspect_approach, $CuriositySpot/InspectApproach],
		[rest_approach, $RestSpot/RestApproach],
		[_spyglass_ref, spyglass_marker],
		[_chest_ref, $OpaqueChestLocation],
		[chest_approach, $OpaqueChestLocation/ChestApproach],
		[_gerald_ref, gerald_body],
		[RuntimeWorldRef.place(gerald_roost), $GeraldTargets/Roost],
		[RuntimeWorldRef.place(gerald_beach), $GeraldTargets/Beach],
		[RuntimeWorldRef.place(gerald_camp), $GeraldTargets/Camp],
		[RuntimeWorldRef.place(gerald_lookout), $GeraldTargets/Lookout],
	]
	for binding in spatial_bindings:
		if not registry.bind(binding[0], binding[1]):
			_fail_boot("Scene registry rejected binding for %s" % binding[0].sort_key())
			return

	_motion = GodotMotionAdapter.new(registry)
	if not _motion.bind_actor(_wilson_ref, wilson_body, wilson_navigation_agent, 2.4):
		_fail_boot("Godot motion adapter rejected Wilson binding")
		return
	if not _motion.bind_actor(_gerald_ref, gerald_body, gerald_navigation_agent, 2.0):
		_fail_boot("Godot motion adapter rejected Gerald binding")
		return

	var navigation_ready := false
	for _frame in range(MAX_NAVIGATION_SYNC_FRAMES):
		await get_tree().physics_frame
		var wilson_map: RID = wilson_navigation_agent.get_navigation_map()
		var gerald_map: RID = gerald_navigation_agent.get_navigation_map()
		if wilson_map.is_valid() and gerald_map.is_valid() \
			and NavigationServer3D.map_get_iteration_id(wilson_map) > 0 \
			and NavigationServer3D.map_get_iteration_id(gerald_map) > 0:
			navigation_ready = true
			break
	if not navigation_ready:
		_fail_boot("Navigation map did not synchronize for living-island actors")
		return

	var hunger_definition = DriveCandidateDefinition.new(DriveState.HUNGER, seek_food, 0.10)
	var energy_definition = DriveCandidateDefinition.new(DriveState.ENERGY, seek_rest, 0.07)
	var stimulation_definition = DriveCandidateDefinition.new(DriveState.STIMULATION, seek_stimulation, 0.04)
	var drive_definitions: Array = [hunger_definition, energy_definition, stimulation_definition]
	var opportunity_definitions: Array = [
		PerceivedOpportunityDefinition.new(EpistemicClaim.Kind.PROPERTY, edible_property, seek_food, DecisionCandidate.Scope.INTENTIONAL, 0.10),
		PerceivedOpportunityDefinition.new(EpistemicClaim.Kind.PROPERTY, restful_property, seek_rest, DecisionCandidate.Scope.INTENTIONAL, 0.08),
		PerceivedOpportunityDefinition.new(EpistemicClaim.Kind.PROPERTY, interesting_property, seek_stimulation, DecisionCandidate.Scope.INTENTIONAL, 0.06),
	]
	# Playground rates intentionally leave meaningful neutral windows for persistent
	# work between recurring needs. The domain thresholds/consequences remain unchanged.
	var drive_progression = DriveProgressionService.new(_owners.drives, {
		DriveState.HUNGER: 0.006,
		DriveState.ENERGY: 0.006,
		DriveState.STIMULATION: 0.005,
	})
	# Hunger needs a believed food target; never route an unbound food intention.
	var drive_source = DriveCandidateSource.new(_owners.drives, [energy_definition, stimulation_definition])
	var need_investigation = NeedDrivenInvestigationCandidateSource.new(_owners.drives, _owners.beliefs, edible_property, interesting_property, seek_stimulation)
	var grounded_opportunities = DriveBackedBelievedOpportunityCandidateSource.new(
		_owners.drives,
		_owners.beliefs,
		drive_definitions,
		opportunity_definitions
	)
	var scheduler = SemanticDueScheduler.new()
	scheduler.register(&"drives", 1.0, 0.0)
	var drive_due_gate = DueElapsedGate.new(scheduler, &"drives")

	var consume_definition = ActionDefinition.new(
		consume_food,
		[&"actor", &"target"] as Array[StringName],
		RequirementPredicate.quantity_at_least(&"target", 1),
		ActionDefinition.InterruptionClass.PRE_COMMIT_ONLY
	)
	var consume_resolution = ActionResolutionDefinition.new(
		consume_food,
		3.2, # Reach, take a fruit, then finish eating.
		0.3125,
		[ActionEffect.change_quantity(&"target", -1)],
		food_consumed,
		&"consume_food_default"
	)
	var rest_definition = ActionDefinition.new(
		rest_action,
		[&"actor", &"target"] as Array[StringName],
		RequirementPredicate.all_of([]),
		ActionDefinition.InterruptionClass.PRE_COMMIT_ONLY
	)
	var rest_resolution = ActionResolutionDefinition.new(rest_action, 4.8, 0.64, [], rest_completed, &"rest_default")
	var explore_definition = ActionDefinition.new(
		inspect_curiosity,
		[&"actor", &"target"] as Array[StringName],
		RequirementPredicate.all_of([]),
		ActionDefinition.InterruptionClass.ANYTIME
	)
	var explore_resolution = ActionResolutionDefinition.new(inspect_curiosity, 1.8, 0.6, [], curiosity_inspected, &"inspect_curiosity_default")
	var shelter_action_definition = ActionDefinition.new(
		contribute_shelter,
		[&"actor", &"target", &"planks", &"fiber"] as Array[StringName],
		RequirementPredicate.all_of([
			RequirementPredicate.quantity_at_least(&"planks", 1),
			RequirementPredicate.quantity_at_least(&"fiber", 1),
		]),
		ActionDefinition.InterruptionClass.ANYTIME
	)
	var shelter_action_resolution = ActionResolutionDefinition.new(
		contribute_shelter,
		0.8,
		0.5,
		[
			ActionEffect.change_quantity(&"planks", -1),
			ActionEffect.change_quantity(&"fiber", -1),
			ActionEffect.record_execution_receipt(&"target", receipt_relation_type),
		],
		shelter_contribution,
		&"contribute_shelter_default"
	)
	var pickup_definition = ActionDefinition.new(
		pick_up_tool,
		[&"actor", &"target", &"tool"] as Array[StringName],
		RequirementPredicate.negate(RequirementPredicate.has_relation(&"tool", held_by_relation, &"actor")),
		ActionDefinition.InterruptionClass.PRE_COMMIT_ONLY
	)
	var pickup_resolution = ActionResolutionDefinition.new(
		pick_up_tool, 2.1, 0.48,
		[ActionEffect.new(ActionEffect.Kind.CREATE_RELATION, &"tool", held_by_relation, null, &"actor")],
		tool_picked_up, &"pickup_spyglass"
	)
	var use_tool_definition = ActionDefinition.new(
		use_spyglass,
		[&"actor", &"target", &"tool"] as Array[StringName],
		RequirementPredicate.has_relation(&"tool", held_by_relation, &"actor"),
		ActionDefinition.InterruptionClass.ANYTIME
	)
	var use_tool_resolution = ActionResolutionDefinition.new(
		use_spyglass, 2.0, 0.65,
		[ActionEffect.record_execution_receipt(&"target", explored_with_tool_receipt)],
		tool_inspected, &"inspect_with_spyglass"
	)
	var pickup_executor = TargetedActionExecutionCoordinator.new(_motion, runtime.action_execution, _wilson_ref, collect_tool, pickup_definition, pickup_resolution)
	var tool_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, investigate_with_tool, use_tool_definition, use_tool_resolution).approach_from(_curiosity_ref, inspect_approach)
	var inspect_chest_definition = ActionDefinition.new(inspect_chest_action, [&"actor", &"target", &"chest", &"item"] as Array[StringName], RequirementPredicate.property_compare(&"chest", chest_open_property, RequirementPredicate.CompareOp.EQ, false), ActionDefinition.InterruptionClass.ANYTIME)
	var inspect_chest_resolution = ActionResolutionDefinition.new(inspect_chest_action, 2.2, 0.65, [ActionEffect.new(ActionEffect.Kind.SET_PROPERTY, &"chest", chest_open_property, true)], chest_opened_event, &"open_opaque_chest")
	var withdraw_definition = ActionDefinition.new(withdraw_chest_action, [&"actor", &"target", &"chest", &"item"] as Array[StringName], RequirementPredicate.has_relation(&"item", inside_relation, &"chest"), ActionDefinition.InterruptionClass.ANYTIME)
	var withdraw_resolution = ActionResolutionDefinition.new(withdraw_chest_action, 1.1, 0.55, [
		ActionEffect.new(ActionEffect.Kind.REMOVE_RELATION, &"item", inside_relation, null, &"chest"),
		ActionEffect.new(ActionEffect.Kind.CREATE_RELATION, &"item", held_by_relation, null, &"actor"),
	], chest_withdrawn_event, &"withdraw_chest_food")
	var deposit_definition = ActionDefinition.new(deposit_chest_action, [&"actor", &"target", &"chest", &"item"] as Array[StringName], RequirementPredicate.has_relation(&"item", held_by_relation, &"actor"), ActionDefinition.InterruptionClass.ANYTIME)
	var deposit_resolution = ActionResolutionDefinition.new(deposit_chest_action, 1.1, 0.55, [
		ActionEffect.new(ActionEffect.Kind.REMOVE_RELATION, &"item", held_by_relation, null, &"actor"),
		ActionEffect.new(ActionEffect.Kind.CREATE_RELATION, &"item", inside_relation, null, &"chest"),
		ActionEffect.record_execution_receipt(&"chest", chest_cycle_receipt),
	], chest_deposited_event, &"redeposit_chest_food")
	var inspect_chest_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, inspect_chest_intention, inspect_chest_definition, inspect_chest_resolution).approach_from(_chest_ref, chest_approach)
	var withdraw_chest_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, withdraw_chest_intention, withdraw_definition, withdraw_resolution).approach_from(_chest_ref, chest_approach)
	var deposit_chest_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, deposit_chest_intention, deposit_definition, deposit_resolution).approach_from(_chest_ref, chest_approach)
	var food_executor = TargetedActionExecutionCoordinator.new(_motion, runtime.action_execution, _wilson_ref, seek_food, consume_definition, consume_resolution)
	var rest_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, seek_rest, rest_definition, rest_resolution).approach_from(_rest_ref, rest_approach)
	var explore_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, seek_stimulation, explore_definition, explore_resolution).approach_from(_curiosity_ref, inspect_approach)
	var project_executor = ApproachActionExecutor.new(_motion, runtime.action_execution, _wilson_ref, continue_shelter, shelter_action_definition, shelter_action_resolution).approach_from(_shelter_ref, work_approach)
	var cover_executor = DirectTargetMotionExecutionCoordinator.new(_motion, _wilson_ref, [seek_cover])
	var executor = CompositeSelectedIntentionExecutor.new([
		inspect_chest_executor,
		withdraw_chest_executor,
		deposit_chest_executor,
		pickup_executor,
		tool_executor,
		food_executor,
		rest_executor,
		explore_executor,
		project_executor,
		cover_executor,
	])
	var drive_consequence = GroundedDriveConsequenceService.new(
		_owners.drives,
		[
			DriveConsequenceDefinition.new(consume_food, DriveState.HUNGER, -0.45, food_consumed, hunger_relief_property),
			DriveConsequenceDefinition.new(rest_action, DriveState.ENERGY, -0.62, rest_completed),
			DriveConsequenceDefinition.new(inspect_curiosity, DriveState.STIMULATION, -0.58, curiosity_inspected),
			DriveConsequenceDefinition.new(use_spyglass, DriveState.STIMULATION, -0.36, tool_inspected),
		],
		runtime.world_query
	)
	var intention_completion = GroundedIntentionCompletionService.new(
		_owners.current_intention,
		[
			IntentionCompletionDefinition.new(seek_food, consume_food, food_consumed),
			IntentionCompletionDefinition.new(seek_rest, rest_action, rest_completed),
			IntentionCompletionDefinition.new(seek_stimulation, inspect_curiosity, curiosity_inspected),
			IntentionCompletionDefinition.new(collect_tool, pick_up_tool, tool_picked_up),
			IntentionCompletionDefinition.new(investigate_with_tool, use_spyglass, tool_inspected),
			IntentionCompletionDefinition.new(inspect_chest_intention, inspect_chest_action, chest_opened_event),
			IntentionCompletionDefinition.new(withdraw_chest_intention, withdraw_chest_action, chest_withdrawn_event),
			IntentionCompletionDefinition.new(deposit_chest_intention, deposit_chest_action, chest_deposited_event),
		]
	)
	var shelter_project_definition = ProjectDefinition.new(
		shelter_project_definition_id,
		contribute_shelter,
		shelter_contribution,
		&"target",
		&"target",
		continue_shelter,
		SHELTER_REQUIRED_CONTRIBUTIONS,
		0.35,
		receipt_relation_type
	)
	var project_contribution = ProjectContributionService.new(_owners.projects, [shelter_project_definition], runtime.world_query)
	var project_source = ProjectCandidateSource.new(_owners.projects, [shelter_project_definition])
	var ambient_rain_property = DomainId.property(&"ambient_rain")
	var spatial_query = GodotSpatialQueryAdapter.new(registry)
	spatial_query.physics_space_state = get_world_3d().direct_space_state
	spatial_query.visual_observer_height = 1.45
	spatial_query.visual_target_height = 1.0
	var weather_cues = PerceivedCueService.new([
		ObservablePropertyCueRule.new(ambient_rain_property, true, &"dangerous_weather"),
		ObservedEventCueRule.new(weather_worsened, &"dangerous_weather", &"hearing")
	])
	var weather_habit_source = PerceivedHabitCandidateSource.new(
		weather_cues,
		_owners.habits,
		0.5,
		0.2,
		DecisionCandidate.Scope.TACTICAL,
		AlreadyProtectedCandidateFilter.new(spatial_query, _wilson_ref, _shelter_ref, 1.5, _owners.projects, _shelter_project_id)
	)
	var context_trigger_source = PerceivedContextTransitionTriggerSource.new(content, true)
	var exposed_food = PassiveSpatialPerceptionSource.new(
		ExposedWorldCandidates.new([_food_ref, _second_food_ref, _spyglass_ref, _chest_ref]),
		spatial_query,
		_wilson_ref,
		DomainId.relation_type(&"perceptibly_near"),
		FOOD_VISIBILITY_RADIUS,
		&"vision",
		0.95,
		runtime.world_query,
		null,
		[edible_property]
	)
	var belief_learner = BeliefLearningService.new()
	var perceptual_learning = BeliefLearningCoordinator.new(
		belief_learner,
		_owners.beliefs,
		BeliefReconciliationService.new(belief_learner),
		exposed_food
	)
	var base_decision_commit = DecisionCommitCoordinator.new(_owners.current_intention)
	var decision_commit = InterruptingDecisionCommitCoordinator.new(
		runtime.activity_query,
		runtime.action_execution,
		base_decision_commit,
		seek_food
	)
	var chest_opportunities = AuthoredChestOpportunitySource.new(runtime.world_query, _owners.beliefs, _wilson_ref, _chest_ref, _chest_item_ref, known_chest, known_chest_content, chest_open_property, inside_relation, held_by_relation, chest_cycle_receipt, inspect_chest_intention, withdraw_chest_intention, deposit_chest_intention)
	var inspection_evidence = GroundedContainerInspectionEvidenceSource.new(runtime.world_query, inspect_chest_action, chest_opened_event, inside_relation)
	var spyglass_opportunities = AuthoredToolOpportunitySource.new(runtime.world_query, _owners.beliefs, _spyglass_ref, _wilson_ref, _curiosity_ref, known_spyglass, known_curiosity, held_by_relation, explored_with_tool_receipt, collect_tool, investigate_with_tool)
	_tool_world_query = runtime.world_query
	var orchestrator = SimulationOrchestrator.new(
		_observe_regrowth(runtime.world_advance),
		runtime.action_execution,
		runtime.world_commands,
		runtime.derived_invalidator,
		runtime.activity_query,
		runtime.perception_access,
		runtime.perception,
		perceptual_learning,
		PerceivedOpportunityService.new(),
		_owners.beliefs,
		[],
		DecisionRouter.new(),
		decision_commit,
		_trace_sink,
		drive_progression,
		drive_source,
		project_contribution,
		project_source,
		[grounded_opportunities, need_investigation, spyglass_opportunities, chest_opportunities],
		null,
		null,
		CompositePassivePerceptionSource.new([exposed_food, ObservableAmbientWeatherSource.new(_owners.environment, _wilson_ref, ambient_rain_property, content, &"rain")]),
		context_trigger_source,
		null,
		executor,
		drive_due_gate,
		drive_consequence,
		weather_habit_source,
		intention_completion,
		inspection_evidence
	)

	var gerald_profile = ActorProfileDefinition.new(&"gerald", &"roost", 4.0)
	var gerald_rules: Array = [
		ActorBehaviorRule.new(&"gerald_to_beach", &"gerald", &"roost", &"", &"beach", gerald_beach, 0.60),
		ActorBehaviorRule.new(&"gerald_to_camp", &"gerald", &"beach", &"", &"camp", gerald_camp, 0.60),
		ActorBehaviorRule.new(&"gerald_to_lookout", &"gerald", &"camp", &"", &"lookout", gerald_lookout, 0.60),
		ActorBehaviorRule.new(&"gerald_to_roost", &"gerald", &"lookout", &"", &"roost", gerald_roost, 0.60),
	]
	_gerald_service = ShallowActorAdvanceService.new(
		_owners.actors,
		[gerald_profile],
		gerald_rules,
		_owners.entities,
		_owners.actor_relationships
	)
	_gerald_motion_coordinator = ShallowActorMotionCoordinator.new(_motion, _owners.entities)

	_host = GodotSimulationHost.new()
	_host.name = "GodotSimulationHost"
	add_child(_host)
	_host.configure(orchestrator, _motion, 0.1, 0.0)
	_gerald_last_semantic_time = _host.simulation_time()


func _advance_gerald() -> void:
	if _boot_error != "" or _host == null or _gerald_service == null or _gerald_motion_coordinator == null:
		return
	var simulation_time: float = _host.simulation_time()
	var elapsed: float = simulation_time - _gerald_last_semantic_time
	if elapsed <= 0.0:
		return
	_gerald_last_semantic_time = simulation_time

	var reconciliation: Dictionary = _gerald_motion_coordinator.reconcile()
	if not reconciliation.get("diagnostics", []).is_empty():
		_fail_boot("Gerald motion reconciliation failed: %s" % str(reconciliation.get("diagnostics", [])))
		return
	_gerald_arrivals += reconciliation.get("arrived", []).size()
	if _gerald_motion_coordinator.has_pending(_gerald_ref):
		return

	var actor_result: Dictionary = _gerald_service.advance_deferred(elapsed, {})
	if not actor_result.get("diagnostics", []).is_empty():
		_fail_boot("Gerald shallow behavior failed: %s" % str(actor_result.get("diagnostics", [])))
		return
	for decision in actor_result.get("movement_requests", []):
		if _gerald_motion_coordinator.request(decision):
			_gerald_motion_requests += 1


## Diagnostics hook: call before the first semantic step (before the scene is live)
## so that no trace is missed. The observer must treat the trace as read-only.
func set_trace_observer(observer: Callable) -> void:
	_trace_sink.observer = observer


func is_live() -> bool:
	return _boot_error == "" and _owners != null and _host != null


func boot_error() -> String:
	return _boot_error


## Observation-only tally of whole food units regrown by the World process.
## It forwards to the real advance service and never feeds back into simulation.
class RegrowthObserver extends RefCounted:
	var inner
	var regrown_units := 0

	func _init(p_inner) -> void:
		inner = p_inner

	func advance(elapsed: float, step):
		var result = inner.advance(elapsed, step)
		regrown_units += int(result.regrown_units)
		return result


func _observe_regrowth(world_advance):
	if world_advance == null:
		return null
	_regrowth_observer = RegrowthObserver.new(world_advance)
	return _regrowth_observer


func observation_snapshot() -> Dictionary:
	var project = null
	var gerald_state = null
	var gerald_entity = null
	var gerald_affinity := 0.0
	if _owners != null:
		project = _owners.projects.get_instance(_shelter_project_id)
		gerald_state = _owners.actors.get_state(_gerald_ref)
		gerald_entity = _owners.entities.get_entity(_gerald_ref.id)
		gerald_affinity = _owners.actor_relationships.affinity(_gerald_ref, _wilson_ref)
	var intention_key := ""
	var intention_target_key := ""
	var intention_target_node := ""
	if _owners != null and _owners.current_intention.has_current():
		var selected = _owners.current_intention.current()
		if selected != null and selected.intention_id != null:
			intention_key = selected.intention_id.sort_key()
			if selected.bindings != null and selected.bindings.has(&"target"):
				var target = selected.bindings.get_subject(&"target")
				if target != null:
					intention_target_key = target.sort_key()
					intention_target_node = _debug_target_node(target)
	return {
		"live": is_live(),
		"active_action": _observed_action(),
		"simulation_time": -1.0 if _host == null else _host.simulation_time(),
		"semantic_step": -1 if _host == null else _host.semantic_step_count(),
		"hunger": -1.0 if _owners == null else _owners.drives.value(DriveState.HUNGER),
		"hunger_band": -1 if _owners == null else _owners.drives.band(DriveState.HUNGER),
		"energy": -1.0 if _owners == null else _owners.drives.value(DriveState.ENERGY),
		"energy_band": -1 if _owners == null else _owners.drives.band(DriveState.ENERGY),
		"comfort": -1.0 if _owners == null else _owners.drives.value(DriveState.COMFORT),
		"comfort_band": -1 if _owners == null else _owners.drives.band(DriveState.COMFORT),
		"stimulation": -1.0 if _owners == null else _owners.drives.value(DriveState.STIMULATION),
		"stimulation_band": -1 if _owners == null else _owners.drives.band(DriveState.STIMULATION),
		"has_intention": false if _owners == null else _owners.current_intention.has_current(),
		"intention_key": intention_key,
		"intention_target_key": intention_target_key,
		"intention_target_node": intention_target_node,
		"motion_status": -1 if _motion == null or _wilson_ref == null else _motion.get_status(_wilson_ref),
		"wilson_position": $Wilson.global_position,
		"trace_count": _trace_sink.traces.size(),
		"grounded_consumptions": _trace_sink.grounded_consumptions,
		"food_quantity": null if _owners == null else int(_owners.entities.get_quantity(_food_ref.id)) + int(_owners.entities.get_quantity(_second_food_ref.id)),
		"near_food_quantity": null if _owners == null else _owners.entities.get_quantity(_food_ref.id),
		"far_food_quantity": null if _owners == null else _owners.entities.get_quantity(_second_food_ref.id),
		"food_regrown_units": 0 if _regrowth_observer == null else _regrowth_observer.regrown_units,
		"near_food_regrowth_progress": -1.0 if _owners == null else float(_owners.entities.get_entity(_food_ref.id).get_property_override(DomainId.property(&"regrowth_progress"))),
		"far_food_regrowth_progress": -1.0 if _owners == null else float(_owners.entities.get_entity(_second_food_ref.id).get_property_override(DomainId.property(&"regrowth_progress"))),
		"far_food_visual_variant": &"" if _owners == null else StringName(_owners.entities.get_entity(_second_food_ref.id).get_property_override(DomainId.property(&"visual_variant"))),
		"far_food_edible_confidence": _far_food_edible_confidence(),
		"observed_food_empty_confidence": _empty_food_belief_confidence(),
		"observed_near_food_quantity_confidence": _food_quantity_belief_confidence(),
		"grounded_rests": _trace_sink.grounded_rests,
		"grounded_explorations": _trace_sink.grounded_explorations,
		"chest_open": false if _tool_world_query == null else _tool_world_query.get_instance_property(_chest_ref, DomainId.property(&"chest_open")) == true,
		"chest_contents_known": false if _owners == null else _owners.beliefs.get_entry(BeliefProposition.new(EpistemicClaim.relation_claim(_chest_item_ref, DomainId.relation_type(&"inside"), _chest_ref))) != null,
		"chest_item_inside": false if _tool_world_query == null else not _tool_world_query.find_relations(DomainId.relation_type(&"inside"), _chest_item_ref, _chest_ref).is_empty(),
		"chest_item_held": false if _tool_world_query == null else not _tool_world_query.find_relations(DomainId.relation_type(&"held_by"), _chest_item_ref, _wilson_ref).is_empty(),
		"spyglass_held": false if _tool_world_query == null else not _tool_world_query.find_relations(DomainId.relation_type(&"held_by"), _spyglass_ref, _wilson_ref).is_empty(),
		"grounded_intention_completions": _trace_sink.grounded_intention_completions,
		"need_driven_investigation_offers": _trace_sink.need_driven_investigation_offers,
		"project_contributions": 0 if project == null else project.contribution_count,
		"project_active": false if project == null else project.is_active(),
		"grounded_project_contributions": _trace_sink.grounded_project_contributions,
		"weather": &"" if _owners == null else _owners.environment.weather,
		"daylight_phase": &"" if _owners == null else _owners.environment.daylight_phase,
		"weather_transition_index": -1 if _owners == null else _owners.environment.weather_transition_index,
		"gerald_position": $Gerald.global_position,
		"gerald_motion_status": -1 if _motion == null or _gerald_ref == null else _motion.get_status(_gerald_ref),
		"gerald_pending": false if _gerald_motion_coordinator == null else _gerald_motion_coordinator.has_pending(_gerald_ref),
		"gerald_mode": &"" if gerald_state == null else gerald_state.mode,
		"gerald_place": "" if gerald_entity == null else gerald_entity.place_id.sort_key(),
		"gerald_affinity": gerald_affinity,
		"gerald_motion_requests": _gerald_motion_requests,
		"gerald_arrivals": _gerald_arrivals,
	}


## Minimal read model of the active semantic execution, not animation state.
func _observed_action() -> Dictionary:
	if _activity_query == null or _action_execution == null:
		return {}
	var execution = _action_execution.get_state(_activity_query.active_execution_id())
	if execution == null or not execution.is_active():
		return {}
	var target = execution.bindings.get_subject(&"target") if execution.bindings.has(&"target") else null
	return {
		"id": execution.execution_id,
		"kind": execution.action_definition.id.value,
		"target_node": _debug_target_node(target),
		"elapsed": execution.elapsed,
		"duration": execution.resolution_definition.duration,
		"commit_fraction": execution.resolution_definition.commit_fraction,
		"committed": execution.committed,
	}


func _debug_target_node(target) -> String:
	if target == null:
		return ""
	for pair in [[_food_ref, "FoodPatch"], [_second_food_ref, "FoodPatchFar"],
			[_spyglass_ref, "SpyglassLocation"], [_curiosity_ref, "CuriositySpot"], [_rest_ref, "RestSpot"],
			[_shelter_ref, "Shelter"], [_chest_ref, "OpaqueChestLocation"]]:
		if pair[0] != null and target.equals(pair[0]):
			return pair[1]
	return ""


## Expose only evidence for the decision that actually produced the active intent.
## An old selection must not explain a newly restored, changed, or absent intent.
func debug_decision_snapshot() -> Dictionary:
	if _owners == null:
		return {}
	var current = _owners.current_intention.current()
	var trace = _trace_sink.latest_committed_decision
	if current == null or trace == null or current.selected_step_id != trace.step_id:
		return {}
	var decision = trace.stage_results.get(&"decision")
	if decision == null or not decision.has_selection():
		return {}
	var candidate = decision.selected_candidate
	if not candidate.intention_id.equals(current.intention_id) or candidate.bindings.stable_key() != current.bindings.stable_key():
		return {}
	return {
		"source": String(candidate.provenance.get("source", "")),
		"drive": String(candidate.provenance.get("drive_id", "")),
		"drive_value": candidate.provenance.get("drive_value", -1.0),
		"claim": String(candidate.provenance.get("claim_key", "")),
		"expectation": String(candidate.provenance.get("expectation", "")),
		"regime": String(decision.regime),
		"score": candidate.total_score(),
		"base": candidate.base_score,
		"salience": candidate.salience_score,
		"belief": candidate.belief_score,
		"urgency": candidate.urgency_score,
		"bias": candidate.external_bias,
		"step": String(trace.step_id),
	}


func debug_object_snapshot() -> Dictionary:
	if _owners == null or _tool_world_query == null:
		return {}
	var objects := {
		"FoodPatch": _food_ref,
		"FoodPatchFar": _second_food_ref,
		"Shelter": _shelter_ref,
		"RestSpot": _rest_ref,
		"CuriositySpot": _curiosity_ref,
		"SpyglassLocation": _spyglass_ref,
		"OpaqueChestLocation": _chest_ref,
	}
	var display: Dictionary = {}
	for node_name in objects.keys():
		var ref = objects[node_name]
		var world_items: Array[String] = []
		var quantity = _tool_world_query.get_quantity(ref)
		if quantity != null:
			world_items.append("qty=%s" % str(quantity))
		var holders = _tool_world_query.find_relations(DomainId.relation_type(&"held_by"), ref, _wilson_ref)
		if not holders.is_empty():
			world_items.append("held by Wilson")
		var belief_items: Array[Dictionary] = []
		for entry in _owners.beliefs.entries():
			if entry == null or entry.proposition == null or entry.proposition.claim == null:
				continue
			var claim = entry.proposition.claim
			var relevant: bool = bool(claim.subject.equals(ref))
			if claim.kind == EpistemicClaim.Kind.RELATION and claim.object != null:
				relevant = relevant or claim.object.equals(ref)
			if not relevant or entry.confidence < 0.05:
				continue
			belief_items.append({
				"kind": claim.kind,
				"label": "" if claim.semantic_id == null else String(claim.semantic_id.value),
				"value": claim.value,
				"confidence": entry.confidence,
				"modality": String(entry.last_modality),
				"key": claim.sort_key(),
			})
		belief_items.sort_custom(func(a, b):
			return a["key"] < b["key"] if is_equal_approx(a["confidence"], b["confidence"]) else a["confidence"] > b["confidence"])
		if belief_items.size() > 3:
			belief_items.resize(3)
		display[node_name] = {
			"world": ", ".join(world_items) if not world_items.is_empty() else "present",
			"beliefs": belief_items,
		}
	return display


## Operator-only inventory projection; never used to generate Wilson's decisions.
## A quantity belief is matched by subject, not by assuming Wilson knows World stock.
func debug_inventory_sidebar_snapshot() -> Dictionary:
	if _owners == null or _tool_world_query == null:
		return {}
	var sources := {
		"Wilson": _wilson_ref,
		"Food (near)": _food_ref,
		"Food (far)": _second_food_ref,
		"Shelter": _shelter_ref,
		"Shipwreck relic": _curiosity_ref,
		"Spyglass": _spyglass_ref,
		"Opaque chest": _chest_ref,
	}
	var inventories: Array[Dictionary] = []
	var inside = DomainId.relation_type(&"inside")
	var held_by = DomainId.relation_type(&"held_by")
	for label in sources.keys():
		var holder = sources[label]
		var rows: Array[Dictionary] = []
		if label == "Wilson":
			for item in _tool_world_query.get_held_items(_wilson_ref, held_by):
				rows.append(_debug_item_row(item, _tool_world_query.get_quantity(item)))
		else:
			var amount = _tool_world_query.get_quantity(holder)
			if amount != null and float(amount) > 0.0:
				rows.append(_debug_item_row(holder, amount))
			for item in _tool_world_query.get_container_contents(holder, inside):
				rows.append(_debug_item_row(item, _tool_world_query.get_quantity(item), holder))
		rows.sort_custom(func(a, b): return String(a["name"]) < String(b["name"]))
		inventories.append({"name": label, "items": rows})
	var beliefs: Array[String] = []
	for entry in _owners.beliefs.entries():
		if entry == null or entry.proposition == null:
			continue
		beliefs.append("%s (%.2f)" % [entry.proposition.sort_key(), entry.confidence])
	return {"inventories": inventories, "beliefs": beliefs}


func _debug_item_row(item, amount: Variant, container = null) -> Dictionary:
	var confidence := -1.0
	var believed_amount: Variant = null
	for entry in _owners.beliefs.entries():
		var claim = entry.proposition.claim
		if claim.kind != EpistemicClaim.Kind.QUANTITY or not claim.subject.equals(item):
			continue
		if entry.confidence > confidence:
			confidence = entry.confidence
			believed_amount = claim.value
	var belief_summary := "unknown" if confidence < 0.0 else "%s (%.2f conf)" % [str(believed_amount), confidence]
	if container != null:
		var containment_claim = BeliefProposition.new(EpistemicClaim.relation_claim(item, DomainId.relation_type(&"inside"), container))
		var containment_entry = _owners.beliefs.get_entry(containment_claim)
		if containment_entry == null or containment_entry.confidence < 0.5:
			belief_summary = "unknown contents"
	return {
		"name": String(item.id.value),
		"quantity": 1 if amount == null else amount,
		"belief": belief_summary,
	}


func debug_wilson_snapshot() -> Dictionary:
	if _owners == null or _tool_world_query == null:
		return {}
	var held_relation = DomainId.relation_type(&"held_by")
	var carried_by = DomainId.relation_type(&"carried_by")
	var held_items: Array[String] = []
	for item in _tool_world_query.get_held_items(_wilson_ref, held_relation):
		held_items.append(String(item.id.value))
	for relation in _tool_world_query.get_incoming_relations(_wilson_ref, carried_by):
		if relation.subject.kind == RuntimeWorldRef.Kind.ENTITY:
			held_items.append(String(relation.subject.id.value))
	held_items.sort()
	var intention := "idle"
	var target := "none"
	var current = _owners.current_intention.current()
	if current != null:
		if current.intention_id != null:
			intention = String(current.intention_id.value)
		if current.bindings != null and current.bindings.has(&"target"):
			var target_ref = current.bindings.get_subject(&"target")
			if target_ref != null:
				target = target_ref.sort_key()
	return {
		"carried": "none" if held_items.is_empty() else ", ".join(held_items),
		"intention": intention,
		"target": target,
		"belief_count": _owners.beliefs.entry_count(),
	}


func _empty_food_belief_confidence() -> float:
	if _owners == null or _food_ref == null:
		return 0.0
	var claim = BeliefProposition.new(EpistemicClaim.quantity_claim(_food_ref, 0))
	var entry = _owners.beliefs.get_entry(claim)
	return 0.0 if entry == null else entry.confidence


## Confidence Wilson holds that the near patch has exactly its current World stock.
## Beliefs change only through perceptual evidence, so this stays flat while hidden.
func _food_quantity_belief_confidence() -> float:
	if _owners == null or _food_ref == null:
		return 0.0
	var quantity = _owners.entities.get_quantity(_food_ref.id)
	if not (quantity is int or quantity is float):
		return 0.0
	var claim = BeliefProposition.new(EpistemicClaim.quantity_claim(_food_ref, quantity))
	var entry = _owners.beliefs.get_entry(claim)
	return 0.0 if entry == null else entry.confidence


func _fail_boot(message: String) -> void:
	_boot_error = message
	push_error("[LIVING_SIM] %s" % message)

func _far_food_edible_confidence() -> float:
	if _owners == null or _second_food_ref == null:
		return -1.0
	var claim = BeliefProposition.new(EpistemicClaim.property_claim(_second_food_ref, DomainId.property(&"edible"), true))
	var entry = _owners.beliefs.get_entry(claim)
	return -1.0 if entry == null else entry.confidence
