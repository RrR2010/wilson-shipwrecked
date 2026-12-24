class_name DeterministicScenarioBootstrapService
extends RefCounted

const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const DeterministicScenarioBootstrapResult = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_result.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")

## Development scenario adapter over the normal bootstrap/composition path.
## Scenario names and seeds remain development metadata, not gameplay identity.

func bootstrap(definition, content):
	assert(definition != null, "bootstrap requires DeterministicScenarioDefinition")
	assert(content != null, "bootstrap requires sealed ContentRegistry")
	var unknown := _unknown_knowledge(definition.simulation.belief_seeds, content)
	if not unknown.is_empty():
		return DeterministicScenarioBootstrapResult.failure(
			&"unknown_knowledge_reference", unknown, definition.scenario_name, definition.gameplay_seed
		)
	var owner_result = SimulationOwnerBootstrapper.new().bootstrap(definition.simulation, RunRandomState.new(definition.gameplay_seed), content.need_set())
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
		owners.run_random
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


## General knowledge may only name authored actions, their roles and the run's needs.
func _unknown_knowledge(belief_seeds: Array, content) -> Array[String]:
	var diagnostics: Array[String] = []
	for seed in belief_seeds:
		var claim = seed.proposition.claim
		if claim.kind != EpistemicClaim.Kind.RELIEF:
			continue
		var action = content.get_action_definition(claim.subject)
		if action == null or not content.need_set().has(claim.semantic_id.value) \
				or (claim.role_name != &"" and not action.roles.has(claim.role_name)):
			diagnostics.append("Knowledge names no authored action, role or need: %s" % claim.sort_key())
	return diagnostics
