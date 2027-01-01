class_name ContentRegistry
extends RefCounted

const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const PropertyInputSelector = preload("res://src/domain/physical/property_input_selector.gd")
const EntityDefinition = preload("res://src/domain/content/entity_definition.gd")
const MaterialDefinition = preload("res://src/domain/content/material_definition.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const EventDefinition = preload("res://src/domain/content/event_definition.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const TransformationDefinition = preload("res://src/domain/content/transformation_definition.gd")
const TransformationCoverage = preload("res://src/domain/content/transformation_coverage.gd")
const AssemblyContentRules = preload("res://src/domain/content/assembly_content_rules.gd")
const CompositionContentRules = preload("res://src/domain/composition/composition_content_rules.gd")

## Built-in event of an act that could not start or did nothing: Wilson sees that
## his try came to nothing, and no reason why.
const ATTEMPT_REJECTED_EVENT: StringName = &"attempt_rejected"

## Validated authored-definition registry.
## Definitions may be registered only during bootstrap; seal() makes accidental
## runtime authoring mutation fail fast. Runtime stores never live here.

var _entity_definitions: Dictionary = {}
var _place_definitions: Dictionary = {}
var _material_definitions: Dictionary = {}
var _property_definitions: Dictionary = {}
var _event_definitions: Dictionary = {}
var _assembly_definitions: Dictionary = {}
var _assemblies_by_host: Dictionary = {}
var _property_derivation_definitions: Dictionary = {}
var _action_definitions: Dictionary = {}
var _action_resolution_definitions: Dictionary = {}
var _dynamic_process_definitions: Dictionary = {}
var _quantity_replenishment_definitions: Dictionary = {}
var _weather_definitions: Dictionary = {}
var _weather_transition_definitions: Dictionary = {}
var _environmental_response_definitions: Dictionary = {}
var _protection_rule_definitions: Dictionary = {}
var _relation_failure_definitions: Dictionary = {}
var _need_definitions: Dictionary = {}
var _need_relief_definitions: Dictionary = {}
var _wilson_profile_definitions: Dictionary = {}
var _actor_profile_definitions: Dictionary = {}
var _transformation_definitions: Dictionary = {}
var _growth_definitions: Dictionary = {}
var _attempt_rejected_definition = null
var _emotion_definitions: Dictionary = {}
var _weakening_definitions: Array = []
var _need_exposure_definitions: Array = []
var _site_project_definitions: Dictionary = {}
var _goal_definitions: Dictionary = {}
## The vocabulary objects are composed from (CompositionCatalogue), or null.
var composition = null
## AttentionDefinition, or null: then he goes from one thing straight to the next.
var attention = null
## KnockDefinition, or null: then nothing that comes down hits anybody.
var knocks = null
## FeelingDefinition, or null: then only what content ties to events moves him.
var feelings = null
## BoredomDefinition, or null where boredom is only a need that acts relieve.
var boredom = null
## MovementDefinition, or null where he goes at the motion port's one speed.
var movement = null
## DayDefinition, or null: no day passes.
var day = null
## How many hands he has to hold things with (HandRoom); 0 for no limit.
var hands := 0
var _sealed := false
## Sorted views of the sealed definitions, derived on first read.
var _sorted_views: Dictionary = {}
## The needs of the sealed content; a NeedSet never changes.
var _need_set = null


## Capabilities content may name: the closed catalogue, then those derived from
## composition, in a stable order.
func capability_names() -> Array:
	return _sealed_view(&"capabilities", func():
		var names: Array = CapabilityCatalog.ADMITTED + CapabilityCatalog.RESERVED
		if composition != null:
			for affordance in composition.affordances():
				if not names.has(affordance.id):
					names.append(affordance.id)
		return names)


func knows_capability(capability_name: StringName) -> bool:
	return CapabilityCatalog.is_known(capability_name) or (composition != null and composition.affordance(capability_name) != null)


func register_property_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_property_definition requires PropertyDefinition")
	definition.id.assert_kind(DomainId.Kind.PROPERTY)
	var definition_key = definition.id.key()
	if _property_definitions.has(definition_key):
		return MutationResult.failure(&"duplicate_property_definition", ["Duplicate property definition: %s" % definition.id.sort_key()])
	_property_definitions[definition_key] = definition
	return MutationResult.success(&"property_definition_registered", definition)


func register_event_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_event_definition requires EventDefinition")
	definition.id.assert_kind(DomainId.Kind.EVENT_DEFINITION)
	var definition_key = definition.id.key()
	if _event_definitions.has(definition_key):
		return MutationResult.failure(&"duplicate_event_definition", ["Duplicate event definition: %s" % definition.id.sort_key()])
	_event_definitions[definition_key] = definition
	return MutationResult.success(&"event_definition_registered", definition)


func register_entity_definition(definition: EntityDefinition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_entity_definition requires EntityDefinition")
	var definition_key := definition.id.key()
	if _entity_definitions.has(definition_key):
		return MutationResult.failure(&"duplicate_entity_definition", ["Duplicate entity definition: %s" % definition.id.sort_key()])
	_entity_definitions[definition_key] = definition
	return MutationResult.success(&"entity_definition_registered", definition)


func register_place_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_place_definition requires PlaceDefinition")
	if _place_definitions.has(definition.id.key()):
		return MutationResult.failure(&"duplicate_place_definition", ["Duplicate place definition: %s" % definition.id.sort_key()])
	_place_definitions[definition.id.key()] = definition
	return MutationResult.success(&"place_definition_registered", definition)


## Null for a place content gives no point.
func get_place_definition(place_id):
	return _place_definitions.get(place_id.key())


## In stable id order.
func place_definitions() -> Array:
	var result: Array = _place_definitions.values()
	result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result


func register_material_definition(definition: MaterialDefinition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_material_definition requires MaterialDefinition")
	var definition_key = definition.id.key()
	if _material_definitions.has(definition_key):
		return MutationResult.failure(&"duplicate_material_definition", ["Duplicate material definition: %s" % definition.id.sort_key()])
	_material_definitions[definition_key] = definition
	return MutationResult.success(&"material_definition_registered", definition)


func register_assembly_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_assembly_definition requires AssemblyDefinition")
	definition.id.assert_kind(DomainId.Kind.ASSEMBLY_DEFINITION)
	var definition_key = definition.id.key()
	if _assembly_definitions.has(definition_key):
		return MutationResult.failure(&"duplicate_assembly_definition", ["Duplicate assembly definition: %s" % definition.id.sort_key()])
	if definition.host != null:
		if _assemblies_by_host.has(definition.host.key()):
			return MutationResult.failure(&"duplicate_assembly_host", ["Two assemblies on one host: %s" % definition.host.sort_key()])
		_assemblies_by_host[definition.host.key()] = definition
	_assembly_definitions[definition_key] = definition
	return MutationResult.success(&"assembly_definition_registered", definition)


func register_property_derivation_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_property_derivation_definition requires PropertyDerivationDefinition")
	assert(definition.id != &"", "PropertyDerivationDefinition requires stable id")
	if _property_derivation_definitions.has(definition.id):
		return MutationResult.failure(&"duplicate_property_derivation_definition", ["Duplicate property derivation definition: %s" % String(definition.id)])
	_property_derivation_definitions[definition.id] = definition
	return MutationResult.success(&"property_derivation_definition_registered", definition)


func register_action_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_action_definition requires ActionDefinition")
	definition.id.assert_kind(DomainId.Kind.ACTION)
	var definition_key = definition.id.key()
	if _action_definitions.has(definition_key):
		return MutationResult.failure(&"duplicate_action_definition", ["Duplicate action definition: %s" % definition.id.sort_key()])
	_action_definitions[definition_key] = definition
	return MutationResult.success(&"action_definition_registered", definition)


func register_action_resolution_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_action_resolution_definition requires ActionResolutionDefinition")
	definition.action_id.assert_kind(DomainId.Kind.ACTION)
	assert(definition.definition_id != &"", "ActionResolutionDefinition requires stable definition_id")
	if _action_resolution_definitions.has(definition.definition_id):
		return MutationResult.failure(&"duplicate_action_resolution_definition", ["Duplicate action resolution definition: %s" % String(definition.definition_id)])
	_action_resolution_definitions[definition.definition_id] = definition
	return MutationResult.success(&"action_resolution_definition_registered", definition)


func register_dynamic_process_definition(definition) -> MutationResult:
	return _register_named_definition(_dynamic_process_definitions, definition, &"dynamic_process_definition_registered", &"duplicate_dynamic_process_definition")


func register_quantity_replenishment_definition(definition) -> MutationResult:
	return _register_named_definition(_quantity_replenishment_definitions, definition, &"quantity_replenishment_definition_registered", &"duplicate_quantity_replenishment_definition")


func register_weather_definition(definition) -> MutationResult:
	return _register_named_definition(_weather_definitions, definition, &"weather_definition_registered", &"duplicate_weather_definition")


func register_weather_transition_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "register_weather_transition_definition requires WeatherTransitionDefinition")
	var key := StringName(definition.stable_key())
	if _weather_transition_definitions.has(key):
		return MutationResult.failure(&"duplicate_weather_transition_definition", ["Duplicate weather transition definition: %s" % definition.stable_key()])
	_weather_transition_definitions[key] = definition
	return MutationResult.success(&"weather_transition_definition_registered", definition)


func register_environmental_response_definition(definition) -> MutationResult:
	return _register_named_definition(_environmental_response_definitions, definition, &"environmental_response_definition_registered", &"duplicate_environmental_response_definition")


func register_protection_rule_definition(definition) -> MutationResult:
	return _register_named_definition(_protection_rule_definitions, definition, &"protection_rule_definition_registered", &"duplicate_protection_rule_definition")


func register_relation_failure_definition(definition) -> MutationResult:
	return _register_named_definition(_relation_failure_definitions, definition, &"relation_failure_definition_registered", &"duplicate_relation_failure_definition")


func register_growth_definition(definition) -> MutationResult:
	return _register_named_definition(_growth_definitions, definition, &"growth_definition_registered", &"duplicate_growth_definition")


func growth_definitions() -> Array:
	return _sorted_named_definitions(_growth_definitions)


func register_transformation_definition(definition) -> MutationResult:
	return _register_named_definition(_transformation_definitions, definition, &"transformation_definition_registered", &"duplicate_transformation_definition")


func transformation_definitions() -> Array:
	return _sorted_named_definitions(_transformation_definitions)


## Candidates in stable id order; the first whose requirement holds applies.
func transformations_for(source_type: DomainId, trigger: StringName) -> Array:
	return transformation_definitions().filter(func(definition):
		return definition.trigger == trigger and definition.source_type.equals(source_type))


## A need added on top of the core needs.
func register_need_definition(definition) -> MutationResult:
	if not _sealed and NeedSet.core().has(definition.id):
		return MutationResult.failure(&"duplicate_need_definition", ["Need %s is already a core need" % String(definition.id)])
	return _register_named_definition(_need_definitions, definition, &"need_definition_registered", &"duplicate_need_definition")


## A DriveConsequenceDefinition authored as content.
func register_need_relief_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	var key := StringName(definition.stable_key())
	if _need_relief_definitions.has(key):
		return MutationResult.failure(&"duplicate_need_relief_definition", ["Duplicate need relief: %s" % definition.stable_key()])
	_need_relief_definitions[key] = definition
	return MutationResult.success(&"need_relief_definition_registered", definition)


func register_actor_profile_definition(definition) -> MutationResult:
	return _register_named_definition(_actor_profile_definitions, definition, &"actor_profile_definition_registered", &"duplicate_actor_profile_definition")


func get_actor_profile_definition(profile_id: StringName):
	return _actor_profile_definitions.get(profile_id)


func has_actor_profiles() -> bool:
	return not _actor_profile_definitions.is_empty()


func register_wilson_profile_definition(definition) -> MutationResult:
	return _register_named_definition(_wilson_profile_definitions, definition, &"wilson_profile_definition_registered", &"duplicate_wilson_profile_definition")


func need_set():
	if _need_set != null:
		return _need_set
	var result = NeedSet.core().extended(_need_definitions.values())
	if _sealed:
		_need_set = result
	return result


func need_relief_definitions() -> Array:
	var result: Array = _need_relief_definitions.values()
	result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result


func get_wilson_profile_definition(profile_id: StringName):
	return _wilson_profile_definitions.get(profile_id)


func wilson_profile_ids() -> Array[String]:
	return _named_definition_ids(_wilson_profile_definitions)


func register_emotion_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	if _emotion_definitions.has(definition.id):
		return MutationResult.failure(&"duplicate_emotion_definition", ["Duplicate emotion: %s" % String(definition.id)])
	_emotion_definitions[definition.id] = definition
	return MutationResult.success(&"emotion_definition_registered", definition)


func register_weakening_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	if _weakening_definitions.any(func(held): return held.stable_key() == definition.stable_key()):
		return MutationResult.failure(&"duplicate_weakening_definition", ["Duplicate weakening: %s" % definition.stable_key()])
	_weakening_definitions.append(definition)
	return MutationResult.success(&"weakening_definition_registered", definition)


func register_need_exposure_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	if _need_exposure_definitions.any(func(held): return held.stable_key() == definition.stable_key()):
		return MutationResult.failure(&"duplicate_need_exposure_definition", ["Duplicate exposure: %s" % definition.stable_key()])
	_need_exposure_definitions.append(definition)
	return MutationResult.success(&"need_exposure_definition_registered", definition)


func register_site_project_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	if _site_project_definitions.has(definition.id.key()):
		return MutationResult.failure(&"duplicate_project_definition", ["Duplicate project: %s" % definition.id.sort_key()])
	_site_project_definitions[definition.id.key()] = definition
	return MutationResult.success(&"project_definition_registered", definition)


func register_goal_definition(definition) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	if _goal_definitions.has(definition.id.key()) or _site_project_definitions.has(definition.id.key()):
		return MutationResult.failure(&"duplicate_goal_definition", ["Duplicate goal: %s" % definition.id.sort_key()])
	_goal_definitions[definition.id.key()] = definition
	return MutationResult.success(&"goal_definition_registered", definition)


## In stable id order.
func goal_definitions() -> Array:
	return _sorted_nominal_definitions(_goal_definitions)


func need_exposure_definitions() -> Array:
	return _need_exposure_definitions.duplicate()


## Stable id order.
func site_project_definitions() -> Array:
	return _sorted_nominal_definitions(_site_project_definitions)


func get_emotion_definition(emotion_id: StringName):
	return _emotion_definitions.get(emotion_id)


## Stable id order.
func emotion_definitions() -> Array:
	var ids: Array = _emotion_definitions.keys()
	ids.sort_custom(func(a, b): return String(a) < String(b))
	return ids.map(func(emotion_id): return _emotion_definitions[emotion_id])


func weakening_definitions() -> Array:
	return _weakening_definitions.duplicate()


func get_action_definition_by_name(action_name: StringName):
	return get_action_definition(DomainId.action(action_name))


func _validate_emotions() -> MutationResult:
	for definition in _emotion_definitions.values():
		for appraisal in definition.appraisals:
			for event_name in definition.appraisals[appraisal]["events"]:
				if event_name != ATTEMPT_REJECTED_EVENT and not _event_definitions.has(DomainId.event_definition(event_name).key()):
					return MutationResult.failure(&"missing_event_definition", ["Emotion %s names unknown event %s" % [definition.id, event_name]])
	for definition in _weakening_definitions:
		if definition.need_id != &"":
			if not need_set().has(definition.need_id):
				return MutationResult.failure(&"unknown_need", ["Weakening by unknown need %s" % definition.need_id])
			continue
		if get_action_definition_by_name(definition.action_id) == null:
			return MutationResult.failure(&"missing_action_definition", ["Weakening by unknown action %s" % definition.action_id])
		if not _event_definitions.has(DomainId.event_definition(definition.event_id).key()):
			return MutationResult.failure(&"missing_event_definition", ["Weakening by unknown event %s" % definition.event_id])
	return MutationResult.success(&"emotions_valid")


func seal() -> MutationResult:
	if not _property_definitions.is_empty():
		var property_validation = _validate_property_references()
		if not property_validation.ok:
			return property_validation
	var environment_validation = _validate_environment_references()
	if not environment_validation.ok:
		return environment_validation
	for profile in _wilson_profile_definitions.values():
		for need_id in profile.need_curves:
			if not need_set().has(StringName(need_id)):
				return MutationResult.failure(&"unknown_need", ["Profile %s bends the curve of unknown need %s" % [profile.id, need_id]])
	for profile in _wilson_profile_definitions.values():
		for memory in profile.memories:
			if not _emotion_definitions.has(memory["emotion"]):
				return MutationResult.failure(&"unknown_emotion", ["Profile %s is born remembering an unknown emotion %s" % [profile.id, memory["emotion"]]])
	var renewal_validation = _validate_renewals()
	if not renewal_validation.ok:
		return renewal_validation
	var exposure_validation = _validate_need_exposures()
	if not exposure_validation.ok:
		return exposure_validation
	var project_validation = _validate_site_projects()
	if not project_validation.ok:
		return project_validation
	var perceivable_validation = _validate_perceivable_tags()
	if not perceivable_validation.ok:
		return perceivable_validation
	var material_validation = _validate_material_definitions()
	if not material_validation.ok:
		return material_validation
	for resolution in _action_resolution_definitions.values():
		if not _action_definitions.has(resolution.action_id.key()):
			return MutationResult.failure(&"missing_action_definition", ["Missing action definition for %s" % resolution.action_id.sort_key()])
		var roles: Array[StringName] = _action_definitions[resolution.action_id.key()].roles
		for outcome in resolution.outcomes:
			if not _event_definitions.has(outcome.event_type.key()):
				return MutationResult.failure(&"missing_event_definition", ["Missing event definition for %s" % outcome.event_type.sort_key()])
			if outcome.odds == null:
				continue
			for term in outcome.odds.terms:
				if not roles.has(term.role_name):
					return MutationResult.failure(&"unknown_odds_role", ["Odds role %s is not a role of %s" % [String(term.role_name), resolution.action_id.sort_key()]])
				if not _property_definitions.has(term.property_id.key()):
					return MutationResult.failure(&"missing_property_definition", ["Missing odds property definition %s" % term.property_id.sort_key()])
	var need_validation = _validate_needs()
	if not need_validation.ok:
		return need_validation
	var transformation_validation = _validate_transformations()
	if not transformation_validation.ok:
		return transformation_validation
	var effect_validation = _validate_effects()
	if not effect_validation.ok:
		return effect_validation
	var assembly_validation = AssemblyContentRules.validate(self)
	if not assembly_validation.ok:
		return assembly_validation
	var growth_validation = _validate_growth()
	if not growth_validation.ok:
		return growth_validation
	var emotion_validation = _validate_emotions()
	if not emotion_validation.ok:
		return emotion_validation
	var composition_validation = CompositionContentRules.validate(self)
	if not composition_validation.ok:
		return composition_validation
	for place in _place_definitions.values():
		for name in place.neighbours:
			if get_place_definition(DomainId.place(name)) == null:
				return MutationResult.failure(&"missing_place_definition", ["%s borders unknown %s" % [place.id.sort_key(), name]])
	_attempt_rejected_definition = _build_attempt_rejected_definition()
	_sealed = true
	return MutationResult.success(&"content_registry_sealed")


func _validate_property_references() -> MutationResult:
	for entity_definition in _entity_definitions.values():
		for property_key in entity_definition.base_property_keys():
			if not _property_definitions.has(property_key):
				return MutationResult.failure(&"missing_property_definition", ["Missing property definition for %s" % String(property_key)])
			var property_definition = _property_definitions[property_key]
			var value = entity_definition.get_base_property(property_definition.id)
			if not property_definition.validate_value(value):
				return MutationResult.failure(&"invalid_authored_property_value", ["Invalid value for %s on %s" % [property_definition.id.sort_key(), entity_definition.id.sort_key()]])
	for derivation in _property_derivation_definitions.values():
		if not _property_definitions.has(derivation.output_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing output property definition for derivation %s" % String(derivation.id)])
		if derivation.input_selectors.all(func(selector): return selector.optional):
			return MutationResult.failure(&"derivation_without_required_input", ["Derivation %s needs one required input" % String(derivation.id)])
		for selector in derivation.input_selectors:
			if not _property_definitions.has(selector.property_id.key()):
				return MutationResult.failure(&"missing_property_definition", ["Missing input property definition for derivation %s" % String(derivation.id)])
	return MutationResult.success(&"property_references_valid")


func _validate_material_definitions() -> MutationResult:
	for material in _material_definitions.values():
		for property_key in material.base_property_keys():
			if not _property_definitions.has(property_key):
				return MutationResult.failure(&"missing_property_definition", ["Missing property definition for %s on %s" % [String(property_key), material.id.sort_key()]])
			var property_definition = _property_definitions[property_key]
			if not property_definition.validate_value(material.get_base_property(property_definition.id)):
				return MutationResult.failure(&"invalid_authored_property_value", ["Invalid value for %s on %s" % [property_definition.id.sort_key(), material.id.sort_key()]])
		for tag in material.perceivable_tags():
			if tag.is_capability():
				if not material.has_capability(tag.target):
					return MutationResult.failure(&"invalid_perceivable_tag", ["Perceivable capability %s is not held by %s" % [tag.target.sort_key(), material.id.sort_key()]])
			elif not _property_definitions.has(tag.target.key()):
				return MutationResult.failure(&"missing_property_definition", ["Missing perceivable property definition %s on %s" % [tag.target.sort_key(), material.id.sort_key()]])
	return MutationResult.success(&"material_definitions_valid")


func _validate_perceivable_tags() -> MutationResult:
	for entity_definition in _entity_definitions.values():
		for tag in entity_definition.perceivable_tags():
			if tag.is_capability():
				if not entity_definition.has_capability(tag.target):
					return MutationResult.failure(&"invalid_perceivable_tag", ["Perceivable capability %s is not held by %s" % [tag.target.sort_key(), entity_definition.id.sort_key()]])
			elif not _property_definitions.has(tag.target.key()):
				return MutationResult.failure(&"missing_property_definition", ["Missing perceivable property definition %s on %s" % [tag.target.sort_key(), entity_definition.id.sort_key()]])
	return MutationResult.success(&"perceivable_tags_valid")


func _validate_environment_references() -> MutationResult:
	for definition in _dynamic_process_definitions.values():
		if not _property_definitions.has(definition.target_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing dynamic-process target property for %s" % String(definition.id)])
	for transition in _weather_transition_definitions.values():
		if not _weather_definitions.has(transition.from_weather):
			return MutationResult.failure(&"missing_weather_definition", ["Missing weather transition source: %s" % String(transition.from_weather)])
		if not _weather_definitions.has(transition.to_weather):
			return MutationResult.failure(&"missing_weather_definition", ["Missing weather transition target: %s" % String(transition.to_weather)])
		if transition.event_type != null and not _event_definitions.has(transition.event_type.key()):
			return MutationResult.failure(&"missing_event_definition", ["Missing weather transition event definition: %s" % transition.event_type.sort_key()])
	for definition in _environmental_response_definitions.values():
		if not _property_definitions.has(definition.target_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing environmental-response target property for %s" % String(definition.id)])
		if definition.susceptibility_property != null and not _property_definitions.has(definition.susceptibility_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing environmental-response susceptibility property for %s" % String(definition.id)])
	for definition in _protection_rule_definitions.values():
		if not _property_definitions.has(definition.coverage_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing protection coverage property for %s" % String(definition.id)])
		if not _property_definitions.has(definition.strength_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing protection strength property for %s" % String(definition.id)])
	for definition in _relation_failure_definitions.values():
		if not _property_definitions.has(definition.monitored_property.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing relation-failure monitored property for %s" % String(definition.id)])
	return MutationResult.success(&"environment_references_valid")


func _validate_need_exposures() -> MutationResult:
	var needs = need_set()
	for definition in _need_exposure_definitions:
		if not needs.has(definition.need_id):
			return MutationResult.failure(&"unknown_need", ["Exposure of unknown need %s" % definition.need_id])
		if not _weather_definitions.values().any(func(weather): return weather.conditions.has(definition.condition_id)):
			return MutationResult.failure(&"unknown_exposure_condition", ["Exposure to a condition no weather provides: %s" % definition.condition_id])
		if not knows_capability(definition.unless_capability):
			return MutationResult.failure(&"unknown_capability", ["Exposure avoided by unknown capability %s" % definition.unless_capability])
	return MutationResult.success(&"exposures_valid")


## A project builds a site, one stage per slot group, and requires interactions that
## exist apart from it.
func _validate_site_projects() -> MutationResult:
	for definition in _site_project_definitions.values():
		var label: String = definition.id.sort_key()
		var assembly = get_assembly_definition(definition.assembly_id)
		if assembly == null or not assembly.keeps_host or assembly.install.is_empty():
			return MutationResult.failure(&"invalid_project_site", ["Project %s needs an assembly that keeps its host and has an install act" % label])
		var staged: Array = []
		for stage in definition.stages:
			staged.append_array(stage.map(func(slot_id): return slot_id.value))
		var slots: Array = assembly.slots.map(func(slot): return slot.id.value)
		staged.sort_custom(func(a, b): return String(a) < String(b))
		slots.sort_custom(func(a, b): return String(a) < String(b))
		if staged != slots:
			return MutationResult.failure(&"invalid_project_stages", ["Project %s must stage every slot of its site once" % label])
		if definition.serves != &"" and not need_set().has(definition.serves):
			return MutationResult.failure(&"unknown_need", ["Project %s serves unknown need %s" % [label, definition.serves]])
		var installs: Array = [assembly.install["found"], assembly.install["add"]]
		for slot in assembly.slots:
			installs.append_array(slot.install_actions.values())
		for required in definition.requires_known:
			if get_action_definition_by_name(required["action"]) == null or installs.has(required["action"]):
				return MutationResult.failure(&"invalid_project_interaction", ["Project %s requires no authored act of its own: %s" % [label, required["action"]]])
			if get_event_definition(DomainId.event_definition(required["event"])) == null:
				return MutationResult.failure(&"missing_event_definition", ["Project %s requires unknown event %s" % [label, required["event"]]])
	for definition in _goal_definitions.values():
		if definition.shown_by != &"" and get_action_definition_by_name(definition.shown_by) == null:
			return MutationResult.failure(&"missing_action_definition", ["Goal %s is shown by unknown act %s" % [definition.id.sort_key(), definition.shown_by]])
	return MutationResult.success(&"projects_valid")


## Renewal rules may only name numeric state properties, conditions some weather
## regime provides, and requirements that can be decided about their single subject.
func _validate_renewals() -> MutationResult:
	var provided: Dictionary = {}
	for weather in _weather_definitions.values():
		for condition_id in weather.conditions:
			provided[condition_id] = true
	for definition in _quantity_replenishment_definitions.values():
		var label := String(definition.id)
		for property_id in [definition.capacity_property, definition.progress_property, definition.cycle_property]:
			if property_id == null:
				continue
			var property_definition = _property_definitions.get(property_id.key())
			if property_definition == null or property_definition.value_family != PropertyDefinition.ValueFamily.NUMBER:
				return MutationResult.failure(&"invalid_renewal_property", ["Renewal %s needs a numeric property: %s" % [label, property_id.sort_key()]])
		for condition in definition.conditions:
			if not provided.has(condition.condition_id):
				return MutationResult.failure(&"unknown_renewal_condition", ["Renewal %s reads a condition no weather provides: %s" % [label, String(condition.condition_id)]])
		for pair in [[definition.requirement, &"subject"], [definition.partner_requirement, &"partner"]]:
			if pair[0] != null and not _is_valid_renewal_predicate(pair[0], pair[1]):
				return MutationResult.failure(&"invalid_renewal_requirement", ["Renewal %s has an invalid requirement about role %s" % [label, String(pair[1])]])
	return MutationResult.success(&"renewals_valid")


func _is_valid_renewal_predicate(predicate, role: StringName) -> bool:
	match predicate.kind:
		RequirementPredicate.Kind.ALL_OF, RequirementPredicate.Kind.ANY_OF, RequirementPredicate.Kind.NOT:
			for child in predicate.children:
				if not _is_valid_renewal_predicate(child, role):
					return false
			return true
		RequirementPredicate.Kind.HAS_RELATION:
			return false
		RequirementPredicate.Kind.PROPERTY_COMPARE:
			var property_definition = _property_definitions.get(predicate.semantic_id.key())
			if property_definition == null or not property_definition.validate_value(predicate.expected_value):
				return false
			var ordered: bool = predicate.compare_op != RequirementPredicate.CompareOp.EQ and predicate.compare_op != RequirementPredicate.CompareOp.NE
			if ordered and not property_definition.supports_ordering():
				return false
	return predicate.role_name == role


## Every transfer must be declared, and every transform effect must ask for a trigger
## that exists, last among the effects on its subject.
func _validate_transformations() -> MutationResult:
	var triggers: Dictionary = {}
	for definition in transformation_definitions():
		var label := String(definition.id)
		var source = _entity_definitions.get(definition.source_type.key())
		if source == null or not _entity_definitions.has(definition.result_type.key()):
			return MutationResult.failure(&"missing_entity_definition", ["Transformation %s names an unknown source or result" % label])
		if definition.source_type.equals(definition.result_type):
			return MutationResult.failure(&"invalid_transformation", ["Transformation %s results in its own source" % label])
		if definition.requirement != null and not _is_valid_renewal_predicate(definition.requirement, &"subject"):
			return MutationResult.failure(&"invalid_transformation_requirement", ["Transformation %s has an invalid requirement about role subject" % label])
		for key in definition.property_policies:
			var property_definition = _property_definitions.get(key)
			if property_definition == null:
				return MutationResult.failure(&"missing_property_definition", ["Transformation %s has a policy for unknown property %s" % [label, String(key)]])
			if definition.property_policies[key]["policy"] == TransformationDefinition.Policy.SCALE \
					and property_definition.value_family != PropertyDefinition.ValueFamily.NUMBER:
				return MutationResult.failure(&"invalid_transformation", ["Transformation %s scales the non-numeric %s" % [label, String(key)]])
		var written: Dictionary = TransformationCoverage.written_on(source, self)
		var families: Array = [["property", written["properties"], definition.property_policies], ["relation", written["relations"], definition.relation_policies]]
		for by_product in definition.by_products:
			var by_product_validation = _validate_by_product(definition, by_product)
			if not by_product_validation.ok:
				return by_product_validation
			families.append(["property (by-product)", written["properties"], by_product["property_policies"]])
		for family in families:
			for key in family[1]:
				if not family[2].has(key):
					return MutationResult.failure(&"missing_transfer_policy", [
						"Transformation %s has no %s policy for %s, written by %s" % [label, family[0], String(key), family[1][key]]
					])
		triggers[definition.trigger] = true
	for resolution in action_resolution_definitions():
		var roles: Array[StringName] = _action_definitions[resolution.action_id.key()].roles
		for outcome in resolution.outcomes:
			var transformed: Dictionary = {}
			for effect in outcome.effects:
				if transformed.has(effect.subject_role) or transformed.has(effect.object_role):
					return MutationResult.failure(&"effect_after_transformation", ["%s changes a thing after transforming or destroying it" % String(resolution.definition_id)])
				if effect.kind == ActionEffect.Kind.DESTROY:
					transformed[effect.subject_role] = true
				if effect.kind != ActionEffect.Kind.TRANSFORM:
					continue
				if not roles.has(effect.subject_role):
					return MutationResult.failure(&"unknown_effect_role", ["%s transforms a role the action lacks: %s" % [String(resolution.definition_id), String(effect.subject_role)]])
				if not triggers.has(effect.value):
					return MutationResult.failure(&"unknown_transformation_trigger", ["No transformation declares the trigger %s" % String(effect.value)])
				transformed[effect.subject_role] = true
	return MutationResult.success(&"transformations_valid")


## A by-product is a creation: it must not lead back to its source, or splitting
## would make things without bound.
func _validate_by_product(definition, by_product: Dictionary) -> MutationResult:
	var label := String(definition.id)
	var result_type = by_product["result_type"]
	if not _entity_definitions.has(result_type.key()):
		return MutationResult.failure(&"missing_entity_definition", ["Transformation %s names an unknown by-product" % label])
	for key in by_product["property_policies"]:
		var property_definition = _property_definitions.get(key)
		if property_definition == null:
			return MutationResult.failure(&"missing_property_definition", ["Transformation %s has a by-product policy for unknown property %s" % [label, String(key)]])
		if by_product["property_policies"][key]["policy"] == TransformationDefinition.Policy.SCALE \
				and property_definition.value_family != PropertyDefinition.ValueFamily.NUMBER:
			return MutationResult.failure(&"invalid_transformation", ["Transformation %s scales the non-numeric %s" % [label, String(key)]])
	var pending: Array = [result_type]
	var seen: Dictionary = {}
	while not pending.is_empty():
		var type_id = pending.pop_back()
		if type_id.equals(definition.source_type):
			return MutationResult.failure(&"unbounded_by_product", ["Transformation %s by-product leads back to its source" % label])
		if seen.has(type_id.key()):
			continue
		seen[type_id.key()] = true
		for other in _transformation_definitions.values():
			if not other.source_type.equals(type_id):
				continue
			pending.append(other.result_type)
			for next in other.by_products:
				pending.append(next["result_type"])
	return MutationResult.success(&"by_product_valid")


## Effects that change or end a thing must name a role of their action.
func _validate_effects() -> MutationResult:
	for resolution in action_resolution_definitions():
		var roles: Array[StringName] = _action_definitions[resolution.action_id.key()].roles
		for outcome in resolution.outcomes:
			for effect in outcome.effects:
				if not [ActionEffect.Kind.CHANGE_QUANTITY, ActionEffect.Kind.CHANGE_PROPERTY, ActionEffect.Kind.DETACH, ActionEffect.Kind.DESTROY].has(effect.kind):
					continue
				if not roles.has(effect.subject_role):
					return MutationResult.failure(&"unknown_effect_role", ["%s changes a role the action lacks: %s" % [String(resolution.definition_id), String(effect.subject_role)]])
				if effect.kind == ActionEffect.Kind.CHANGE_PROPERTY:
					var property_definition = _property_definitions.get(effect.semantic_id.key())
					if property_definition == null or property_definition.value_family != PropertyDefinition.ValueFamily.NUMBER:
						return MutationResult.failure(&"invalid_effect_property", ["%s changes a property that is not a number: %s" % [String(resolution.definition_id), effect.semantic_id.sort_key()]])
	return MutationResult.success(&"effects_valid")


func _validate_growth() -> MutationResult:
	var provided: Dictionary = {}
	for weather in _weather_definitions.values():
		for condition_id in weather.conditions:
			provided[condition_id] = true
	## Progress properties another rule already keeps on a host.
	var owned: Dictionary = {}
	for renewal in _quantity_replenishment_definitions.values():
		owned[renewal.progress_property.key()] = true
	for definition in growth_definitions():
		var label := String(definition.id)
		if not _entity_definitions.has(definition.product_type.key()):
			return MutationResult.failure(&"missing_entity_definition", ["Growth %s grows an unknown product" % label])
		for property_id in [definition.progress_property, definition.cycle_property]:
			if property_id == null:
				continue
			var property_definition = _property_definitions.get(property_id.key())
			if property_definition == null or property_definition.value_family != PropertyDefinition.ValueFamily.NUMBER:
				return MutationResult.failure(&"invalid_growth_property", ["Growth %s needs a numeric property: %s" % [label, property_id.sort_key()]])
			if owned.has(property_id.key()):
				return MutationResult.failure(&"invalid_growth_property", ["Growth %s shares rule state: %s" % [label, property_id.sort_key()]])
			owned[property_id.key()] = true
		for condition in definition.conditions:
			if not provided.has(condition.condition_id):
				return MutationResult.failure(&"unknown_growth_condition", ["Growth %s reads a condition no weather provides: %s" % [label, String(condition.condition_id)]])
		if definition.requirement != null and not _is_valid_renewal_predicate(definition.requirement, &"subject"):
			return MutationResult.failure(&"invalid_growth_requirement", ["Growth %s has an invalid requirement about role subject" % label])
	return MutationResult.success(&"growth_valid")


func _build_attempt_rejected_definition():
	var seen: Dictionary = {}
	for action in _action_definitions.values():
		for role_name in action.roles:
			seen[role_name] = true
	var roles: Array[StringName] = []
	roles.assign(seen.keys())
	var modalities: Array[StringName] = [&"vision"]
	return EventDefinition.new(DomainId.event_definition(ATTEMPT_REJECTED_EVENT), roles, modalities)


func _validate_needs() -> MutationResult:
	var needs = need_set()
	var relieved: Dictionary = {}
	for relief in _need_relief_definitions.values():
		if not needs.has(relief.drive_id):
			return MutationResult.failure(&"unknown_need", ["Relief names unknown need %s" % String(relief.drive_id)])
		if not _action_definitions.has(relief.action_id.key()):
			return MutationResult.failure(&"missing_action_definition", ["Missing action definition for %s" % relief.action_id.sort_key()])
		if not _event_definitions.has(relief.event_type.key()):
			return MutationResult.failure(&"missing_event_definition", ["Missing event definition for %s" % relief.event_type.sort_key()])
		if relief.relief_property_id != null and not _property_definitions.has(relief.relief_property_id.key()):
			return MutationResult.failure(&"missing_property_definition", ["Missing relief property definition %s" % relief.relief_property_id.sort_key()])
		relieved[relief.drive_id] = true
	for need_id in _need_definitions:
		if not relieved.has(need_id):
			return MutationResult.failure(&"unrelievable_need", ["Need %s has nothing to relieve it" % String(need_id)])
	return MutationResult.success(&"needs_valid")


func is_sealed() -> bool:
	return _sealed


func get_property_definition(property_id):
	assert(property_id != null, "get_property_definition requires PropertyId")
	property_id.assert_kind(DomainId.Kind.PROPERTY)
	return _property_definitions.get(property_id.key())


## By DomainId.key(), as entity state overrides are stored.
func property_definition_by_key(key: StringName):
	return _property_definitions.get(key)


func validate_property_value(property_id, value: Variant) -> bool:
	var definition = get_property_definition(property_id)
	return definition == null or definition.validate_value(value)


func get_event_definition(event_id):
	assert(event_id != null, "get_event_definition requires EventDefinitionId")
	event_id.assert_kind(DomainId.Kind.EVENT_DEFINITION)
	if event_id.value == ATTEMPT_REJECTED_EVENT and not _event_definitions.has(event_id.key()):
		return _attempt_rejected_definition
	return _event_definitions.get(event_id.key())


func get_entity_definition(type_id: DomainId) -> EntityDefinition:
	type_id.assert_kind(DomainId.Kind.ENTITY_TYPE)
	return _entity_definitions.get(type_id.key())


func get_material_definition(material_id: DomainId) -> MaterialDefinition:
	material_id.assert_kind(DomainId.Kind.MATERIAL)
	return _material_definitions.get(material_id.key())


func has_material_definition(material_id: DomainId) -> bool:
	material_id.assert_kind(DomainId.Kind.MATERIAL)
	return _material_definitions.has(material_id.key())


func material_definition_ids() -> Array[String]:
	return _nominal_definition_ids(_material_definitions)


func has_entity_definition(type_id: DomainId) -> bool:
	type_id.assert_kind(DomainId.Kind.ENTITY_TYPE)
	return _entity_definitions.has(type_id.key())


func get_assembly_definition(definition_id):
	assert(definition_id != null, "get_assembly_definition requires AssemblyDefinitionId")
	definition_id.assert_kind(DomainId.Kind.ASSEMBLY_DEFINITION)
	return _assembly_definitions.get(definition_id.key())


## The assembly a type of thing is the whole of, or null.
func hosted_assembly(type_id: DomainId):
	return _assemblies_by_host.get(type_id.key())


func get_property_derivation_definition(definition_id: StringName):
	assert(definition_id != &"", "get_property_derivation_definition requires definition id")
	return _property_derivation_definitions.get(definition_id)


func property_derivation_definitions() -> Array:
	return _sorted_named_definitions(_property_derivation_definitions)


func get_action_definition(action_id):
	assert(action_id != null, "get_action_definition requires ActionId")
	action_id.assert_kind(DomainId.Kind.ACTION)
	return _action_definitions.get(action_id.key())


func get_action_resolution_definition(definition_id: StringName):
	assert(definition_id != &"", "get_action_resolution_definition requires definition id")
	return _action_resolution_definitions.get(definition_id)


func dynamic_process_definitions() -> Array:
	return _sorted_named_definitions(_dynamic_process_definitions)


func quantity_replenishment_definitions() -> Array:
	return _sorted_named_definitions(_quantity_replenishment_definitions)


func get_weather_definition(weather_id: StringName):
	return _weather_definitions.get(weather_id)


func weather_definitions() -> Array:
	return _sorted_named_definitions(_weather_definitions)


func weather_transition_definitions() -> Array:
	var result: Array = _weather_transition_definitions.values()
	result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result


func environmental_response_definitions() -> Array:
	return _sorted_named_definitions(_environmental_response_definitions)


func protection_rule_definitions() -> Array:
	return _sorted_named_definitions(_protection_rule_definitions)


func relation_failure_definitions() -> Array:
	return _sorted_named_definitions(_relation_failure_definitions)


func entity_definition_ids() -> Array[String]:
	return _nominal_definition_ids(_entity_definitions)


func property_definition_ids() -> Array[String]:
	return _nominal_definition_ids(_property_definitions)


func event_definition_ids() -> Array[String]:
	return _nominal_definition_ids(_event_definitions)


func assembly_definition_ids() -> Array[String]:
	return _nominal_definition_ids(_assembly_definitions)


func property_derivation_definition_ids() -> Array[String]:
	return _named_definition_ids(_property_derivation_definitions)


func action_definition_ids() -> Array[String]:
	return _nominal_definition_ids(_action_definitions)


func action_resolution_definition_ids() -> Array[String]:
	return _named_definition_ids(_action_resolution_definitions)


func material_definitions() -> Array:
	return _sorted_nominal_definitions(_material_definitions)


func event_definitions() -> Array:
	return _sorted_nominal_definitions(_event_definitions)


## Read-only sorted views for the derived capability/interaction report (#155).
func entity_definitions() -> Array:
	return _sorted_nominal_definitions(_entity_definitions)


func action_definitions() -> Array:
	return _sealed_view(&"actions", func(): return _sorted_nominal_definitions(_action_definitions))


func action_resolution_definitions() -> Array:
	return _sealed_view(&"resolutions", func():
		var result: Array = _action_resolution_definitions.values()
		result.sort_custom(func(a, b): return String(a.definition_id) < String(b.definition_id))
		return result)


## Once sealed nothing is registered, so the order is derived once. Callers get a copy.
func _sealed_view(name: StringName, derive: Callable) -> Array:
	if not _sealed:
		return derive.call()
	if not _sorted_views.has(name):
		_sorted_views[name] = derive.call()
	return _sorted_views[name].duplicate()


func assembly_definitions() -> Array:
	return _sorted_nominal_definitions(_assembly_definitions)


func _sorted_nominal_definitions(source: Dictionary) -> Array:
	var result: Array = source.values()
	result.sort_custom(func(a, b): return a.id.sort_key() < b.id.sort_key())
	return result


func _register_named_definition(source: Dictionary, definition, success_code: StringName, duplicate_code: StringName) -> MutationResult:
	if _sealed:
		return _sealed_failure()
	assert(definition != null, "authored definition cannot be null")
	assert(definition.id != &"", "authored definition requires stable id")
	if source.has(definition.id):
		return MutationResult.failure(duplicate_code, ["Duplicate authored definition: %s" % String(definition.id)])
	source[definition.id] = definition
	return MutationResult.success(success_code, definition)


func _sorted_named_definitions(source: Dictionary) -> Array:
	var result: Array = source.values()
	result.sort_custom(func(a, b): return String(a.id) < String(b.id))
	return result


func _named_definition_ids(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for definition_id in source.keys():
		result.append(String(definition_id))
	result.sort()
	return result


func _nominal_definition_ids(source: Dictionary) -> Array[String]:
	var result: Array[String] = []
	for definition in source.values():
		result.append(definition.id.sort_key())
	result.sort()
	return result


func _sealed_failure() -> MutationResult:
	return MutationResult.failure(&"content_registry_sealed", ["Cannot register content after seal()"])
