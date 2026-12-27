class_name OrchestratorParts
extends RefCounted

## The dependencies of a SimulationOrchestrator, set by name. `build` is the one
## place that lists them in constructor order; unset optional parts stay absent.

const SimulationOrchestrator = preload("res://src/application/simulation/simulation_orchestrator.gd")

var world_advance
var action_execution
var world_commands
var derived_invalidator
var activity_query
var perception_access
var perception
var learning
var opportunity_service
var belief_store
var opportunity_definitions: Array = []
var decision_router
var decision_commit
var trace_sink
var drive_progression
var drive_candidate_source
var project_contribution
var project_candidate_source
var additional_candidate_sources: Array = []
var immediate_threat_candidate_source
var reconsideration_gate
var passive_perception_source
var perception_trigger_source
var lifecycle_event_coordinator
var selected_intention_executor
var drive_due_gate
var grounded_drive_consequence
var perceived_habit_candidate_source
var grounded_intention_completion
var container_inspection_evidence
var experience_recorder
var body_weakening
var emotion_appraisal
var suspicion
var lesson_consequences
var own_act_evidence
var refused_attempt_evidence
var episodic_memory
var thoughts
var attention
var happenings
var boredom


func build() -> SimulationOrchestrator:
	return SimulationOrchestrator.new(
		world_advance,
		action_execution,
		world_commands,
		derived_invalidator,
		activity_query,
		perception_access,
		perception,
		learning,
		opportunity_service,
		belief_store,
		opportunity_definitions,
		decision_router,
		decision_commit,
		trace_sink,
		drive_progression,
		drive_candidate_source,
		project_contribution,
		project_candidate_source,
		additional_candidate_sources,
		immediate_threat_candidate_source,
		reconsideration_gate,
		passive_perception_source,
		perception_trigger_source,
		lifecycle_event_coordinator,
		selected_intention_executor,
		drive_due_gate,
		grounded_drive_consequence,
		perceived_habit_candidate_source,
		grounded_intention_completion,
		container_inspection_evidence,
		experience_recorder,
		body_weakening,
		emotion_appraisal,
		suspicion,
		lesson_consequences,
		own_act_evidence,
		refused_attempt_evidence,
		episodic_memory,
		thoughts,
		attention,
		happenings,
		boredom
	)
