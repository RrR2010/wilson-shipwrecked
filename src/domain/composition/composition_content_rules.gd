class_name CompositionContentRules
extends RefCounted

## How the composition vocabulary and the rest of the content must fit, checked when
## the content is sealed.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const StimulusDefinition = preload("res://src/domain/composition/stimulus_definition.gd")


static func validate(registry) -> MutationResult:
	var catalogue = registry.composition
	for event in registry.event_definitions():
		for emission in event.emissions:
			var problem := _emission_problem(emission, event, catalogue)
			if problem != "":
				return _failure("event %s: %s" % [event.id.value, problem])
	if catalogue == null:
		return MutationResult.success(&"composition_valid")
	var weather: Dictionary = catalogue.weather_conditions.duplicate()
	for definition in registry.weather_definitions():
		for condition in definition.conditions:
			weather[StringName(condition)] = true
	var protections: Dictionary = catalogue.protections.duplicate()
	for rule in registry.protection_rule_definitions():
		protections[rule.exposure_kind] = true
	for stimulus in catalogue.stimuli():
		for condition in stimulus.conditions:
			if not weather.has(condition.condition_id):
				return _failure("stimulus %s: unknown weather condition %s" % [stimulus.id, condition.condition_id])
		if stimulus.protection != &"" and not protections.has(stimulus.protection):
			return _failure("stimulus %s: unknown protection %s" % [stimulus.id, stimulus.protection])
	for affordance in catalogue.affordances():
		if registry.get_property_definition(DomainId.property(affordance.id)) != null:
			return _failure("affordance %s has the name of a property" % affordance.id)
	for effect in catalogue.effects():
		if effect.event != &"" and not registry.get_event_definition(DomainId.event_definition(effect.event)).perceptible_roles.has(&"target"):
			return _failure("effect %s: its event %s must show the target" % [effect.id, effect.event])
	for writer in _other_writers(registry):
		if catalogue.axis_of_property(writer[0]) != null:
			return _failure("%s writes the state %s, which only effects may change" % [writer[1], writer[0].value])
	return MutationResult.success(&"composition_valid")


static func _emission_problem(emission: Dictionary, event, catalogue) -> String:
	var stimulus = null if catalogue == null else catalogue.stimulus(emission.stimulus)
	if stimulus == null:
		return "emits unknown stimulus %s" % emission.stimulus
	if stimulus.unit != StimulusDefinition.ONCE:
		return "emits %s, which is not given once" % emission.stimulus
	if not event.perceptible_roles.has(emission.to):
		return "emits to %s, which is not a role it shows" % emission.to
	return ""


## [property id, what writes it] of everything outside the composition rules.
static func _other_writers(registry) -> Array:
	var writers: Array = []
	for definition in registry.environmental_response_definitions():
		writers.append([definition.target_property, "environmental response %s" % definition.id])
	for definition in registry.dynamic_process_definitions():
		writers.append([definition.target_property, "dynamic process %s" % definition.id])
	for definition in registry.property_derivation_definitions():
		writers.append([definition.output_property, "derivation %s" % definition.id])
	for definition in registry.quantity_replenishment_definitions():
		writers.append([definition.progress_property, "renewal %s" % definition.id])
	for definition in registry.growth_definitions():
		writers.append([definition.progress_property, "growth %s" % definition.id])
	for definition in registry.transformation_definitions():
		for policies in [definition.property_policies] + definition.by_products.map(func(by_product): return by_product["property_policies"]):
			for axis in registry.composition.axes():
				if policies.has(axis.property_id.key()) or policies.has(axis.band_property_id.key()):
					writers.append([axis.property_id, "transformation %s" % definition.id])
	for resolution in registry.action_resolution_definitions():
		for outcome in resolution.outcomes:
			for effect in outcome.effects:
				if effect.kind == ActionEffect.Kind.SET_PROPERTY or effect.kind == ActionEffect.Kind.CHANGE_PROPERTY:
					writers.append([effect.semantic_id, "resolution %s" % resolution.definition_id])
	return writers


static func _failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_composition", [message])
