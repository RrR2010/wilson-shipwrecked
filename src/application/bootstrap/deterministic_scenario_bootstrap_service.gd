class_name DeterministicScenarioBootstrapService
extends RefCounted

const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const DeterministicScenarioBootstrapResult = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_result.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")

## Development scenario adapter over the normal bootstrap/composition path.
## Scenario names and seeds remain development metadata, not gameplay identity.

func bootstrap(definition, content):
	assert(definition != null, "bootstrap requires DeterministicScenarioDefinition")
	assert(content != null, "bootstrap requires sealed ContentRegistry")
	var unknown := _unknown_knowledge(definition.simulation.knowledge, content)
	if not unknown.is_empty():
		return DeterministicScenarioBootstrapResult.failure(
			&"unknown_knowledge_reference", unknown, definition.scenario_name, definition.gameplay_seed
		)
	var owner_result = SimulationOwnerBootstrapper.new().bootstrap(definition.simulation, RunRandomState.new(definition.gameplay_seed), content.need_set(), _hunches(definition.simulation.knowledge, content))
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
func _unknown_knowledge(knowledge: Array, content) -> Array[String]:
	var diagnostics: Array[String] = []
	for known in knowledge:
		var action = content.get_action_definition(DomainId.action(known["action"]))
		if action == null or not content.need_set().has(known["need"]) \
				or (known["role"] != &"" and not action.roles.has(known["role"])):
			diagnostics.append("Knowledge names no authored action, role or need: %s %s %s" % [known["action"], known["role"], known["need"]])
	return diagnostics


## Starting knowledge as hunches. A capability the act already requires is what
## the act itself stands for.
func _hunches(knowledge: Array, content) -> Array:
	return knowledge.map(func(known):
		var action = content.get_action_definition(DomainId.action(known["action"]))
		var cue := "act"
		if known["role"] != &"":
			var label := FeatureCues.label(known["role"], known["capability"])
			if not FeatureCues.required_labels(action.requirements).has(label):
				cue = label
		return {
			"action": known["action"], "effect": ExperienceLedger.FEELS + String(known["need"]), "cue": cue,
			"weight": known["confidence"], "size": known["expected_relief"],
		}
	)
