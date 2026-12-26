extends RefCounted

## The headless host of the autonomous composition (AutonomyComposition): it
## bootstraps a run, moves Wilson without a scene and restores saves. The living
## scene does not use it.

const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const AutonomyComposition = preload("res://src/application/simulation/autonomy_composition.gd")
const DecisionParts = preload("res://src/application/simulation/decision_parts.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")
const RunRuntimeRestoreService = preload("res://src/infrastructure/persistence/run_runtime_restore_service.gd")
const CoarseLocation = preload("res://tools/experience_trace/coarse_location.gd")
const HeadlessMotion = preload("res://tools/experience_trace/headless_motion.gd")

const STEP_SECONDS := AutonomyComposition.STEP_SECONDS
const Hands = DecisionParts.Hands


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
var composition
var clock: int:
	get:
		return composition.clock
	set(value):
		composition.clock = value
## WilsonBodyImpactRule list set before start; observations wait for the next step.
var impact_rules: Array = []
var pending_observations: Array = []
## The latest lesson a caller saw, kept for traces and tests.
var last_lesson = null


## `definition` is a DeterministicScenarioDefinition; the seed, profile and initial
## needs are bootstrap inputs. Returns "" or why it could not start.
func start(p_content, definition, run_seed: int, profile, drive_values: Dictionary = {}) -> String:
	content = p_content
	definition.simulation.traits = profile.create_traits()
	definition.simulation.profile_knowledge = profile.knowledge
	definition.simulation.profile_memories = profile.memories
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
	motion.tick()
	var trace = composition.step(pending_observations)
	pending_observations = []
	return trace


## A saved and restored copy. Its host step counter starts over, as after a load.
func restored_copy():
	var simulation_snapshot = SimulationSnapshotService.new().capture_owners(owners)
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


func _wire() -> void:
	motion = HeadlessMotion.new(runtime.world_query)
	composition = AutonomyComposition.new(
		content, owners, runtime, motion, CoarseLocation.View.new(runtime.world_query, owners.entities), impact_rules
	)
	source = composition.source
	project_source = composition.project_source
	progress = composition.progress
	ideas = composition.ideas
	router = composition.router
	recorder = composition.recorder
	executor = composition.executor
	needs = composition.needs
	commit = composition.commit
	emotions = composition.emotions
	appraisal = composition.appraisal
	suspicion = composition.suspicion
	weakening = composition.weakening
	orchestrator = composition.orchestrator
