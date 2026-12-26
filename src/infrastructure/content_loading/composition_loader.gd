class_name CompositionLoader
extends RefCounted

## Reads a pack's "composition" section: the vocabulary its objects are composed from.
## "uses_core" brings in content/core_composition.json, and the pack's own items are
## added to it. A pack without the section has no composition and loads as before.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const Catalogue = preload("res://src/domain/composition/composition_catalogue.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const FormDefinition = preload("res://src/domain/composition/form_definition.gd")
const StateAxisDefinition = preload("res://src/domain/composition/state_axis_definition.gd")
const AffordanceDefinition = preload("res://src/domain/composition/affordance_definition.gd")
const StimulusDefinition = preload("res://src/domain/composition/stimulus_definition.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")
const QualityDefinition = preload("res://src/domain/composition/quality_definition.gd")
const LookDefinition = preload("res://src/domain/composition/look_definition.gd")
const RuleDefinition = preload("res://src/domain/composition/interaction_rule_definition.gd")
const ObjectPart = preload("res://src/domain/composition/object_part.gd")
const ObjectComposition = preload("res://src/domain/composition/object_composition.gd")
const PieceBook = preload("res://src/domain/composition/piece_book.gd")
const MaterialAdjustment = preload("res://src/domain/content/material_adjustment.gd")
const MaterialDefinition = preload("res://src/domain/content/material_definition.gd")
const MaterialComposition = preload("res://src/domain/content/material_composition.gd")
const PerceivableTag = preload("res://src/domain/content/perceivable_tag.gd")
const EventDefinition = preload("res://src/domain/content/event_definition.gd")

const CORE_PATH := "res://content/core_composition.json"
const MATERIALS := "materials"
const USES_CORE := "uses_core"
## Lists of names the stimuli may use though the pack itself has no such weather or
## protection rule.
const NAMES: Array[String] = ["weather_conditions", "protections"]
## The fields of an object of parts.
const OBJECT_KEYS: Array[String] = [
	"id", "parts", "landmark", "canonical", "categories", "remove_categories", "replace_categories", "capabilities", "remove_capabilities",
	"replace_capabilities", "perceivable", "remove_perceivable", "replace_perceivable", "base_properties", "add_properties", "subtract_properties",
]
## The most kinds of things made at load for what objects turn into.
const MOST_MADE_KINDS := 512
const DEFINITIONS := {
	Catalogue.FORMS: FormDefinition, Catalogue.STIMULI: StimulusDefinition, Catalogue.AXES: StateAxisDefinition,
	Catalogue.AFFORDANCES: AffordanceDefinition, Catalogue.EFFECTS: EffectDefinition, Catalogue.RULES: RuleDefinition,
	Catalogue.QUALITIES: QualityDefinition, Catalogue.LOOKS: LookDefinition,
}
## How an event an effect leaves is perceived, by the effect's senses.
const MODALITIES := {&"look": &"vision", &"open": &"vision", &"handle": &"touch", &"hear": &"hearing", &"smell": &"smell"}

## The shared and the pack's own section, joined; null without composition.
var _section = null


func load_vocabulary(section, registry) -> MutationResult:
	if section == null:
		return MutationResult.success(&"no_composition")
	if not (section is Dictionary):
		return _failure("composition must be a Dictionary")
	for key in section:
		if String(key) != USES_CORE and String(key) != MATERIALS and not NAMES.has(String(key)) and not Catalogue.FAMILIES.has(StringName(key)):
			return _failure("composition has unknown section %s" % key)
		if String(key) == USES_CORE and not (section[key] is bool):
			return _failure("uses_core must be true or false")
		if NAMES.has(String(key)):
			if not (section[key] is Array and section[key].all(func(name): return TraitSchema.is_name(name))):
				return _failure("composition %s must be a list of names" % key)
			continue
		if String(key) != USES_CORE and not (section[key] is Array and section[key].all(func(record): return record is Dictionary)):
			return _failure("composition %s must be a list of records" % key)
	var core := {}
	if section.get(USES_CORE, false):
		core = JSON.parse_string(FileAccess.get_file_as_string(CORE_PATH))
	_section = {}
	for family in Catalogue.FAMILIES + [StringName(MATERIALS)]:
		_section[family] = core.get(String(family), []) + section.get(String(family), [])
	var catalogue = Catalogue.new()
	for key in NAMES:
		for name in core.get(key, []) + section.get(key, []):
			catalogue.get(key)[StringName(name)] = true
	for family in Catalogue.FAMILIES:
		var records: Array = _section[family]
		if family == Catalogue.RULES:
			records = []
			for record in _section[family]:
				records.append_array(RuleDefinition.expanded(record))
		for record in records:
			var label := "%s %s" % [family, record.get("id")]
			if not TraitSchema.is_name(record.get("id")):
				return _failure("%s: an item needs an id" % family)
			for key in record:
				if not DEFINITIONS[family].KEYS.has(String(key)):
					return _failure("%s: unknown field %s" % [label, key])
			var problem: String = DEFINITIONS[family].problem(record)
			if problem != "":
				return _failure("%s: %s" % [label, problem])
			if not catalogue.add(family, DEFINITIONS[family].new(record)):
				return _failure("%s: there is one already" % label)
	for axis in catalogue.axes():
		for definition in [axis.number_definition, axis.band_definition]:
			var registered = registry.register_property_definition(definition)
			if not registered.ok:
				return registered
	for quality in catalogue.qualities():
		var registered = registry.register_property_definition(quality.definition)
		if not registered.ok:
			return registered
	registry.composition = catalogue
	return MutationResult.success(&"composition_loaded", catalogue)


## The pack's materials and the shared ones. A pack may add to a shared material what
## it lacks, such as a colour, and may not change what it has.
func materials(records) -> MutationResult:
	if not (records is Array):
		return _failure("materials must be an Array")
	if _section == null:
		for record in records:
			if record is Dictionary and record.has("traits"):
				return _failure("material %s has traits and the pack has no composition" % record.get("id"))
		return MutationResult.success(&"materials_joined", records)
	var joined: Array = _section[StringName(MATERIALS)].duplicate(true)
	var shared := {}
	for record in joined:
		if not shared.has(record.get("id")):
			shared[record.get("id")] = record
	for record in records:
		if not (record is Dictionary) or not shared.has(record.get("id")):
			joined.append(record)
			continue
		var merged: Dictionary = shared[record["id"]]
		for key in record:
			if String(key) != "id" and merged.has(key):
				return _failure("material %s already has %s" % [record["id"], key])
			merged[key] = record[key]
	for record in joined:
		if not (record is Dictionary) or not (record.has("traits") or record.has("family")):
			continue
		if not TraitSchema.is_name(record.get("family")):
			return _failure("material %s: family is missing" % record.get("id"))
		var problem := TraitSchema.problem(record.get("traits"), TraitSchema.MATERIAL, TraitSchema.MATERIAL_MARKS)
		if problem != "":
			return _failure("material %s: %s" % [record.get("id"), problem])
	return MutationResult.success(&"materials_joined", joined)


## Once events and materials are registered: the events effects leave that the pack
## does not describe itself, and what is wrong between the items.
func finish(registry) -> MutationResult:
	var catalogue = registry.composition
	if catalogue == null:
		return MutationResult.success(&"no_composition")
	for material in registry.material_definitions():
		if not material.traits.is_empty():
			catalogue.add_material(material)
	for effect in catalogue.effects():
		if effect.event == &"" or registry.get_event_definition(DomainId.event_definition(effect.event)) != null:
			continue
		var roles: Array[StringName] = [&"target"]
		if effect.operation == EffectDefinition.LET_FALL:
			roles.append(&"source")
		var modalities: Array[StringName] = []
		for sense in effect.perceived_by:
			if not modalities.has(MODALITIES[sense]):
				modalities.append(MODALITIES[sense])
		var definition = EventDefinition.new(DomainId.event_definition(effect.event), roles, modalities)
		definition.sudden = effect.event_traits.has(&"sudden")
		definition.unfolds = effect.unfolds
		registry.register_event_definition(definition)
	var problem: String = catalogue.problem()
	return _failure(problem) if problem != "" else MutationResult.success(&"composition_finished")


## The stimuli an authored event sets off in the things it happens to.
static func event_emissions(record: Dictionary) -> MutationResult:
	var records = record.get("emits", [])
	var problem := TraitSchema.emissions_problem(records, ["to"])
	if problem != "":
		return _failure("event %s: %s" % [record.get("id"), problem])
	return MutationResult.success(&"emissions_parsed", records.map(func(emission):
		return {"stimulus": StringName(emission["stimulus"]), "strength": float(emission["strength"]), "to": StringName(emission["to"])}))


## An object of parts. Colour, texture and the like come from the material of its first
## part; what it can do and the states it can be in follow from all of them. The
## object's own lists then add to that or take from it, as with a plain material.
static func compose(entity_id, record: Dictionary, adjustment, registry) -> MutationResult:
	var label := "object %s" % entity_id.value
	if registry.composition == null:
		return _failure("%s has parts and the pack has no composition" % label)
	for key in record:
		if not OBJECT_KEYS.has(String(key)) and String(key) != "material":
			return _failure("%s: unknown field %s" % [label, key])
	if record.has("material"):
		return _failure("%s: its parts say what it is made of, so it has no material of its own" % label)
	var parts: Array = []
	var problem := _read_parts(record["parts"], registry.composition, parts)
	if problem != "":
		return _failure("%s: %s" % [label, problem])
	var composition = ObjectComposition.new(parts, registry.composition)
	var material = parts[0].material
	var taken := {}
	for capability in adjustment.remove_capabilities:
		taken[capability.value] = true
	var properties: Dictionary = material.base_properties()
	var tags: Array = material.perceivable_tags()
	for axis in composition.axes:
		properties[axis.property_id.key()] = axis.initial
		properties[axis.band_property_id.key()] = String(axis.resting_band())
		tags.append(PerceivableTag.new(axis.property_id, axis.perceived_by[0]))
	var capabilities: Array = []
	for name in composition.capability_names():
		capabilities.append(DomainId.capability(name))
		var route: StringName = registry.composition.affordance(name).perceived_by
		if route != &"" and not taken.has(name):
			tags.append(PerceivableTag.new(DomainId.capability(name), route))
	var result = MaterialComposition.compose(
		entity_id, MaterialDefinition.new(material.id, material.categories(), properties, capabilities, tags), adjustment, registry)
	if result.ok:
		result.value.composition = composition
	return result


## Once the objects are loaded: a kind of thing for whatever each may break into, come
## apart into or become, and for what those may in turn. An object marked canonical is
## used where its parts are the same.
static func work_out_results(registry) -> MutationResult:
	var catalogue = registry.composition
	var pending: Array = [] if catalogue == null else registry.entity_definitions().filter(func(definition): return definition.composition != null)
	var kinds := {}
	for definition in pending:
		if not definition.canonical:
			continue
		var signature := PieceBook.signature(definition.composition.parts.map(func(part): return part.record()))
		if kinds.has(signature):
			return _failure("objects %s and %s are both canonical for %s" % [kinds[signature].value, definition.id.value, signature])
		kinds[signature] = definition.id
	var made := 0
	while not pending.is_empty():
		var source = pending.pop_front()
		for stimulus_id in source.composition.reactions:
			for reaction in source.composition.reactions[stimulus_id]:
				for use in reaction.effects:
					for result in PieceBook.results(source.composition, reaction, use, catalogue):
						var entry := {"count": result.count}
						for key in ["parts", "heap"]:
							if result[key] == null:
								entry["heap"] = null
								continue
							var signature := PieceBook.signature(result[key])
							if not kinds.has(signature):
								var name := PieceBook.name_of(result[key], source.id.value)
								var id = DomainId.entity_type(StringName(name))
								if registry.has_entity_definition(id):
									return _failure("object %s has the name of what %s turns into; mark it canonical if it is the same" % [name, source.id.value])
								var composed := compose(id, {"id": name, "parts": result[key]}, MaterialAdjustment.new(), registry)
								if not composed.ok:
									return composed
								composed.value.generated = true
								made += 1
								if made > MOST_MADE_KINDS:
									return _failure("the rules turn things into more than %d kinds" % MOST_MADE_KINDS)
								registry.register_entity_definition(composed.value)
								kinds[signature] = id
								pending.append(composed.value)
							entry["type" if key == "parts" else "heap"] = kinds[signature]
						use.results.append(entry)
	return MutationResult.success(&"content_entities_loaded")


## Fills `parts`; says why the records are no parts, or "".
static func _read_parts(records, catalogue, parts: Array) -> String:
	if not (records is Array) or records.is_empty():
		return "it needs at least one part"
	var roles := {}
	for record in records:
		if not (record is Dictionary):
			return "a part must be a record"
		for key in ["role", "form", "material", "size"]:
			if not TraitSchema.is_name(record.get(key)):
				return "a part needs %s" % key
		for key in record:
			if not ObjectPart.KEYS.has(String(key)):
				return "part %s has unknown field %s" % [record["role"], key]
		if roles.has(record["role"]):
			return "two parts are %s" % record["role"]
		roles[record["role"]] = true
	for record in records:
		var named = record.get("joins", [])
		if not (named is Array):
			return "part %s: joins must be a list of roles" % record["role"]
		for role in _named_roles(record):
			if not roles.has(role) or role == record["role"]:
				return "part %s goes with %s, which is no other part" % [record["role"], role]
		var form = catalogue.form(StringName(record["form"]))
		var material = catalogue.material(StringName(record["material"]))
		if form == null:
			return "unknown form %s" % record["form"]
		if material == null:
			return "unknown material %s, or one without traits" % record["material"]
		if not TraitSchema.SIZES.has(StringName(record["size"])):
			return "unknown size %s" % record["size"]
		if record.has("function") and not ObjectPart.FUNCTIONS.has(StringName(str(record["function"]))):
			return "unknown function %s" % record["function"]
		if record.has("closed") and (not (record["closed"] is bool) or not form.is_hollow()):
			return "part %s: closed is true or false, and only for a hollow form" % record["role"]
		if not form.admits(ObjectComposition.material_facts(material)):
			return "%s cannot take the form %s" % [record["material"], record["form"]]
		parts.append(ObjectPart.new(record, form, material))
	if not parts.any(func(part): return part.is_free()):
		return "it needs a part that is neither inside nor joining others"
	return ""


static func _named_roles(record: Dictionary) -> Array:
	var roles: Array = record.get("joins", []).duplicate()
	for key in ["joined_to", "within"]:
		if record.has(key):
			roles.append(record[key])
	return roles


static func _failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_composition", [message])
