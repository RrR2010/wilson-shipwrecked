class_name AutonomousRun
extends RefCounted

## One run of the autonomous composition and what hosts it: it bootstraps, steps,
## saves and restores. Whoever shows a run and whoever runs it without a picture use
## this same class, so both go the same way.

const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const DeterministicScenarioBootstrapService = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_service.gd")
const AutonomyComposition = preload("res://src/application/simulation/autonomy_composition.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const RunSaveService = preload("res://src/infrastructure/persistence/run_save_service.gd")
const CoarseView = preload("res://src/application/simulation/coarse_view.gd")

const STEP_SECONDS := AutonomyComposition.STEP_SECONDS

var content
var owners
var runtime
## A MotionPort with tick(), which walks one step of the simulation.
var motion
var composition
## WilsonBodyImpactRule list set before start; observations wait for the next step.
var impact_rules: Array = []
var pending_observations: Array = []
## (world_query, entities) -> the MotionPort of a run.
var _make_motion: Callable


func _init(make_motion: Callable) -> void:
	assert(make_motion.is_valid(), "AutonomousRun requires a way to walk")
	_make_motion = make_motion


## `definition` is a DeterministicScenarioDefinition; the seed, profile and initial
## needs are bootstrap inputs; a need given here replaces the scene's own. Returns "" or why it could not start.
func start(p_content, definition, run_seed: int, profile, drive_values: Dictionary = {}) -> String:
	content = p_content
	definition.simulation.traits = profile.create_traits()
	definition.simulation.profile_knowledge = profile.knowledge
	definition.simulation.profile_memories = profile.memories
	definition.simulation.drive_values = definition.simulation.drive_values.merged(drive_values, true)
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


## This run as the text of a save.
func save_text() -> String:
	return RunSaveService.new().write(owners, runtime.action_execution, composition)


## Takes the place of this run with a saved one of the same content. Returns "" or
## why it could not, and then nothing changed.
func restore(text: String) -> String:
	var saves = RunSaveService.new()
	var loaded: Dictionary = saves.read(text, content)
	var result = loaded["result"]
	if not result.ok:
		return "%s %s" % [result.code, result.diagnostics]
	owners = result.simulation
	runtime = result.runtime
	_wire()
	saves.resume(composition, loaded["session"])
	return ""


func _wire() -> void:
	motion = _make_motion.call(runtime.world_query, owners.entities)
	composition = AutonomyComposition.new(
		content, owners, runtime, motion, CoarseView.new(runtime.world_query, owners.entities), impact_rules
	)
