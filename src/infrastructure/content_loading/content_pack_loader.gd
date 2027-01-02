class_name ContentPackLoader
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const SemanticValueKey = preload("res://src/domain/core/semantic_value_key.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")
const PropertyDefinition = preload("res://src/domain/content/property_definition.gd")
const EntityDefinition = preload("res://src/domain/content/entity_definition.gd")
const PlaceDefinition = preload("res://src/domain/content/place_definition.gd")
const MaterialDefinition = preload("res://src/domain/content/material_definition.gd")
const MaterialAdjustment = preload("res://src/domain/content/material_adjustment.gd")
const MaterialComposition = preload("res://src/domain/content/material_composition.gd")
const CompositionLoader = preload("res://src/infrastructure/content_loading/composition_loader.gd")
const PerceivableTag = preload("res://src/domain/content/perceivable_tag.gd")
const EventDefinition = preload("res://src/domain/content/event_definition.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const ActionDefinition = preload("res://src/domain/actions/action_definition.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionResolutionDefinition = preload("res://src/domain/actions/action_resolution_definition.gd")
const ActionOutcomeDefinition = preload("res://src/domain/actions/action_outcome_definition.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const RareChance = preload("res://src/domain/composition/rare_chance.gd")
const ActionOdds = preload("res://src/domain/actions/action_odds.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
const AssemblySlotDefinition = preload("res://src/domain/physical/assembly_slot_definition.gd")
const PropertyDerivationDefinition = preload("res://src/domain/physical/property_derivation_definition.gd")
const PropertyInputSelector = preload("res://src/domain/physical/property_input_selector.gd")
const ProtectionRuleDefinition = preload("res://src/domain/physical/protection_rule_definition.gd")
const DynamicProcessDefinition = preload("res://src/domain/world/dynamic_process_definition.gd")
const WeatherDefinition = preload("res://src/domain/world/weather_definition.gd")
const WeatherTransitionDefinition = preload("res://src/domain/world/weather_transition_definition.gd")
const EnvironmentalResponseDefinition = preload("res://src/domain/world/environmental_response_definition.gd")
const EnvironmentalResponseTargetSelector = preload("res://src/domain/world/environmental_response_target_selector.gd")
const RelationFailureDefinition = preload("res://src/domain/world/relation_failure_definition.gd")
const CoreMind = preload("res://src/domain/content/core_mind.gd")
const NeedDefinition = preload("res://src/domain/content/need_definition.gd")
const KnowledgeRecordLoader = preload("res://src/infrastructure/content_loading/knowledge_record_loader.gd")
const WilsonProfileDefinition = preload("res://src/domain/content/wilson_profile_definition.gd")
const ActorProfileDefinition = preload("res://src/domain/actors/actor_profile_definition.gd")
const ActorActDefinition = preload("res://src/domain/actors/actor_act_definition.gd")
const DriveConsequenceDefinition = preload("res://src/domain/cognition/drive_consequence_definition.gd")
const QuantityReplenishmentDefinition = preload("res://src/domain/world/quantity_replenishment_definition.gd")
const RenewalCondition = preload("res://src/domain/world/renewal_condition.gd")
const GrowthDefinition = preload("res://src/domain/world/growth_definition.gd")
const TransformationDefinition = preload("res://src/domain/content/transformation_definition.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")
const FeelingDefinition = preload("res://src/domain/content/feeling_definition.gd")
const KnockDefinition = preload("res://src/domain/content/knock_definition.gd")
const AttentionDefinition = preload("res://src/domain/content/attention_definition.gd")
const BoredomDefinition = preload("res://src/domain/content/boredom_definition.gd")
const DayDefinition = preload("res://src/domain/content/day_definition.gd")
const MovementDefinition = preload("res://src/domain/content/movement_definition.gd")
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const WeakeningDefinition = preload("res://src/domain/content/weakening_definition.gd")
const NeedExposureDefinition = preload("res://src/domain/content/need_exposure_definition.gd")
const SiteFunctions = preload("res://src/domain/world/site_functions.gd")
const SiteProjectDefinition = preload("res://src/domain/projects/site_project_definition.gd")

## Suspects nothing can be aimed at.
const BODILESS_CAUSES: Array[StringName] = [SuspicionStore.UNSEEN_PRESENCE, SuspicionStore.NATURE]
const EMOTION_KEYS: Array[String] = ["id", "fade_seconds", "appraisals", "responses", "reach_shift", "mild"]

const TRANSFORMATION_KEYS: Array[String] = ["id", "source", "trigger", "result", "quantity", "properties", "relations", "requirement", "by_products"]
const ASSEMBLY_KEYS: Array[String] = ["id", "host", "slots", "keeps_host", "install", "functions"]
const GoalRecordLoader = preload("res://src/infrastructure/content_loading/goal_record_loader.gd")
const PROJECT_KEYS: Array[String] = ["id", "outcome", "serves", "requires_known", "assembly", "stages"]
const EXPOSURE_KEYS: Array[String] = ["need", "condition", "per_second", "unless_capability"]
const INSTALL_KEYS: Array[String] = ["found", "add", "fitted", "failed", "duration", "commit_fraction"]
const SLOT_KEYS: Array[String] = ["id", "role", "accepted_component", "optional", "min_count", "max_count", "provides", "socket", "install"]
## Effects that may aim at a part of their subject with "part": slot id.
const PART_EFFECTS: Array[String] = ["set_property", "change_property", "transform", "destroy"]
const BY_PRODUCT_KEYS: Array[String] = ["result", "quantity", "properties"]
const GROWTH_KEYS: Array[String] = [
	"id", "product", "required_capability", "progress_property", "seconds_per_attempt", "relation",
	"max_per_host", "max_per_place", "conditions", "requirement", "chance", "cycle_property", "falls",
]

const RENEWAL_KEYS: Array[String] = [
	"id", "capacity_property", "progress_property", "seconds_empty_to_full", "scarcity_threshold",
	"max_multiplier", "required_capability", "conditions", "requirement", "partner", "chance", "cycle_property",
]

const PROFILE_KEYS: Array[String] = ["id", "curiosity", "risk_tolerance", "independence", "pros", "cons"]
## Optional: fervour about an unseen presence.
const FERVOUR_KEYS: Array[String] = ["presence_belief", "presence_growth"]
const TRAIT_KEYS: Array[String] = ["curiosity", "risk_tolerance", "independence"]

const SCHEMA_VERSION := 1
## Packs a pack builds on, by path: read() and load_dictionary() join them.
const BASE := "base"
## The sections of a pack. "scenario" is read by ScenarioLayoutLoader.
const SECTIONS: Array[String] = [
	"actions", "actors", "assemblies", "attention", "boredom", "composition", "day", "dynamic_processes", "emotions",
	"entities", "environmental_responses", "events", "exposures", "feelings", "goals", "growth", "hands", "knocks", "materials", "movement",
	"need_reliefs", "needs", "places", "profiles", "projects", "properties",
	"property_derivations", "protection_rules", "relation_failures", "renewals", "resolutions", "scenario",
	"schema_version", "transformations", "weakenings", "weather", "weather_transitions",
]


## The whole pack in a file, with what it builds on; null when it is not one.
static func read(path: String):
	var pack = JSON.parse_string(FileAccess.get_file_as_string(path))
	return joined(pack) if pack is Dictionary else null


## A pack and the ones its "base" lists, as one: lists follow the base's, section by
## section; anything else a pack says replaces it. Null when a base cannot be read.
static func joined(pack: Dictionary):
	if not pack.has(BASE):
		return pack
	var result := {}
	for part in pack[BASE] + [pack]:
		var section = part if part is Dictionary else read(part)
		if section == null:
			return null
		for key in section:
			if section[key] is Array and result.get(key) is Array:
				result[key] = result[key] + section[key]
			elif key != BASE:
				result[key] = section[key]
	return result


func load_json(json_text: String) -> MutationResult:
	var parsed = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return MutationResult.failure(&"invalid_content_json", ["Content pack must decode to a Dictionary"])
	return load_dictionary(parsed)


func load_dictionary(pack: Dictionary) -> MutationResult:
	if pack.has(BASE):
		var whole = joined(pack)
		if whole == null:
			return _shape_failure("a pack in base cannot be read: %s" % [pack[BASE]])
		pack = whole
	if int(pack.get("schema_version", -1)) != SCHEMA_VERSION:
		return MutationResult.failure(&"unsupported_content_schema", ["Expected content schema version %d" % SCHEMA_VERSION])
	for key in pack:
		if not SECTIONS.has(String(key)):
			return _shape_failure("unknown section %s" % key)
	var registry = ContentRegistry.new()
	var result = _load_properties(pack.get("properties", []), registry)
	if not result.ok: return result
	var composition_loader = CompositionLoader.new()
	result = composition_loader.load_vocabulary(pack.get("composition"), registry)
	if not result.ok: return result
	result = _load_events(pack.get("events", []), registry)
	if not result.ok: return result
	result = _load_places(pack.get("places", []), registry)
	if not result.ok: return result
	result = composition_loader.materials(pack.get("materials", []))
	if not result.ok: return result
	result = _load_materials(result.value, registry)
	if not result.ok: return result
	result = composition_loader.finish(registry)
	if not result.ok: return result
	result = _load_entities(pack.get("entities", []), registry)
	if not result.ok: return result
	result = _load_assemblies(pack.get("assemblies", []), registry)
	if not result.ok: return result
	result = _load_property_derivations(pack.get("property_derivations", []), registry)
	if not result.ok: return result
	result = _load_dynamic_processes(pack.get("dynamic_processes", []), registry)
	if not result.ok: return result
	result = _load_protection_rules(pack.get("protection_rules", []), registry)
	if not result.ok: return result
	result = _load_weather(pack.get("weather", []), registry)
	if not result.ok: return result
	result = _load_weather_transitions(pack.get("weather_transitions", []), registry)
	if not result.ok: return result
	result = _load_environmental_responses(pack.get("environmental_responses", []), registry)
	if not result.ok: return result
	result = _load_relation_failures(pack.get("relation_failures", []), registry)
	if not result.ok: return result
	result = _load_renewals(pack.get("renewals", []), registry)
	if not result.ok: return result
	result = _load_actions(pack.get("actions", []), registry)
	if not result.ok: return result
	result = _load_resolutions(pack.get("resolutions", []), registry)
	if not result.ok: return result
	result = _generate_install_resolutions(registry)
	if not result.ok: return result
	result = _load_actors(pack.get("actors", []), registry)
	if not result.ok: return result
	result = _load_growth(pack.get("growth", []), registry)
	if not result.ok: return result
	result = _load_transformations(pack.get("transformations", []), registry)
	if not result.ok: return result
	result = _load_needs(pack.get("needs", []), registry)
	if not result.ok: return result
	result = _load_need_reliefs(pack.get("need_reliefs", []), registry)
	if not result.ok: return result
	if pack.has("hands"):
		if not _is_number(pack["hands"]) or float(pack["hands"]) < 1.0 or float(pack["hands"]) != floorf(float(pack["hands"])):
			return _shape_failure("hands must be a whole number above 0")
		registry.hands = int(pack["hands"])
	if pack.has("attention"):
		var problem: String = AttentionDefinition.problem(pack["attention"])
		if problem != "":
			return _shape_failure(problem)
		registry.attention = AttentionDefinition.new(pack["attention"])
	if pack.has("boredom"):
		var problem: String = BoredomDefinition.problem(pack["boredom"])
		if problem != "":
			return _shape_failure(problem)
		registry.boredom = BoredomDefinition.new(pack["boredom"])
	if pack.has("day"):
		var problem: String = DayDefinition.problem(pack["day"])
		if problem != "":
			return _shape_failure(problem)
		registry.day = DayDefinition.new(pack["day"])
		for action in registry.action_definitions():
			for phase in action.daylight:
				if not registry.day.has_phase(phase):
					return _shape_failure("action %s names an unknown phase of the day: %s" % [action.id.value, phase])
	if pack.has("movement"):
		var problem: String = MovementDefinition.problem(pack["movement"])
		if problem != "":
			return _shape_failure(problem)
		registry.movement = MovementDefinition.new(pack["movement"])
	if pack.has("knocks"):
		var problem: String = KnockDefinition.problem(pack["knocks"])
		if problem != "":
			return _shape_failure(problem)
		var knocks = KnockDefinition.new(pack["knocks"])
		var hit = registry.get_event_definition(DomainId.event_definition(knocks.event))
		if hit == null or not hit.perceptible_roles.has(&"target") or not hit.perceptible_roles.has(&"source"):
			return _shape_failure("knocks needs a known event that shows target and source")
		registry.knocks = knocks
	result = _load_wilson_profiles(pack.get("profiles", []), registry)
	if not result.ok: return result
	result = _load_emotions(CoreMind.emotions(), registry)
	if not result.ok: return result
	result = _load_emotions(pack.get("emotions", []), registry)
	if not result.ok: return result
	if pack.has("feelings"):
		var problem: String = FeelingDefinition.problem(pack["feelings"])
		if problem != "":
			return _shape_failure(problem)
		registry.feelings = FeelingDefinition.new(pack["feelings"])
		for id in registry.feelings.emotions.keys() + registry.feelings.pleasant.keys():
			if registry.get_emotion_definition(id) == null:
				return _shape_failure("feelings names an unknown emotion: %s" % id)
	result = _load_weakenings(pack.get("weakenings", []), registry)
	if not result.ok: return result
	result = _load_exposures(pack.get("exposures", []), registry)
	if not result.ok: return result
	result = GoalRecordLoader.load_into(pack.get("goals", []), registry)
	if not result.ok: return result
	result = _load_projects(pack.get("projects", []), registry)
	if not result.ok: return result
	var seal_result = registry.seal()
	if not seal_result.ok:
		return MutationResult.failure(&"content_pack_validation_failed", seal_result.diagnostics)
	return MutationResult.success(&"content_pack_loaded", registry)


func _load_properties(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("properties must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("family"):
			return _shape_failure("property record requires id and family")
		var family = _property_family(String(record["family"]))
		if family < 0: return MutationResult.failure(&"unknown_property_family", [String(record["family"])])
		var bands = record.get("bands", [])
		if not (bands is Array): return _shape_failure("property bands must be an Array")
		var problem := PropertyDefinition.band_problem(family, record.get("min"), record.get("max"), bands)
		if problem != "":
			return _shape_failure("property %s: %s" % [record["id"], problem])
		var result = registry.register_property_definition(PropertyDefinition.new(
			DomainId.property(StringName(record["id"])), family, record.get("min"), record.get("max"), bands
		))
		if not result.ok: return result
	return MutationResult.success(&"content_properties_loaded")


func _load_events(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("events must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id"):
			return _shape_failure("event record requires id")
		var roles_result = _string_name_array(record.get("perceptible_roles", []), "event perceptible_roles")
		if not roles_result.ok: return roles_result
		var modalities_result = _string_name_array(record.get("modalities", []), "event modalities")
		if not modalities_result.ok: return modalities_result
		var access_scope = _event_access_scope(String(record.get("access_scope", "spatial_roles")))
		if access_scope < 0:
			return MutationResult.failure(&"unknown_event_access_scope", [String(record.get("access_scope"))])
		if record.has("means"):
			return _shape_failure("event 'means' was replaced by takes_target and unexplained_gain")
		for trait_key in ["takes_target", "unexplained_gain", "sudden", "mishap", "sends_off"]:
			if record.has(trait_key) and not (record[trait_key] is bool):
				return _shape_failure("event %s must be a boolean" % trait_key)
		var definition = EventDefinition.new(
			DomainId.event_definition(StringName(record["id"])),
			roles_result.value,
			modalities_result.value,
			float(record.get("base_confidence", 1.0)),
			access_scope,
			bool(record.get("context_transition", false)),
			record.get("takes_target", false),
			record.get("unexplained_gain", false)
		)
		var emissions = CompositionLoader.event_emissions(record)
		if not emissions.ok: return emissions
		definition.emissions = emissions.value
		definition.sudden = record.get("sudden", false)
		definition.mishap = record.get("mishap", false)
		definition.sends_off = record.get("sends_off", false)
		var unfolds = record.get("unfolds", 0.0)
		if not _is_number(unfolds) or float(unfolds) < 0.0 or float(unfolds) > EventDefinition.LONGEST:
			return _shape_failure("event unfolds must be seconds within [0,%d]" % EventDefinition.LONGEST)
		definition.unfolds = float(unfolds)
		var result = registry.register_event_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_events_loaded")


func _load_places(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("places must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or ScenarioLayoutLoader.point_of(record.get("point")) == null:
			return _shape_failure("place record requires id and point [x, y]")
		var neighbours = _string_name_array(record.get("neighbours", []), "place neighbours")
		if not neighbours.ok: return neighbours
		var place = PlaceDefinition.new(
			DomainId.place(StringName(record["id"])), ScenarioLayoutLoader.point_of(record["point"]), neighbours.value
		)
		var overlooks = _string_name_array(record.get("overlooks", []), "place overlooks")
		if not overlooks.ok: return overlooks
		place.overlooks.assign(overlooks.value)
		var shelters = record.get("shelters", {})
		if not (shelters is Dictionary):
			return _shape_failure("place shelters must map what it keeps off to a share")
		for name in shelters:
			var share = shelters[name]
			if not (share is int or share is float) or float(share) < 0.0 or float(share) > 1.0:
				return _shape_failure("place %s shelters from %s by a share from 0 to 1" % [record["id"], name])
			if registry.composition == null or not (registry.composition.protections.has(StringName(name)) or registry.composition.weather_conditions.has(StringName(name))):
				return _shape_failure("place %s shelters from %s, which nothing names" % [record["id"], name])
			place.shelters[StringName(name)] = float(share)
		var result = registry.register_place_definition(place)
		if not result.ok: return result
	return MutationResult.success(&"content_places_loaded")


func _load_materials(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("materials must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id"):
			return _shape_failure("material record requires id")
		var adjustment_result = _parse_adjustment(record, registry)
		if not adjustment_result.ok: return adjustment_result
		var adjustment: MaterialAdjustment = adjustment_result.value
		if adjustment.has_inheritance_modifiers():
			return _shape_failure("material %s cannot inherit from another material" % String(record["id"]))
		var definition = MaterialDefinition.new(
			DomainId.material(StringName(record["id"])),
			adjustment.categories,
			_property_keyed(adjustment.base_properties),
			adjustment.capabilities,
			adjustment.perceivable
		)
		if record.has("traits"):
			if not adjustment.capabilities.is_empty():
				return _shape_failure("material %s has traits, so what it can do is derived: it lists no capabilities" % record["id"])
			definition.set_traits(StringName(record["family"]), record["traits"])
		var result = registry.register_material_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_materials_loaded")


func _load_entities(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("entities must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id"):
			return _shape_failure("entity record requires id")
		var adjustment_result = _parse_adjustment(record, registry)
		if not adjustment_result.ok: return adjustment_result
		var adjustment: MaterialAdjustment = adjustment_result.value
		var entity_id = DomainId.entity_type(StringName(record["id"]))
		var definition_result: MutationResult
		if record.has("parts"):
			definition_result = CompositionLoader.compose(entity_id, record, adjustment, registry)
		elif record.has("material"):
			var material = registry.get_material_definition(DomainId.material(StringName(record["material"])))
			if material == null:
				return MutationResult.failure(&"missing_material_definition", ["Missing material %s for %s" % [String(record["material"]), String(record["id"])]])
			definition_result = MaterialComposition.compose(entity_id, material, adjustment, registry)
		else:
			if adjustment.has_inheritance_modifiers():
				return _shape_failure("entity %s declares material adjustments without a material" % String(record["id"]))
			definition_result = MutationResult.success(&"entity_loaded", EntityDefinition.new(
				entity_id, adjustment.categories, _property_keyed(adjustment.base_properties), adjustment.capabilities, adjustment.perceivable
			))
		if not definition_result.ok: return definition_result
		if record.has("landmark") and not (record["landmark"] is bool):
			return _shape_failure("entity landmark must be a boolean")
		definition_result.value.landmark = record.get("landmark", false)
		if record.has("canonical") and not (record["canonical"] is bool and record.has("parts")):
			return _shape_failure("entity %s: canonical is true or false, and only for an object of parts" % record["id"])
		definition_result.value.canonical = record.get("canonical", false)
		var result = registry.register_entity_definition(definition_result.value)
		if not result.ok: return result
	return CompositionLoader.work_out_results(registry)


## Parses the own declaration shared by materials and entities. Tag lists are validated
## here; inheritance is applied later (materials at load, entities via MaterialComposition).
func _parse_adjustment(record: Dictionary, registry) -> MutationResult:
	var adjustment := MaterialAdjustment.new()
	var categories = _category_ids(record.get("categories", []))
	if not categories.ok: return categories
	adjustment.categories = categories.value
	categories = _category_ids(record.get("remove_categories", []))
	if not categories.ok: return categories
	adjustment.remove_categories = categories.value
	var replace_categories_result = _flag(record, "replace_categories")
	if not replace_categories_result.ok: return replace_categories_result
	adjustment.replace_categories = replace_categories_result.value
	var capabilities = _capability_ids(record.get("capabilities", []), registry)
	if not capabilities.ok: return capabilities
	adjustment.capabilities = capabilities.value
	capabilities = _capability_ids(record.get("remove_capabilities", []), registry)
	if not capabilities.ok: return capabilities
	adjustment.remove_capabilities = capabilities.value
	var replace_capabilities_result = _flag(record, "replace_capabilities")
	if not replace_capabilities_result.ok: return replace_capabilities_result
	adjustment.replace_capabilities = replace_capabilities_result.value
	var perceivable = _load_perceivable_tags(record.get("perceivable", []), registry)
	if not perceivable.ok: return perceivable
	adjustment.perceivable = perceivable.value
	perceivable = _load_perceivable_tags(record.get("remove_perceivable", []), registry)
	if not perceivable.ok: return perceivable
	adjustment.remove_perceivable = perceivable.value
	var replace_perceivable_result = _flag(record, "replace_perceivable")
	if not replace_perceivable_result.ok: return replace_perceivable_result
	adjustment.replace_perceivable = replace_perceivable_result.value
	var numbers = _named_values(record, "base_properties")
	if not numbers.ok: return numbers
	adjustment.base_properties = numbers.value
	numbers = _named_values(record, "add_properties")
	if not numbers.ok: return numbers
	adjustment.add_properties = numbers.value
	numbers = _named_values(record, "subtract_properties")
	if not numbers.ok: return numbers
	adjustment.subtract_properties = numbers.value
	return MutationResult.success(&"adjustment_parsed", adjustment)


func _category_ids(values) -> MutationResult:
	if not (values is Array): return _shape_failure("category list must be an Array")
	var result: Array = []
	for value in values: result.append(DomainId.category(StringName(value)))
	return MutationResult.success(&"categories_parsed", result)


func _capability_ids(values, registry) -> MutationResult:
	if not (values is Array): return _shape_failure("capability list must be an Array")
	var result: Array = []
	for value in values:
		if not registry.knows_capability(StringName(value)):
			return MutationResult.failure(&"unknown_capability", [String(value)])
		result.append(DomainId.capability(StringName(value)))
	return MutationResult.success(&"capabilities_parsed", result)


func _named_values(record: Dictionary, key: String) -> MutationResult:
	var values = record.get(key, {})
	if not (values is Dictionary): return _shape_failure("%s must be a Dictionary" % key)
	return MutationResult.success(&"named_values_parsed", values.duplicate())


func _flag(record: Dictionary, key: String) -> MutationResult:
	var value = record.get(key, false)
	if not (value is bool): return _shape_failure("%s must be a boolean" % key)
	return MutationResult.success(&"flag_parsed", value)


func _property_keyed(named: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for property_name in named.keys():
		result[DomainId.property(StringName(property_name)).key()] = named[property_name]
	return result


func _load_perceivable_tags(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("perceivable must be an Array")
	var tags: Array = []
	for record in records:
		if not (record is Dictionary) or not record.has("how"):
			return _shape_failure("perceivable tag requires how")
		if record.has("capability") == record.has("property"):
			return _shape_failure("perceivable tag requires exactly one of capability or property")
		var route := StringName(record["how"])
		if not PerceivableTag.ROUTES.has(route):
			return MutationResult.failure(&"unknown_perception_route", [String(record["how"])])
		if record.has("capability"):
			if not registry.knows_capability(StringName(record["capability"])):
				return MutationResult.failure(&"unknown_capability", [String(record["capability"])])
			tags.append(PerceivableTag.new(DomainId.capability(StringName(record["capability"])), route))
		else:
			tags.append(PerceivableTag.new(DomainId.property(StringName(record["property"])), route))
	return MutationResult.success(&"perceivable_tags_loaded", tags)


func _load_assemblies(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("assemblies must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id"): return _shape_failure("assembly record requires id")
		for key in record:
			if not ASSEMBLY_KEYS.has(String(key)):
				return _shape_failure("assembly has unknown field %s" % String(key))
		if record.has("host") and not _is_name(record["host"]):
			return _shape_failure("assembly host must be a non-empty string")
		var raw_slots = record.get("slots", [])
		if not (raw_slots is Array): return _shape_failure("assembly slots must be an Array")
		var slots: Array = []
		for slot_record in raw_slots:
			if not (slot_record is Dictionary) or not slot_record.has("id") or not slot_record.has("role") or not slot_record.has("accepted_component"):
				return _shape_failure("assembly slot requires id, role and accepted_component")
			for key in slot_record:
				if not SLOT_KEYS.has(String(key)):
					return _shape_failure("assembly slot has unknown field %s" % String(key))
			var predicate_result = _parse_predicate(slot_record["accepted_component"])
			if not predicate_result.ok: return predicate_result
			var optional := bool(slot_record.get("optional", false))
			var slot = AssemblySlotDefinition.new(
				DomainId.assembly_slot(StringName(slot_record["id"])),
				DomainId.assembly_role(StringName(slot_record["role"])),
				predicate_result.value,
				int(slot_record.get("min_count", 0 if optional else 1)),
				int(slot_record.get("max_count", 1)),
				optional
			)
			var provides_result = _load_provides(slot_record, slot, record.has("host"), registry)
			if not provides_result.ok: return provides_result
			slots.append(slot)
		var definition = AssemblyDefinition.new(
			DomainId.assembly_definition(StringName(record["id"])), slots,
			DomainId.entity_type(StringName(record["host"])) if record.has("host") else null
		)
		var site_result = _load_site_rules(record, definition)
		if not site_result.ok: return site_result
		for index in range(slots.size()):
			var install_result = _load_slot_install(record["slots"][index], slots[index], definition)
			if not install_result.ok: return install_result
		var result = registry.register_assembly_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_assemblies_loaded")


## A site that keeps its host, and the install act the loader generates for it.
func _load_site_rules(record: Dictionary, assembly) -> MutationResult:
	var keeps = _flag(record, "keeps_host")
	if not keeps.ok: return keeps
	assembly.keeps_host = keeps.value
	if assembly.keeps_host and (assembly.host == null or assembly.slots.any(func(slot): return slot.max_count != 1)):
		return _shape_failure("keeps_host requires a host and single-part slots")
	if record.has("functions"):
		var problem: String = SiteFunctions.problem(record["functions"])
		if problem != "" or not assembly.keeps_host:
			return _shape_failure("functions belong to a site that keeps its host" if problem == "" else problem)
		for name in record["functions"]:
			var numbers := {}
			for key in record["functions"][name]:
				numbers[StringName(key)] = float(record["functions"][name][key])
			assembly.functions[StringName(name)] = numbers
	if not record.has("install"):
		return MutationResult.success(&"site_rules_loaded")
	var install = record["install"]
	if not assembly.keeps_host or not (install is Dictionary) or not install.has_all(["found", "add", "fitted", "failed"]) \
			or install.keys().any(func(key): return not INSTALL_KEYS.has(String(key))):
		return _shape_failure("install requires keeps_host and found, add, fitted, failed[, duration, commit_fraction]")
	var duration = install.get("duration", 1.0)
	var commit_fraction = install.get("commit_fraction", 0.5)
	if not ["found", "add", "fitted", "failed"].all(func(key): return _is_name(install[key])) \
			or not _is_number(duration) or float(duration) <= 0.0 \
			or not _is_number(commit_fraction) or float(commit_fraction) < 0.0 or float(commit_fraction) > 1.0:
		return _shape_failure("install names two actions and two events, with a positive duration")
	assembly.install = {
		"found": StringName(install["found"]), "add": StringName(install["add"]),
		"fitted": StringName(install["fitted"]), "failed": StringName(install["failed"]),
		"duration": float(duration), "commit_fraction": float(commit_fraction),
	}
	return MutationResult.success(&"site_rules_loaded")


## A slot's own install actions, so what stands or falls in it is learned apart
## from the other kinds of slot.
func _load_slot_install(record: Dictionary, slot, assembly) -> MutationResult:
	if not record.has("install"):
		return MutationResult.success(&"slot_install_loaded")
	var install = record["install"]
	if assembly.install.is_empty() or not (install is Dictionary) or install.size() != 2 \
			or not ["found", "add"].all(func(key): return _is_name(install.get(key))):
		return _shape_failure("a slot install names found and add, on an assembly with install")
	slot.install_actions = {"found": StringName(install["found"]), "add": StringName(install["add"])}
	return MutationResult.success(&"slot_install_loaded")


## What a part must be to stay up: what its slot accepts, and not already worn past
## the point where its binding gives way. So a worn part is a visible failure.
func _stays(registry, slot):
	var all: Array = [slot.accepted_component_predicate]
	for failure in registry.relation_failure_definitions():
		if failure.relation_type.value != AssemblyDefinition.BINDING_RELATION \
				or (failure.qualifier != null and not (failure.qualifier is DomainId and slot.id.equals(failure.qualifier))):
			continue
		var compare: int = RequirementPredicate.CompareOp.LTE if failure.compare == RelationFailureDefinition.Compare.LTE \
				else RequirementPredicate.CompareOp.GTE
		all.append(RequirementPredicate.negate(RequirementPredicate.property_compare(
			&"component", failure.monitored_property, compare, failure.threshold)))
	return all[0] if all.size() == 1 else RequirementPredicate.all_of(all)


## Per slot of a site: one resolution that founds it with its first part and one that
## adds to it. Each has two ordered outcomes, it fits and attaches or it visibly does
## not stay up, so a wrong part is a perceived failure and never a silent refusal.
func _generate_install_resolutions(registry) -> MutationResult:
	var taught_about := {}  # install action id -> kind of slot
	for assembly in registry.assembly_definitions():
		if assembly.install.is_empty():
			continue
		var install: Dictionary = assembly.install
		for form in ["found", "add"]:
			var roles: Array[StringName] = [&"actor", &"component"]
			if form == "add":
				roles.append(&"target")
			for slot in assembly.slots:
				var action_id = DomainId.action(slot.install_actions.get(form, install[form]))
				var action = registry.get_action_definition(action_id)
				if action == null or action.roles.size() != roles.size() or not roles.all(func(role): return action.roles.has(role)):
					return _shape_failure("install %s needs an action with the roles %s" % [form, ", ".join(roles)])
				# What stands or falls is remembered per action.
				if taught_about.get(action_id.value, slot.semantic_role.value) != slot.semantic_role.value:
					return _shape_failure("kinds of slot need their own install actions: %s" % action_id.value)
				taught_about[action_id.value] = slot.semantic_role.value
				var effect = ActionEffect.assemble(assembly.id, &"component", {slot.id.value: [&"component"]}) if form == "found" \
						else ActionEffect.new(
							ActionEffect.Kind.CREATE_RELATION, &"component",
							DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), slot.id, &"target")
				var definition = ActionResolutionDefinition.with_outcomes(
					action_id, install["duration"], install["commit_fraction"], [
						ActionOutcomeDefinition.new(&"fitted", [effect],
							DomainId.event_definition(install["fitted"]), _stays(registry, slot)),
						ActionOutcomeDefinition.new(&"failed", [], DomainId.event_definition(install["failed"])),
					], StringName("install/%s/%s/%s" % [assembly.id.value, slot.id.value, form])
				)
				definition.installs_slot = slot.id
				var result = registry.register_action_resolution_definition(definition)
				if not result.ok: return result
	return MutationResult.success(&"install_resolutions_generated")


## What a slot lends the whole, and where presentation attaches the part.
func _load_provides(record: Dictionary, slot, hosted: bool, registry) -> MutationResult:
	if record.has("socket"):
		if not _is_name(record["socket"]) or not String(record["socket"]).begins_with("SOCKET_") or slot.max_count != 1:
			return _shape_failure("socket must be a SOCKET_ name on a single-part slot")
		slot.socket = StringName(record["socket"])
	if not record.has("provides"):
		return MutationResult.success(&"slot_provides_loaded")
	var provides = record["provides"]
	if not hosted or not (provides is Dictionary) or provides.keys().any(func(key): return not ["capabilities", "properties"].has(String(key))):
		return _shape_failure("provides requires a hosted assembly and only capabilities and properties")
	var capabilities = _capability_ids(provides.get("capabilities", []), registry)
	if not capabilities.ok: return capabilities
	slot.provided_capabilities = capabilities.value
	var properties = _string_name_array(provides.get("properties", []), "provided properties")
	if not properties.ok: return properties
	slot.provided_properties = properties.value.map(func(name): return DomainId.property(name))
	return MutationResult.success(&"slot_provides_loaded")


func _load_property_derivations(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("property_derivations must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("inputs") or not record.has("output") or not record.has("policy"):
			return _shape_failure("property derivation requires id, inputs, output and policy")
		if not (record["inputs"] is Array): return _shape_failure("property derivation inputs must be an Array")
		var inputs: Array = []
		for input_record in record["inputs"]:
			var input_result = _parse_property_input(input_record)
			if not input_result.ok: return input_result
			var optional_result = _flag(input_record, "optional")
			if not optional_result.ok: return optional_result
			inputs.append(input_result.value.as_optional() if optional_result.value else input_result.value)
		var result = registry.register_property_derivation_definition(PropertyDerivationDefinition.new(
			StringName(record["id"]), inputs, DomainId.property(StringName(record["output"])), StringName(record["policy"])
		))
		if not result.ok: return result
	return MutationResult.success(&"content_property_derivations_loaded")


func _load_dynamic_processes(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("dynamic_processes must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("target_property") or not record.has("rate"):
			return _shape_failure("dynamic process requires id, target_property and rate")
		var result = registry.register_dynamic_process_definition(DynamicProcessDefinition.new(
			StringName(record["id"]),
			DomainId.property(StringName(record["target_property"])),
			float(record["rate"]),
			float(record.get("lower_bound", 0.0)),
			float(record.get("upper_bound", 1.0))
		))
		if not result.ok: return result
	return MutationResult.success(&"content_dynamic_processes_loaded")


func _load_protection_rules(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("protection_rules must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("exposure_kind") or not record.has("relation") or not record.has("coverage_property") or not record.has("strength_property"):
			return _shape_failure("protection rule requires id, exposure_kind, relation, coverage_property and strength_property")
		var result = registry.register_protection_rule_definition(ProtectionRuleDefinition.new(
			StringName(record["id"]),
			StringName(record["exposure_kind"]),
			DomainId.relation_type(StringName(record["relation"])),
			DomainId.property(StringName(record["coverage_property"])),
			DomainId.property(StringName(record["strength_property"]))
		))
		if not result.ok: return result
	return MutationResult.success(&"content_protection_rules_loaded")


func _load_weather(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("weather must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("min_duration") or not record.has("max_duration"):
			return _shape_failure("weather requires id, min_duration and max_duration")
		var conditions = record.get("conditions", {})
		if not (conditions is Dictionary): return _shape_failure("weather conditions must be a Dictionary")
		var result = registry.register_weather_definition(WeatherDefinition.new(
			StringName(record["id"]), float(record["min_duration"]), float(record["max_duration"]), conditions
		))
		if not result.ok: return result
	return MutationResult.success(&"content_weather_loaded")


func _load_weather_transitions(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("weather_transitions must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("from") or not record.has("to"):
			return _shape_failure("weather transition requires from and to")
		var event_type = null
		if record.has("event") and not String(record["event"]).is_empty():
			event_type = DomainId.event_definition(StringName(record["event"]))
		var result = registry.register_weather_transition_definition(WeatherTransitionDefinition.new(
			StringName(record["from"]), StringName(record["to"]), float(record.get("weight", 1.0)), event_type
		))
		if not result.ok: return result
	return MutationResult.success(&"content_weather_transitions_loaded")


func _load_environmental_responses(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("environmental_responses must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("condition") or not record.has("target_property") or not record.has("rate"):
			return _shape_failure("environmental response requires id, condition, target_property and rate")
		var required_capability = null
		if record.has("required_capability") and not String(record["required_capability"]).is_empty():
			required_capability = DomainId.capability(StringName(record["required_capability"]))
		var susceptibility_property = null
		if record.has("susceptibility_property") and not String(record["susceptibility_property"]).is_empty():
			susceptibility_property = DomainId.property(StringName(record["susceptibility_property"]))
		var target_result = _parse_environmental_response_target(record.get("target", {"kind": "self"}))
		if not target_result.ok: return target_result
		var result = registry.register_environmental_response_definition(EnvironmentalResponseDefinition.new(
			StringName(record["id"]),
			StringName(record["condition"]),
			DomainId.property(StringName(record["target_property"])),
			float(record["rate"]),
			float(record.get("lower_bound", 0.0)),
			float(record.get("upper_bound", 1.0)),
			StringName(record.get("exposure_kind", "")),
			required_capability,
			susceptibility_property,
			float(record.get("minimum_susceptibility", 0.0)),
			target_result.value
		))
		if not result.ok: return result
	return MutationResult.success(&"content_environmental_responses_loaded")


func _load_relation_failures(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("relation_failures must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("relation") or not record.has("monitored_property") or not record.has("threshold"):
			return _shape_failure("relation failure requires id, relation, monitored_property and threshold")
		var threshold_value = record["threshold"]
		if not (threshold_value is int or threshold_value is float) or not is_finite(float(threshold_value)):
			return _shape_failure("relation failure threshold must be a finite number")
		var compare = _relation_failure_compare(String(record.get("compare", "<=")))
		if compare < 0:
			return MutationResult.failure(&"unknown_relation_failure_compare", [String(record.get("compare"))])
		var qualifier_result = _parse_relation_qualifier(record.get("qualifier"))
		if not qualifier_result.ok: return qualifier_result
		var result = registry.register_relation_failure_definition(RelationFailureDefinition.new(
			StringName(record["id"]),
			DomainId.relation_type(StringName(record["relation"])),
			DomainId.property(StringName(record["monitored_property"])),
			float(threshold_value),
			compare,
			qualifier_result.value
		))
		if not result.ok: return result
	return MutationResult.success(&"content_relation_failures_loaded")


## Renewal rules. Unknown fields are rejected so a misspelt trigger cannot silently
## leave a rule unconditional. References are checked when the registry is sealed.
func _load_renewals(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("renewals must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(["id", "capacity_property", "progress_property", "seconds_empty_to_full"]):
			return _shape_failure("renewal requires id, capacity_property, progress_property and seconds_empty_to_full")
		for key in record:
			if not RENEWAL_KEYS.has(String(key)):
				return _shape_failure("renewal has unknown field %s" % String(key))
		for key in ["id", "capacity_property", "progress_property", "required_capability", "cycle_property"]:
			if record.has(key) and not _is_name(record[key]):
				return _shape_failure("renewal %s must be a non-empty string" % key)
		var seconds = record["seconds_empty_to_full"]
		var threshold = record.get("scarcity_threshold", 0.25)
		var boost = record.get("max_multiplier", 1.0)
		var chance = record.get("chance", 1.0)
		if not _is_number(seconds) or float(seconds) <= 0.0:
			return _shape_failure("renewal seconds_empty_to_full must be positive")
		if not _is_number(threshold) or float(threshold) <= 0.0 or float(threshold) > 1.0:
			return _shape_failure("renewal scarcity_threshold must be within (0,1]")
		if not _is_number(boost) or float(boost) < 1.0:
			return _shape_failure("renewal max_multiplier must be at least 1")
		if not _is_number(chance) or float(chance) <= 0.0 or float(chance) > 1.0:
			return _shape_failure("renewal chance must be within (0,1]")
		if float(chance) < 1.0 and not record.has("cycle_property"):
			return _shape_failure("renewal with chance requires cycle_property")
		var required_capability = null
		if record.has("required_capability"):
			if not registry.knows_capability(StringName(record["required_capability"])):
				return MutationResult.failure(&"unknown_capability", [String(record["required_capability"])])
			required_capability = DomainId.capability(StringName(record["required_capability"]))
		var conditions_result = _parse_renewal_conditions(record.get("conditions", []))
		if not conditions_result.ok: return conditions_result
		var requirement = null
		if record.has("requirement"):
			var predicate_result = _parse_renewal_predicate(record["requirement"], registry)
			if not predicate_result.ok: return predicate_result
			requirement = predicate_result.value
		var partner_relation = null
		var partner_requirement = null
		if record.has("partner"):
			var partner = record["partner"]
			if not (partner is Dictionary) or partner.size() != 2 or not _is_name(partner.get("relation")) or not partner.has("requirement"):
				return _shape_failure("renewal partner requires exactly relation and requirement")
			var predicate_result = _parse_renewal_predicate(partner["requirement"], registry)
			if not predicate_result.ok: return predicate_result
			partner_relation = DomainId.relation_type(StringName(partner["relation"]))
			partner_requirement = predicate_result.value
		var cycle_property = null
		if record.has("cycle_property"):
			cycle_property = DomainId.property(StringName(record["cycle_property"]))
		var result = registry.register_quantity_replenishment_definition(QuantityReplenishmentDefinition.new(
			StringName(record["id"]),
			DomainId.property(StringName(record["capacity_property"])),
			DomainId.property(StringName(record["progress_property"])),
			float(seconds), float(threshold), float(boost),
			required_capability, conditions_result.value, requirement,
			partner_relation, partner_requirement, float(chance), cycle_property
		))
		if not result.ok: return result
	return MutationResult.success(&"content_renewals_loaded")


## Transfer policies (DOMAIN_MODEL.md §12). Unknown fields are rejected; missing
## policies for what content writes are found when the registry is sealed.
func _load_transformations(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("transformations must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(["id", "source", "trigger", "result", "quantity"]):
			return _shape_failure("transformation requires id, source, trigger, result and quantity")
		for key in record:
			if not TRANSFORMATION_KEYS.has(String(key)):
				return _shape_failure("transformation has unknown field %s" % String(key))
		for key in ["id", "source", "trigger", "result"]:
			if not _is_name(record[key]):
				return _shape_failure("transformation %s must be a non-empty string" % key)
		var quantity = _parse_transfer_policy(record["quantity"])
		if not quantity.ok: return quantity
		var relations = record.get("relations", {})
		if not (relations is Dictionary):
			return _shape_failure("transformation relations must be a Dictionary")
		var property_policies = _parse_property_policies(record.get("properties", {}))
		if not property_policies.ok: return property_policies
		var by_products = _parse_by_products(record.get("by_products", []))
		if not by_products.ok: return by_products
		var relation_policies: Dictionary = {}
		for relation_name in relations:
			var index: int = ["keep", "remove"].find(str(relations[relation_name]))
			if index < 0:
				return MutationResult.failure(&"unknown_relation_policy", [str(relations[relation_name])])
			relation_policies[DomainId.relation_type(StringName(relation_name)).key()] = index
		var requirement = null
		if record.has("requirement"):
			var predicate_result = _parse_renewal_predicate(record["requirement"], registry)
			if not predicate_result.ok: return predicate_result
			requirement = predicate_result.value
		var result = registry.register_transformation_definition(TransformationDefinition.new(
			StringName(record["id"]), DomainId.entity_type(StringName(record["source"])), StringName(record["trigger"]),
			DomainId.entity_type(StringName(record["result"])), property_policies.value, quantity.value, relation_policies, requirement, by_products.value
		))
		if not result.ok: return result
	return MutationResult.success(&"content_transformations_loaded")


func _parse_property_policies(record) -> MutationResult:
	if not (record is Dictionary):
		return _shape_failure("transformation properties must be a Dictionary")
	var policies: Dictionary = {}
	for property_name in record:
		var policy = _parse_transfer_policy(record[property_name])
		if not policy.ok: return policy
		policies[DomainId.property(StringName(property_name)).key()] = policy.value
	return MutationResult.success(&"property_policies_parsed", policies)


## Only a by-product's quantity may be "remainder", and only one may take it.
func _parse_by_products(records) -> MutationResult:
	if not (records is Array): return _shape_failure("by_products must be an Array")
	var by_products: Array = []
	var remainders := 0
	for record in records:
		if not (record is Dictionary) or not _is_name(record.get("result")) or not record.has("quantity"):
			return _shape_failure("by-product requires result and quantity")
		for key in record:
			if not BY_PRODUCT_KEYS.has(String(key)):
				return _shape_failure("by-product has unknown field %s" % String(key))
		var quantity: MutationResult
		if str(record["quantity"]) == "remainder":
			remainders += 1
			quantity = MutationResult.success(&"policy_parsed", {"policy": TransformationDefinition.Policy.REMAINDER, "factor": 1.0})
		else:
			quantity = _parse_transfer_policy(record["quantity"])
		if not quantity.ok: return quantity
		var properties = _parse_property_policies(record.get("properties", {}))
		if not properties.ok: return properties
		by_products.append({
			"result_type": DomainId.entity_type(StringName(record["result"])),
			"property_policies": properties.value,
			"quantity_policy": quantity.value,
		})
	if remainders > 1:
		return _shape_failure("only one by-product can take the remainder")
	return MutationResult.success(&"by_products_parsed", by_products)


## Seeded growth. A rule without both population caps is rejected.
func _load_growth(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("growth must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(["id", "product", "required_capability", "progress_property", "seconds_per_attempt", "relation", "max_per_host", "max_per_place"]):
			return _shape_failure("growth requires id, product, required_capability, progress_property, seconds_per_attempt, relation, max_per_host and max_per_place")
		for key in record:
			if not GROWTH_KEYS.has(String(key)):
				return _shape_failure("growth has unknown field %s" % String(key))
		for key in ["id", "product", "required_capability", "progress_property", "relation", "cycle_property"]:
			if record.has(key) and not _is_name(record[key]):
				return _shape_failure("growth %s must be a non-empty string" % key)
		var seconds = record["seconds_per_attempt"]
		if not _is_number(seconds) or float(seconds) <= 0.0:
			return _shape_failure("growth seconds_per_attempt must be positive")
		for key in ["max_per_host", "max_per_place"]:
			var cap = record[key]
			if not _is_number(cap) or float(cap) != floorf(float(cap)) or float(cap) < 1.0 or float(cap) > GrowthDefinition.MAX_CAP:
				return _shape_failure("growth %s must be a whole number within [1,%d]" % [key, GrowthDefinition.MAX_CAP])
		var chance = record.get("chance", 1.0)
		if not _is_number(chance) or float(chance) <= 0.0 or float(chance) > 1.0:
			return _shape_failure("growth chance must be within (0,1]")
		if float(chance) < 1.0 and not record.has("cycle_property"):
			return _shape_failure("growth with chance requires cycle_property")
		if not registry.knows_capability(StringName(record["required_capability"])):
			return MutationResult.failure(&"unknown_capability", [String(record["required_capability"])])
		var conditions_result = _parse_renewal_conditions(record.get("conditions", []))
		if not conditions_result.ok: return conditions_result
		var requirement = null
		if record.has("requirement"):
			var predicate_result = _parse_renewal_predicate(record["requirement"], registry)
			if not predicate_result.ok: return predicate_result
			requirement = predicate_result.value
		var cycle_property = null
		if record.has("cycle_property"):
			cycle_property = DomainId.property(StringName(record["cycle_property"]))
		var falls = record.get("falls")
		if falls != null and (not (falls is Dictionary) or falls.keys().any(func(key): return not ["event", "within", "hangs"].has(String(key))) \
				or not _is_name(falls.get("event")) or not _positive(falls.get("within")) \
				or not _is_number(falls.get("hangs", 0)) or float(falls.get("hangs", 0)) < 0.0 or float(falls.get("hangs", 0)) > GrowthDefinition.MAX_CAP \
				or registry.get_event_definition(DomainId.event_definition(StringName(falls["event"]))) == null):
			return _shape_failure("growth falls takes a known event, the metres within which it lands and how many hang first")
		var definition = GrowthDefinition.new(
			StringName(record["id"]), DomainId.entity_type(StringName(record["product"])),
			DomainId.capability(StringName(record["required_capability"])),
			DomainId.property(StringName(record["progress_property"])), float(seconds),
			DomainId.relation_type(StringName(record["relation"])), int(record["max_per_host"]), int(record["max_per_place"]),
			conditions_result.value, requirement, float(chance), cycle_property
		)
		if falls != null:
			definition.falls = {"event": StringName(falls["event"]), "within": float(falls["within"]), "hangs": int(falls.get("hangs", 0))}
		var result = registry.register_growth_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_growth_loaded")


## "copy", "reset", "drop" or {"scale": factor within [0,1]}.
func _parse_transfer_policy(record) -> MutationResult:
	if record is Dictionary:
		var factor = record.get("scale")
		if record.size() != 1 or not _is_number(factor) or float(factor) < 0.0 or float(factor) > 1.0:
			return _shape_failure("scale policy requires a factor within [0,1]")
		return MutationResult.success(&"policy_parsed", {"policy": TransformationDefinition.Policy.SCALE, "factor": float(factor)})
	var policies := {
		"copy": TransformationDefinition.Policy.COPY,
		"reset": TransformationDefinition.Policy.RESET,
		"drop": TransformationDefinition.Policy.DROP,
	}
	if not policies.has(str(record)):
		return MutationResult.failure(&"unknown_transfer_policy", [str(record)])
	return MutationResult.success(&"policy_parsed", {"policy": policies[str(record)], "factor": 1.0})


func _parse_renewal_conditions(records) -> MutationResult:
	if not (records is Array): return _shape_failure("renewal conditions must be an Array")
	var conditions: Array = []
	for record in records:
		if not (record is Dictionary) or record.size() != 3 or not _is_name(record.get("condition")):
			return _shape_failure("renewal condition requires exactly condition, without and with")
		for key in ["without", "with"]:
			if not _is_number(record.get(key)) or float(record[key]) < 0.0:
				return _shape_failure("renewal condition %s must be a non-negative number" % key)
		conditions.append(RenewalCondition.new(StringName(record["condition"]), float(record["without"]), float(record["with"])))
	return MutationResult.success(&"renewal_conditions_parsed", conditions)


func _parse_renewal_predicate(record, registry) -> MutationResult:
	var unknown := _unknown_capability_in(record, registry)
	if unknown != "":
		return MutationResult.failure(&"unknown_capability", [unknown])
	return _parse_predicate(record)


func _unknown_capability_in(record, registry) -> String:
	if not (record is Dictionary):
		return ""
	if record.has("capability") and not registry.knows_capability(StringName(str(record["capability"]))):
		return str(record["capability"])
	var children = record.get("children", [])
	var nested: Array = (children if children is Array else []) + [record.get("child")]
	for child in nested:
		var unknown := _unknown_capability_in(child, registry)
		if unknown != "":
			return unknown
	return ""


func _is_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value))


func _is_name(value: Variant) -> bool:
	return (value is String or value is StringName) and not String(value).is_empty()


func _load_needs(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("needs must be an Array")
	for record in records:
		var definition = NeedDefinition.from_record(record)
		if definition == null:
			return _shape_failure("need requires id, a known need kind and a finite rate_per_second")
		var result = registry.register_need_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_needs_loaded")


func _load_exposures(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("exposures must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(EXPOSURE_KEYS) \
				or record.keys().any(func(key): return not EXPOSURE_KEYS.has(String(key)) and not ["recover_per_second", "cover"].has(String(key))) \
				or (record.has("recover_per_second") and not _positive(record["recover_per_second"])) \
				or not ["need", "condition", "unless_capability"].all(func(key): return _is_name(record[key])) \
				or not _positive(record["per_second"]):
			return _shape_failure("exposure requires need, condition, a positive per_second and unless_capability[, a positive recover_per_second]")
		var cover = record.get("cover", {})
		if record.has("cover") and not (cover is Dictionary and cover.size() == 6
				and ["property", "held_capability", "held_action"].all(func(key): return cover.has(key) and _is_name(cover[key]))
				and ["metres", "urge", "held_share"].all(func(key): return cover.has(key) and _positive(cover[key]))
				and float(cover["urge"]) <= 1.0 and float(cover["held_share"]) <= 1.0):
			return _shape_failure("exposure cover requires property, metres, urge, held_capability, held_share and held_action")
		var definition = NeedExposureDefinition.new(
			StringName(record["need"]), StringName(record["condition"]), float(record["per_second"]),
			StringName(record["unless_capability"]), float(record.get("recover_per_second", 0.0))
		)
		definition.cover = {} if cover.is_empty() else {
			"property": StringName(cover["property"]), "metres": float(cover["metres"]), "urge": float(cover["urge"]),
			"held_capability": StringName(cover["held_capability"]), "held_share": float(cover["held_share"]),
			"held_action": StringName(cover["held_action"]),
		}
		var result = registry.register_need_exposure_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_exposures_loaded")


func _load_projects(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("projects must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(["id", "outcome", "requires_known", "assembly", "stages"]) \
				or record.keys().any(func(key): return not PROJECT_KEYS.has(String(key))) \
				or not ["id", "outcome", "assembly"].all(func(key): return _is_name(record[key])) \
				or (record.has("serves") and not _is_name(record["serves"])):
			return _shape_failure("project requires id, outcome, requires_known, assembly and stages[, serves]")
		if not SiteProjectDefinition.OUTCOMES.has(StringName(record["outcome"])):
			return _shape_failure("project outcome must be one of %s" % ", ".join(SiteProjectDefinition.OUTCOMES))
		var known = record["requires_known"]
		if not (known is Array) or known.is_empty() or not known.all(func(item):
				return item is Dictionary and item.size() == 2 and _is_name(item.get("action")) and _is_name(item.get("event"))):
			return _shape_failure("project requires_known lists {action, event}")
		var stages = record["stages"]
		if not (stages is Array) or stages.is_empty() or not stages.all(func(stage):
				return stage is Array and not stage.is_empty() and stage.all(func(name): return _is_name(name))):
			return _shape_failure("project stages list slot ids")
		var result = registry.register_site_project_definition(SiteProjectDefinition.new(
			DomainId.new(DomainId.Kind.PROJECT_DEFINITION, StringName(record["id"])), StringName(record["outcome"]),
			StringName(record.get("serves", "")), DomainId.assembly_definition(StringName(record["assembly"])),
			known.map(func(item): return {"action": StringName(item["action"]), "event": StringName(item["event"])}),
			stages.map(func(stage): return stage.map(func(name): return DomainId.assembly_slot(StringName(name))))
		))
		if not result.ok: return result
	return MutationResult.success(&"content_projects_loaded")


## A relief removes either an authored amount or the value of a property of one
## participant, and only for the outcome that raised the named event.
func _load_need_reliefs(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("need_reliefs must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("need") or not record.has("action") or not record.has("event"):
			return _shape_failure("need relief requires need, action and event")
		if ["amount", "property", "per_second"].filter(func(key): return record.has(key)).size() != 1:
			return _shape_failure("need relief requires exactly one of amount, property or per_second")
		var delta := -1.0
		var property_id = null
		if record.has("property"):
			property_id = DomainId.property(StringName(record["property"]))
		elif record.has("per_second"):
			var lasting: Array = registry.action_resolution_definitions().filter(
				func(resolution): return resolution.action_id.value == StringName(record["action"]))
			if not _positive(record["per_second"]) or lasting.size() != 1:
				return _shape_failure("need relief per_second must be positive, for an act with one resolution")
			delta = -minf(1.0, float(record["per_second"]) * lasting[0].duration)
		else:
			var amount = record["amount"]
			if not (amount is int or amount is float) or not (float(amount) > 0.0 and float(amount) <= 1.0):
				return _shape_failure("need relief amount must be within (0,1]")
			delta = -float(amount)
		var definition = DriveConsequenceDefinition.new(
			DomainId.action(StringName(record["action"])), StringName(record["need"]), delta,
			DomainId.event_definition(StringName(record["event"])), property_id,
			StringName(record.get("role", "target"))
		)
		definition.per_second = float(record.get("per_second", 0.0))
		var where_present = _flag(record, "where_present")
		if not where_present.ok: return where_present
		definition.where_present = where_present.value
		var result = registry.register_need_relief_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_need_reliefs_loaded")


func _load_emotions(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("emotions must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(["id", "fade_seconds", "appraisals", "responses"]):
			return _shape_failure("emotion requires id, fade_seconds, appraisals and responses")
		for key in record:
			if not EMOTION_KEYS.has(key):
				return _shape_failure("unknown emotion key: %s" % key)
		if not _positive(record["fade_seconds"]):
			return _shape_failure("emotion %s must fade over a positive time" % record["id"])
		if not (record["appraisals"] is Array) or not (record["responses"] is Array):
			return _shape_failure("emotion appraisals and responses must be Arrays")
		var appraisals: Dictionary = {}
		for appraisal in record["appraisals"]:
			if not (appraisal is Dictionary) or not EmotionDefinition.APPRAISALS.has(StringName(appraisal.get("appraisal", ""))):
				return MutationResult.failure(&"unknown_appraisal", [str(appraisal)])
			var name := StringName(appraisal["appraisal"])
			var intensity = appraisal.get("intensity")
			if not _positive(intensity) or float(intensity) > 1.0:
				return _shape_failure("appraisal intensity must be within (0,1]")
			var events = _string_name_array(appraisal.get("events", []), "appraisal events")
			if not events.ok: return events
			if EmotionDefinition.EVENT_APPRAISALS.has(name) == events.value.is_empty():
				return _shape_failure("%s %s events" % [name, "requires" if events.value.is_empty() else "takes no"])
			var after = appraisal.get("after", 1)
			if not _positive(after) or int(after) < 1:
				return _shape_failure("appraisal after must be at least 1")
			appraisals[name] = {"intensity": float(intensity), "events": events.value, "after": int(after)}
		var responses: Dictionary = {}
		var limits: Dictionary = {}
		for response in record["responses"]:
			if not (response is Dictionary) or not EmotionDefinition.RESPONSES.has(StringName(response.get("response", ""))):
				return MutationResult.failure(&"unknown_emotion_response", [str(response)])
			var from = response.get("from")
			if not _positive(from) or float(from) > 1.0:
				return _shape_failure("response threshold must be within (0,1]")
			responses[StringName(response["response"])] = float(from)
			if response.has("until"):
				if not _positive(response["until"]) or float(response["until"]) <= float(from):
					return _shape_failure("response until must be above from")
				limits[StringName(response["response"])] = float(response["until"])
		var shift = record.get("reach_shift", 0.0)
		if not (shift is int or shift is float) or float(shift) < 0.0 or float(shift) > 0.15:
			return _shape_failure("reach_shift must be within [0,0.15]")
		var suspected = appraisals.get(EmotionDefinition.SUSPECTED)
		if suspected != null and EmotionDefinition.EVENT_APPRAISALS.any(func(name):
				return appraisals.has(name) and suspected["intensity"] >= appraisals[name]["intensity"]):
			return _shape_failure("%s must be weaker than what is seen" % EmotionDefinition.SUSPECTED)
		var definition = EmotionDefinition.new(
			StringName(record["id"]), float(record["fade_seconds"]), appraisals, responses, float(shift), limits
		)
		if record.has("mild"):
			var mild = record["mild"]
			if not (mild is Dictionary) or mild.size() != 2 or not _positive(mild.get("below")) or not (mild.get("shows") is String) \
					or not records.any(func(other): return other is Dictionary and other.get("id") == mild["shows"]):
				return _shape_failure("emotion %s is mild below a strength and then shows as another emotion" % record["id"])
			definition.mild_below = float(mild["below"])
			definition.mild_shows = StringName(mild["shows"])
		var result = registry.register_emotion_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_emotions_loaded")


func _load_weakenings(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("weakenings must be an Array")
	for record in records:
		var definition = null
		var recovery = null
		if record is Dictionary and record.has("recovery_per_second"):
			recovery = record["recovery_per_second"]
			if not _positive(recovery):
				return _shape_failure("weakening recovery_per_second must be positive")
			record = record.duplicate()
			record.erase("recovery_per_second")
		if record is Dictionary and record.size() == 3 and record.has_all(["action", "event", "amount"]):
			if not _positive(record["amount"]) or float(record["amount"]) >= 1.0:
				return _shape_failure("weakening amount must be within (0,1)")
			definition = WeakeningDefinition.from_outcome(StringName(record["action"]), StringName(record["event"]), float(record["amount"]))
		elif record is Dictionary and record.size() == 3 and record.has_all(["need", "at", "per_second"]):
			if not _positive(record["at"]) or float(record["at"]) > 1.0 or not _positive(record["per_second"]):
				return _shape_failure("need weakening requires a level within (0,1] and a positive rate")
			definition = WeakeningDefinition.from_need(StringName(record["need"]), float(record["at"]), float(record["per_second"]))
		else:
			return _shape_failure("weakening requires action, event and amount, or need, at and per_second")
		if recovery != null:
			definition.recovery_per_second = float(recovery)
		var result = registry.register_weakening_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_weakenings_loaded")


func _positive(value) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) > 0.0


func _load_actors(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("actors must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(["id", "default_mode", "acts"]) or not (record["acts"] is Array):
			return _shape_failure("actor requires id, default_mode and acts")
		var acts: Array = []
		for act in record["acts"]:
			if not (act is Dictionary) or not act.has_all(["id", "resolution", "every"]) or not (act.has("wants") or act.has("drawn_by")) \
					or act.keys().any(func(key): return not ["id", "resolution", "wants", "every", "carry_to", "takes_attached", "drawn_by", "least_smell", "but_not", "unseen_within", "hides"].has(String(key))):
				return _shape_failure("actor act requires id, resolution, every, wants or drawn_by, and optionally carry_to, takes_attached, least_smell, but_not, unseen_within, hides")
			if act["id"] == String(ActorActDefinition.FLEEING):
				return _shape_failure("actor act cannot be called %s" % act["id"])
			var wants = _string_name_array(act.get("wants", []), "actor act wants")
			if not wants.ok: return wants
			var drawn = _string_name_array(act.get("drawn_by", []), "actor act drawn_by")
			if not drawn.ok: return drawn
			for name in drawn.value:
				if registry.composition == null or registry.composition.quality(name) == null:
					return _shape_failure("actor act %s: unknown quality %s" % [act["id"], name])
			var least = act.get("least_smell", 0.0)
			if not (least is int or least is float) or float(least) < 0.0 or float(least) > 1.0 or (act.has("least_smell") and drawn.value.is_empty()):
				return _shape_failure("actor act least_smell goes from 0 to 1, with drawn_by")
			if (wants.value.is_empty() and drawn.value.is_empty()) or wants.value.any(func(tag): return not registry.knows_capability(tag)):
				return _shape_failure("actor act wants known capabilities: %s" % String(act["id"]))
			if not (act["every"] is int or act["every"] is float) or not (float(act["every"]) > 0.0 and is_finite(float(act["every"]))):
				return _shape_failure("actor act every must be a positive number")
			var resolution_id := StringName(act["resolution"])
			var resolution = registry.get_action_resolution_definition(resolution_id)
			var action = null if resolution == null else registry.get_action_definition(resolution.action_id)
			if action == null or action.roles.size() != 2 or not action.roles.has(&"actor") or not action.roles.has(&"target"):
				return MutationResult.failure(&"actor_act_resolution", ["An act needs a resolution with actor and target: %s" % resolution_id])
			var typed: Array[StringName] = []
			typed.assign(wants.value)
			var attached = _flag(act, "takes_attached")
			if not attached.ok: return attached
			acts.append(ActorActDefinition.new(StringName(act["id"]), resolution_id, typed, float(act["every"]), StringName(act.get("carry_to", "")), attached.value))
			acts.back().drawn_by.assign(drawn.value)
			acts.back().least_smell = float(least)
			var avoided = _string_name_array(act.get("but_not", []), "actor act but_not")
			if not avoided.ok: return avoided
			if avoided.value.any(func(tag): return not registry.knows_capability(tag)):
				return _shape_failure("actor act but_not names known capabilities: %s" % String(act["id"]))
			acts.back().but_not.assign(avoided.value)
			if act.has("unseen_within") and not _positive(act["unseen_within"]):
				return _shape_failure("actor act unseen_within must be a positive number")
			acts.back().unseen_within = float(act.get("unseen_within", 0.0))
			if act.has("hides"):
				var leaving = registry.get_action_resolution_definition(StringName(act["hides"]))
				var left = null if leaving == null else registry.get_action_definition(leaving.action_id)
				if left == null or left.roles.size() != 2 or not left.roles.has(&"actor") or not left.roles.has(&"target"):
					return MutationResult.failure(&"actor_act_resolution", ["Hiding needs a resolution with actor and target: %s" % act["hides"]])
				acts.back().hides = StringName(act["hides"])
		var walk_speed = record.get("walk_speed", 3.0)
		if not _positive(walk_speed):
			return _shape_failure("actor walk_speed must be a positive number")
		for key in record:
			if not ["id", "default_mode", "acts", "decision_interval", "walk_speed", "size", "wary_within", "home", "roams"].has(String(key)):
				return _shape_failure("actor %s: unknown field %s" % [record["id"], key])
		var wary = record.get("wary_within", 0.0)
		if record.has("wary_within") and not _positive(wary):
			return _shape_failure("actor wary_within must be a positive number")
		if not TraitSchema.SIZES.has(StringName(str(record.get("size", "M")))):
			return _shape_failure("actor size must be one of %s" % [TraitSchema.SIZES])
		if record.has("home") and registry.get_place_definition(DomainId.place(StringName(record["home"]))) == null:
			return _shape_failure("actor home is no place of this content: %s" % record["home"])
		var profile = ActorProfileDefinition.new(
			StringName(record["id"]), StringName(record["default_mode"]), float(record.get("decision_interval", 1.0)), acts,
			float(walk_speed)
		)
		profile.size = StringName(record.get("size", "M"))
		profile.wary_within = float(wary)
		profile.home = StringName(record.get("home", ""))
		if record.has("roams") and not _positive(record["roams"]):
			return _shape_failure("actor roams must be a positive number of seconds")
		profile.roams = float(record.get("roams", 0.0))
		var result = registry.register_actor_profile_definition(profile)
		if not result.ok: return result
	return MutationResult.success(&"content_actors_loaded")


func _load_wilson_profiles(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("profiles must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has_all(PROFILE_KEYS) \
				or record.keys().any(func(key): return not PROFILE_KEYS.has(String(key)) and not FERVOUR_KEYS.has(String(key)) and String(key) != "knowledge" and String(key) != "need_curves" and String(key) != "memories" and not TraitProfile.PACE.has(StringName(key))):
			return _shape_failure("profile requires exactly: %s" % ", ".join(PROFILE_KEYS))
		for trait_name in TRAIT_KEYS:
			var value = record[trait_name]
			if not (value is int or value is float) or not (float(value) >= 0.0 and float(value) <= 1.0):
				return _shape_failure("profile %s must be within [0,1]" % trait_name)
		var start = record.get("presence_belief", 0.0)
		if not (start is int or start is float) or not (float(start) >= 0.0 and float(start) <= 1.0):
			return _shape_failure("profile presence_belief must be within [0,1]")
		var growth = record.get("presence_growth", 1.0)
		if not (growth is int or growth is float) or not (float(growth) >= 0.0 and float(growth) <= 2.0):
			return _shape_failure("profile presence_growth must be within [0,2]")
		var pros = _string_name_array(record["pros"], "profile pros")
		if not pros.ok: return pros
		var cons = _string_name_array(record["cons"], "profile cons")
		if not cons.ok: return cons
		if pros.value.is_empty() or cons.value.is_empty():
			return _shape_failure("profile requires pros and cons text")
		var knowledge = KnowledgeRecordLoader.load_records(record.get("knowledge", []))
		if not knowledge.ok:
			return _shape_failure("profile %s" % knowledge.diagnostics[0])
		for known in knowledge.value:
			if known["capability"] != &"" and not registry.knows_capability(known["capability"]):
				return _shape_failure("profile knowledge names an unknown capability: %s" % known["capability"])
		var curves = record.get("need_curves", {})
		if not (curves is Dictionary) or not curves.values().all(func(value): return NeedDefinition.valid_exponent(value)):
			return _shape_failure("profile need_curves must map needs to exponents from 0.5 to 4")
		var memories = _birth_memories(record.get("memories", []), registry)
		if not memories.ok: return memories
		var profile = WilsonProfileDefinition.new(
			StringName(record["id"]), float(record["curiosity"]), float(record["risk_tolerance"]),
			float(record["independence"]), _strings(pros.value), _strings(cons.value),
			float(start), float(growth), knowledge.value, curves, memories.value
		)
		for name in TraitProfile.PACE:
			if record.has(String(name)):
				var held = record[String(name)]
				if not _is_number(held) or float(held) < 0.0 or float(held) > 1.0:
					return _shape_failure("profile %s must be within [0,1]" % name)
				profile.pace[name] = float(held)
		var result = registry.register_wilson_profile_definition(profile)
		if not result.ok: return result
	return MutationResult.success(&"content_profiles_loaded")


## What a profile is born remembering: [{like, emotion, strength}]. `like` holds
## looks and symbol properties, all he has of it.
func _birth_memories(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("profile memories must be an Array")
	var result: Array = []
	for record in records:
		if not (record is Dictionary) or record.size() != 3 or not record.has_all(["like", "emotion", "strength"]) \
				or not (record["like"] is Dictionary) or record["like"].size() != 1:
			return _shape_failure("a birth memory takes exactly one like, an emotion and a strength")
		if not _positive(record["strength"]) or float(record["strength"]) > 1.0:
			return _shape_failure("a birth memory's strength must be within (0,1]")
		var name: String = record["like"].keys()[0]
		if not (record["like"][name] is String) or record["like"][name] == "":
			return _shape_failure("a birth memory is like a look or a property's symbol")
		if name == "look" and registry.composition != null and registry.composition.look(StringName(record["like"][name])) == null:
			return _shape_failure("a birth memory names an unknown look: %s" % record["like"][name])
		result.append({"like": record["like"].duplicate(), "emotion": StringName(record["emotion"]), "strength": float(record["strength"])})
	return MutationResult.success(&"birth_memories_read", result)


func _strings(values: Array) -> Array[String]:
	var result: Array[String] = []
	for value in values:
		result.append(String(value))
	return result


func _parse_environmental_response_target(record) -> MutationResult:
	if not (record is Dictionary) or not record.has("kind"):
		return _shape_failure("environmental response target requires kind")
	match String(record["kind"]):
		"self":
			return MutationResult.success(&"environmental_response_target_parsed", EnvironmentalResponseTargetSelector.self_target())
		"assembly_slot":
			if not record.has("slot") or String(record["slot"]).is_empty():
				return _shape_failure("assembly_slot environmental response target requires slot")
			return MutationResult.success(
				&"environmental_response_target_parsed",
				EnvironmentalResponseTargetSelector.assembly_slot(DomainId.assembly_slot(StringName(record["slot"])))
			)
	return MutationResult.failure(&"unknown_environmental_response_target_kind", [String(record["kind"])])


func _parse_property_input(record) -> MutationResult:
	if not (record is Dictionary) or not record.has("kind") or not record.has("property"):
		return _shape_failure("property derivation input requires kind and property")
	var property_id = DomainId.property(StringName(record["property"]))
	match String(record["kind"]):
		"self":
			return MutationResult.success(&"property_input_parsed", PropertyInputSelector.subject_property(property_id))
		"assembly_slot":
			if not record.has("slot"): return _shape_failure("assembly_slot property input requires slot")
			return MutationResult.success(
				&"property_input_parsed",
				PropertyInputSelector.assembly_slot_property(DomainId.assembly_slot(StringName(record["slot"])), property_id)
			)
	return MutationResult.failure(&"unknown_property_input_kind", [String(record["kind"])])


func _load_actions(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("actions must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("requirements"):
			return _shape_failure("action record requires id and requirements")
		var roles_result = _string_name_array(record.get("roles", []), "action roles")
		if not roles_result.ok: return roles_result
		var predicate_result = _parse_predicate(record["requirements"])
		if not predicate_result.ok: return predicate_result
		var interruption_class = _interruption_class(String(record.get("interruption", "pre_commit_only")))
		if interruption_class < 0:
			return MutationResult.failure(&"unknown_interruption_class", [String(record.get("interruption"))])
		var expressive_result = _flag(record, "expressive")
		if not expressive_result.ok: return expressive_result
		var pose = record.get("pose", "")
		if not (pose is String): return _shape_failure("action pose must be a string")
		if expressive_result.value and pose.is_empty():
			return MutationResult.failure(&"expressive_without_pose", [String(record["id"])])
		var responses_result = _string_name_array(record.get("responses", []), "action responses")
		if not responses_result.ok: return responses_result
		var responses: Array[StringName] = []
		for response in responses_result.value:
			if not EmotionDefinition.RESPONSES.has(response):
				return MutationResult.failure(&"unknown_emotion_response", [String(response)])
			responses.append(response)
		var at_range_result = _flag(record, "at_range")
		if not at_range_result.ok: return at_range_result
		var causes_result = _bodiless_causes(record, roles_result.value, expressive_result.value, responses, at_range_result.value)
		if not causes_result.ok: return causes_result
		var causes: Array[StringName] = causes_result.value
		var reads_from = record.get("reads_from", 0.0)
		if not _is_number(reads_from) or float(reads_from) < 0.0 or (record.has("reads_from") and not at_range_result.value):
			return _shape_failure("action reads_from is the metres from which an at_range act is done")
		var overlooks = record.get("overlooks", "")
		if not (overlooks is String): return _shape_failure("action overlooks names what a place overlooks")
		var empty_handed_result = _flag(record, "empty_handed")
		if not empty_handed_result.ok: return empty_handed_result
		var aside_result = _flag(record, "aside")
		if not aside_result.ok: return aside_result
		var leisure_result = _flag(record, "leisure")
		if not leisure_result.ok: return leisure_result
		var definition = ActionDefinition.new(
			DomainId.action(StringName(record["id"])), roles_result.value, predicate_result.value, interruption_class,
			expressive_result.value, StringName(pose), responses, at_range_result.value, causes
		)
		definition.aside = aside_result.value
		definition.leisure = leisure_result.value
		definition.reads_from = float(reads_from)
		definition.overlooks = StringName(overlooks)
		definition.empty_handed = empty_handed_result.value
		var asleep_result = _flag(record, "asleep")
		if not asleep_result.ok: return asleep_result
		definition.asleep = asleep_result.value
		var quiet_result = _flag(record, "quiet")
		if not quiet_result.ok: return quiet_result
		definition.quiet = quiet_result.value
		if record.has("group"):
			if not (record["group"] is String) or not ActionDefinition.GROUPS.has(StringName(record["group"])):
				return _shape_failure("action group must be one of %s" % [ActionDefinition.GROUPS])
			definition.group = StringName(record["group"])
		if record.has("looks_fit"):
			var fit_result = _parse_predicate(record["looks_fit"])
			if not fit_result.ok: return fit_result
			definition.looks_fit = fit_result.value
		if record.has("confronts"):
			var confronts_result = _parse_predicate(record["confronts"])
			if not confronts_result.ok: return confronts_result
			definition.confronts = confronts_result.value
		if record.has("wasted_on"):
			var wasted_result = _parse_predicate(record["wasted_on"])
			if not wasted_result.ok: return wasted_result
			definition.wasted_on = wasted_result.value
		var forces_result = _flag(record, "forces")
		if not forces_result.ok: return forces_result
		definition.forces = forces_result.value
		var daylight = record.get("daylight", {})
		if not (daylight is Dictionary) or not daylight.values().all(func(factor): return _is_number(factor) and float(factor) >= 0.0 and float(factor) <= 4.0):
			return _shape_failure("action daylight maps a phase of the day to a factor within [0,4]")
		for phase in daylight:
			definition.daylight[StringName(phase)] = float(daylight[phase])
		var result = registry.register_action_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_actions_loaded")


## An act aimed at something with no body is an expression done on the spot: the
## actor alone, in answer to an emotion.
func _bodiless_causes(record: Dictionary, roles: Array, expressive: bool, responses: Array, at_range: bool) -> MutationResult:
	var names = _string_name_array(record.get("bodiless_causes", []), "action bodiless_causes")
	if not names.ok: return names
	var causes: Array[StringName] = []
	for cause in names.value:
		if not BODILESS_CAUSES.has(cause):
			return MutationResult.failure(&"unknown_bodiless_cause", [String(cause)])
		causes.append(cause)
	if not causes.is_empty() and (roles != [&"actor"] or not expressive or responses.is_empty() or not at_range):
		return MutationResult.failure(&"bodiless_act_shape", [String(record["id"])])
	return MutationResult.success(&"bodiless_causes_parsed", causes)


func _load_resolutions(records, registry) -> MutationResult:
	if not (records is Array): return _shape_failure("resolutions must be an Array")
	for record in records:
		if not (record is Dictionary) or not record.has("id") or not record.has("action") or record.has("event") == record.has("outcomes"):
			return _shape_failure("resolution record requires id, action and exactly one of event or outcomes")
		if record.has("outcomes") and record.has("effects"):
			return _shape_failure("a resolution with outcomes declares effects per outcome")
		var action_id = DomainId.action(StringName(record["action"]))
		if registry.get_action_definition(action_id) == null:
			return MutationResult.failure(&"unknown_resolution_action", [action_id.sort_key()])
		var duration := float(record.get("duration", 1.0))
		var commit_fraction := float(record.get("commit_fraction", 1.0))
		var definition = null
		if record.has("outcomes"):
			var outcomes_result = _parse_outcomes(record["outcomes"])
			if not outcomes_result.ok: return outcomes_result
			definition = ActionResolutionDefinition.with_outcomes(
				action_id, duration, commit_fraction, outcomes_result.value, StringName(record["id"])
			)
		else:
			var effects_result = _parse_effects(record.get("effects", []))
			if not effects_result.ok: return effects_result
			definition = ActionResolutionDefinition.new(
				action_id, duration, commit_fraction, effects_result.value,
				DomainId.event_definition(StringName(record["event"])), StringName(record["id"])
			)
		if not registry.get_action_definition(action_id).bodiless_causes.is_empty() \
				and (record.has("outcomes") or not definition.effects.is_empty()):
			return MutationResult.failure(&"bodiless_act_changes_world", [String(record["id"])])
		var result = registry.register_action_resolution_definition(definition)
		if not result.ok: return result
	return MutationResult.success(&"content_resolutions_loaded")


func _parse_effects(records) -> MutationResult:
	if not (records is Array): return _shape_failure("effects must be an Array")
	var effects: Array = []
	for effect_record in records:
		var effect_result = _parse_effect(effect_record)
		if not effect_result.ok: return effect_result
		effects.append(effect_result.value)
	return MutationResult.success(&"effects_parsed", effects)


## An ordered list whose last entry has none of "when", "odds" and "rare"; every earlier
## entry has at least one, so none is unreachable.
func _parse_outcomes(records) -> MutationResult:
	if not (records is Array) or records.is_empty():
		return _shape_failure("outcomes must be a non-empty Array")
	var outcomes: Array = []
	var seen: Dictionary = {}
	for index in range(records.size()):
		var record = records[index]
		if not (record is Dictionary) or not record.has("id") or not record.has("event"):
			return _shape_failure("outcome requires id and event")
		if seen.has(String(record["id"])):
			return MutationResult.failure(&"duplicate_outcome", [String(record["id"])])
		seen[String(record["id"])] = true
		var is_last: bool = index == records.size() - 1
		if (not record.has("when") and not record.has("odds") and not record.has("rare")) != is_last:
			return MutationResult.failure(&"missing_fallback_outcome", ["Exactly the last outcome must have neither when nor odds nor rare"])
		var condition = null
		if record.has("when"):
			var predicate_result = _parse_predicate(record["when"])
			if not predicate_result.ok: return predicate_result
			condition = predicate_result.value
		var odds = null
		if record.has("odds"):
			var odds_result = _parse_odds(record["odds"])
			if not odds_result.ok: return odds_result
			odds = odds_result.value
		if record.has("rare"):
			var unlikely := RareChance.problem(record["rare"])
			if unlikely != "": return _shape_failure(unlikely)
		var effects_result = _parse_effects(record.get("effects", []))
		if not effects_result.ok: return effects_result
		outcomes.append(ActionOutcomeDefinition.new(
			StringName(record["id"]), effects_result.value,
			DomainId.event_definition(StringName(record["event"])), condition, odds
		))
		if record.has("rare"):
			outcomes[-1].rare = RareChance.new(record["rare"])
	return MutationResult.success(&"outcomes_parsed", outcomes)


func _parse_odds(record) -> MutationResult:
	if not (record is Dictionary) or not (record.get("terms") is Array) or record["terms"].is_empty():
		return _shape_failure("odds require a non-empty terms Array")
	var terms: Array = []
	for term in record["terms"]:
		if not (term is Dictionary) or not term.has("role") or not term.has("property") or not term.has("weight"):
			return _shape_failure("odds term requires role, property and weight")
		terms.append(ActionOdds.Term.new(
			StringName(term["role"]), DomainId.property(StringName(term["property"])), float(term["weight"])
		))
	return MutationResult.success(&"odds_parsed", ActionOdds.new(float(record.get("bias", 0.0)), terms))


func _parse_predicate(record) -> MutationResult:
	if not (record is Dictionary) or not record.has("kind"):
		return _shape_failure("predicate requires kind")
	var kind = String(record["kind"])
	match kind:
		"all_of", "any_of":
			var children: Array = []
			var raw_children = record.get("children", [])
			if not (raw_children is Array): return _shape_failure("predicate children must be Array")
			for child_record in raw_children:
				var child_result = _parse_predicate(child_record)
				if not child_result.ok: return child_result
				children.append(child_result.value)
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.all_of(children) if kind == "all_of" else RequirementPredicate.any_of(children))
		"not":
			var child_result = _parse_predicate(record.get("child"))
			if not child_result.ok: return child_result
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.negate(child_result.value))
		"has_capability":
			if not record.has("role") or not record.has("capability"): return _shape_failure("has_capability requires role/capability")
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.has_capability(StringName(record["role"]), DomainId.capability(StringName(record["capability"]))))
		"has_category":
			if not record.has("role") or not record.has("category"): return _shape_failure("has_category requires role/category")
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.has_category(StringName(record["role"]), DomainId.category(StringName(record["category"]))))
		"property_compare":
			if not record.has("role") or not record.has("property") or not record.has("op") or not record.has("value"):
				return _shape_failure("property_compare requires role/property/op/value")
			var op = _compare_op(String(record["op"]))
			if op < 0: return MutationResult.failure(&"unknown_compare_op", [String(record["op"])])
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.property_compare(StringName(record["role"]), DomainId.property(StringName(record["property"])), op, record["value"]))
		"quantity_at_least":
			var amount = record.get("amount")
			if not record.has("role") or not _is_number(amount) or float(amount) < 0.0:
				return _shape_failure("quantity_at_least requires role and a non-negative amount")
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.quantity_at_least(StringName(record["role"]), amount))
		"held_if":
			if not record.has_all(["role", "capability", "relation", "object_role"]):
				return _shape_failure("held_if requires role/capability/relation/object_role")
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.held_if(StringName(record["role"]), DomainId.capability(StringName(record["capability"])), DomainId.relation_type(StringName(record["relation"])), StringName(record["object_role"])))
		"has_relation":
			if not record.has("subject_role") or not record.has("relation") or not record.has("object_role"):
				return _shape_failure("has_relation requires subject_role/relation/object_role")
			return MutationResult.success(&"predicate_parsed", RequirementPredicate.has_relation(StringName(record["subject_role"]), DomainId.relation_type(StringName(record["relation"])), StringName(record["object_role"])))
	return MutationResult.failure(&"unknown_predicate_kind", [kind])


func _parse_effect(record) -> MutationResult:
	if record is Dictionary and String(record.get("kind", "")) == "assemble":
		return _parse_assemble(record)
	if not (record is Dictionary) or not record.has("kind") or not record.has("subject_role"):
		return _shape_failure("effect requires kind and subject_role")
	var kind = String(record["kind"])
	if record.has("part"):
		if not PART_EFFECTS.has(kind) or not _is_name(record["part"]):
			return _shape_failure("part names a slot, and only on %s" % ", ".join(PART_EFFECTS))
		var whole: Dictionary = record.duplicate()
		whole.erase("part")
		var aimed = _parse_effect(whole)
		if not aimed.ok: return aimed
		aimed.value.on_part(DomainId.assembly_slot(StringName(record["part"])))
		return aimed
	match kind:
		"set_property":
			if not record.has("property") or not record.has("value"): return _shape_failure("set_property requires property/value")
			return MutationResult.success(&"effect_parsed", ActionEffect.new(ActionEffect.Kind.SET_PROPERTY, StringName(record["subject_role"]), DomainId.property(StringName(record["property"])), record["value"]))
		"create_relation", "remove_relation":
			if not record.has("relation") or not record.has("object_role"): return _shape_failure("relation effect requires relation/object_role")
			var qualifier_result = _parse_relation_qualifier(record.get("qualifier"))
			if not qualifier_result.ok: return qualifier_result
			var effect_kind = ActionEffect.Kind.CREATE_RELATION if kind == "create_relation" else ActionEffect.Kind.REMOVE_RELATION
			return MutationResult.success(&"effect_parsed", ActionEffect.new(
				effect_kind,
				StringName(record["subject_role"]),
				DomainId.relation_type(StringName(record["relation"])),
				qualifier_result.value,
				StringName(record["object_role"])
			))
		"transform":
			if record.size() != 3 or not _is_name(record.get("trigger")):
				return _shape_failure("transform requires exactly subject_role and trigger")
			return MutationResult.success(&"effect_parsed", ActionEffect.transform(StringName(record["subject_role"]), StringName(record["trigger"])))
		"change_quantity":
			var delta = record.get("delta")
			if record.size() != 3 or not _is_number(delta) or float(delta) != floorf(float(delta)):
				return _shape_failure("change_quantity requires exactly subject_role and a whole delta")
			return MutationResult.success(&"effect_parsed", ActionEffect.change_quantity(StringName(record["subject_role"]), int(delta)))
		"change_property":
			var delta = record.get("delta")
			if record.size() != 4 or not _is_name(record.get("property")) or not _is_number(delta):
				return _shape_failure("change_property requires exactly subject_role, property and delta")
			return MutationResult.success(&"effect_parsed", ActionEffect.change_property(StringName(record["subject_role"]), DomainId.property(StringName(record["property"])), float(delta)))
		"detach":
			if record.size() != 3 or not _is_name(record.get("relation")):
				return _shape_failure("detach requires exactly subject_role and relation")
			return MutationResult.success(&"effect_parsed", ActionEffect.new(ActionEffect.Kind.DETACH, StringName(record["subject_role"]), DomainId.relation_type(StringName(record["relation"]))))
		"release_held":
			if record.size() != 2:
				return _shape_failure("release_held requires exactly subject_role")
			return MutationResult.success(&"effect_parsed", ActionEffect.new(ActionEffect.Kind.RELEASE_HELD, StringName(record["subject_role"])))
		"destroy":
			if record.size() != 2:
				return _shape_failure("destroy requires exactly subject_role")
			return MutationResult.success(&"effect_parsed", ActionEffect.new(ActionEffect.Kind.DESTROY, StringName(record["subject_role"])))
	return MutationResult.failure(&"unknown_effect_kind", [kind])


## {"kind": "assemble", "assembly": id, "parts": {slot id: role or [roles]}}
func _parse_assemble(record: Dictionary) -> MutationResult:
	var parts = record.get("parts")
	if record.size() != 3 or not _is_name(record.get("assembly")) or not (parts is Dictionary) or parts.is_empty():
		return _shape_failure("assemble requires exactly assembly and parts")
	var roles_by_slot: Dictionary = {}
	var first: StringName = &""
	for slot_name in parts:
		var roles = _string_name_array(parts[slot_name] if parts[slot_name] is Array else [parts[slot_name]], "assemble parts")
		if not roles.ok: return roles
		if roles.value.is_empty(): return _shape_failure("assemble slot needs a role")
		roles_by_slot[StringName(slot_name)] = roles.value
		if first == &"": first = roles.value[0]
	return MutationResult.success(&"effect_parsed", ActionEffect.assemble(
		DomainId.assembly_definition(StringName(record["assembly"])), first, roles_by_slot
	))


func _parse_relation_qualifier(value: Variant) -> MutationResult:
	if value is Dictionary:
		if String(value.get("kind", "")) == "assembly_slot" and value.has("id") and not String(value["id"]).is_empty():
			return MutationResult.success(&"relation_qualifier_parsed", DomainId.assembly_slot(StringName(value["id"])))
		return MutationResult.failure(&"invalid_relation_qualifier", ["Typed qualifier Dictionary must use {kind: assembly_slot, id: ...}"])
	if value is String: value = StringName(value)
	if not SemanticValueKey.supports(value):
		return MutationResult.failure(&"invalid_relation_qualifier", ["Relation qualifier must be a bounded semantic value"])
	return MutationResult.success(&"relation_qualifier_parsed", value)


func _property_family(value: String) -> int:
	match value:
		"number": return PropertyDefinition.ValueFamily.NUMBER
		"boolean": return PropertyDefinition.ValueFamily.BOOLEAN
		"symbol": return PropertyDefinition.ValueFamily.SYMBOL
	return -1


func _event_access_scope(value: String) -> int:
	match value:
		"spatial_roles": return EventDefinition.AccessScope.SPATIAL_ROLES
		"ambient": return EventDefinition.AccessScope.AMBIENT
	return -1


func _interruption_class(value: String) -> int:
	match value:
		"pre_commit_only": return ActionDefinition.InterruptionClass.PRE_COMMIT_ONLY
		"never": return ActionDefinition.InterruptionClass.NEVER
		"anytime": return ActionDefinition.InterruptionClass.ANYTIME
	return -1


func _compare_op(value: String) -> int:
	match value:
		"==": return RequirementPredicate.CompareOp.EQ
		"!=": return RequirementPredicate.CompareOp.NE
		"<": return RequirementPredicate.CompareOp.LT
		"<=": return RequirementPredicate.CompareOp.LTE
		">": return RequirementPredicate.CompareOp.GT
		">=": return RequirementPredicate.CompareOp.GTE
	return -1


func _relation_failure_compare(value: String) -> int:
	match value:
		"<=": return RelationFailureDefinition.Compare.LTE
		">=": return RelationFailureDefinition.Compare.GTE
	return -1


func _string_name_array(value, label: String) -> MutationResult:
	if not (value is Array): return _shape_failure("%s must be Array" % label)
	var result: Array[StringName] = []
	for item in value:
		if not (item is String or item is StringName) or String(item).is_empty():
			return _shape_failure("%s contains invalid string" % label)
		result.append(StringName(item))
	return MutationResult.success(&"string_name_array_parsed", result)


func _shape_failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_content_shape", [message])