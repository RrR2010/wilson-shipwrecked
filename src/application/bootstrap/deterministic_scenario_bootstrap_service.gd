class_name DeterministicScenarioBootstrapService
extends RefCounted

const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const RunRuntimeComposer = preload("res://src/application/simulation/run_runtime_composer.gd")
const DeterministicScenarioBootstrapResult = preload("res://src/application/bootstrap/deterministic_scenario_bootstrap_result.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")

## Development scenario adapter over the normal bootstrap/composition path.
## Scenario names and seeds remain development metadata, not gameplay identity.

func bootstrap(definition, content):
	assert(definition != null, "bootstrap requires DeterministicScenarioDefinition")
	assert(content != null, "bootstrap requires sealed ContentRegistry")
	var knowledge: Array = definition.simulation.knowledge + definition.simulation.profile_knowledge
	var unknown := _unknown_knowledge(knowledge, content)
	if not unknown.is_empty():
		return DeterministicScenarioBootstrapResult.failure(
			&"unknown_knowledge_reference", unknown, definition.scenario_name, definition.gameplay_seed
		)
	var owner_result = SimulationOwnerBootstrapper.new().bootstrap(definition.simulation, RunRandomState.new(definition.gameplay_seed), content.need_set(), _hunches(knowledge, content))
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


## General knowledge may only name authored actions, their roles, the run's needs
## and authored properties. Intuitions about one act and need may not add up to
## what he would count on.
func _unknown_knowledge(knowledge: Array, content) -> Array[String]:
	var diagnostics: Array[String] = []
	for known in knowledge:
		var action = content.get_action_definition(DomainId.action(known["action"]))
		if action == null or not content.need_set().has(known["need"]) \
				or (known["role"] != &"" and not action.roles.has(known["role"])):
			diagnostics.append("Knowledge names no authored action, role or need: %s %s %s" % [known["action"], known["role"], known["need"]])
		elif known["property"] != &"" and not _is_feature(known["property"], known["value"], content):
			diagnostics.append("Knowledge names no feature he could perceive: %s=%s" % [known["property"], known["value"]])
	if diagnostics.is_empty():
		diagnostics = _counted_on_intuitions(knowledge, content)
	return diagnostics


## A symbol property takes any symbol; a number one of the bands of its range.
func _is_feature(property: StringName, value: String, content) -> bool:
	var definition = content.get_property_definition(DomainId.property(property))
	if definition == null or definition.value_family == PropertyDefinition.ValueFamily.BOOLEAN:
		return false
	if definition.value_family == PropertyDefinition.ValueFamily.NUMBER:
		return definition.min_value != null and definition.max_value != null and FeatureCues.BANDS.has(value)
	return true


## A weak record only inclines him to try, also when several of them meet in one
## thing (ExperienceCandidateSource.FAMILIAR_HUNCH).
func _counted_on_intuitions(knowledge: Array, content) -> Array[String]:
	var lines := {}
	for hunch in _hunches(knowledge.filter(func(known): return known["confidence"] < ExperienceCandidateSource.FAMILIAR_HUNCH), content):
		var line := "%s|%s" % [hunch["action"], hunch["effect"]]
		if not lines.has(line):
			lines[line] = {}
		lines[line][hunch["cue"]] = maxf(hunch["weight"], lines[line].get(hunch["cue"], 0.0))
	var diagnostics: Array[String] = []
	for line in lines:
		var total: float = lines[line].values().reduce(func(sum, weight): return sum + weight, 0.0)
		if total >= ExperienceCandidateSource.FAMILIAR_HUNCH:
			diagnostics.append("Intuitions add up to what he would count on (%s): %s" % [total, line])
	return diagnostics


## Starting knowledge as hunches. A capability the act already requires is what
## the act itself stands for.
func _hunches(knowledge: Array, content) -> Array:
	return knowledge.map(func(known):
		var action = content.get_action_definition(DomainId.action(known["action"]))
		var cue := "act"
		if known["property"] != &"":
			cue = "%s=%s" % [FeatureCues.label(known["role"], known["property"]), known["value"]]
		elif known["role"] != &"":
			var label := FeatureCues.label(known["role"], known["capability"])
			if not FeatureCues.required_labels(action.requirements).has(label):
				cue = label
		return {
			"action": known["action"], "effect": ExperienceLedger.FEELS + String(known["need"]), "cue": cue,
			"weight": known["confidence"], "size": known["expected_relief"],
		}
	)
