class_name DeterministicScenarioBootstrapService
extends RefCounted

const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const DeterministicScenarioBootstrapResult = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_result.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const StartingKnowledge = preload("res://src/application/bootstrap/starting_knowledge.gd")

## Development scenario adapter over the normal bootstrap/composition path.
## Scenario names and seeds remain development metadata, not gameplay identity.

func bootstrap(definition, content):
	assert(definition != null, "bootstrap requires DeterministicScenarioDefinition")
	assert(content != null, "bootstrap requires sealed ContentRegistry")
	var knowledge: Array = definition.simulation.knowledge + definition.simulation.profile_knowledge
	var unknown := StartingKnowledge.problems(knowledge, content)
	if not unknown.is_empty():
		return DeterministicScenarioBootstrapResult.failure(
			&"unknown_knowledge_reference", unknown, definition.scenario_name, definition.gameplay_seed
		)
	var owner_result = SimulationOwnerBootstrapper.new().bootstrap(definition.simulation, RunRandomState.new(definition.gameplay_seed), content.need_set(), StartingKnowledge.hunches(knowledge, content))
	if not owner_result.ok:
		return DeterministicScenarioBootstrapResult.failure(
			owner_result.code,
			owner_result.diagnostics,
			definition.scenario_name,
			definition.gameplay_seed
		)
	var owners = owner_result.owners
	var runtime_result = RunRuntimeComposer.new().compose(
		owners.entities,
		owners.relations,
		owners.wilson_world_state,
		owners.beliefs,
		owners.current_intention,
		content,
		owners.environment,
		owners.dynamic_processes,
		owners.run_random,
		owners.stimuli
	)
	if not runtime_result.ok:
		return DeterministicScenarioBootstrapResult.failure(
			runtime_result.code,
			runtime_result.diagnostics,
			definition.scenario_name,
			definition.gameplay_seed
		)
	return DeterministicScenarioBootstrapResult.success(
		definition.scenario_name,
		definition.gameplay_seed,
		owners,
		runtime_result.composition
	)

