class_name ScenarioLayoutLoader
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const ActorStateBootstrapSeed = preload("res://src/application/bootstrap/actor_state_bootstrap_seed.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const KnowledgeRecordLoader = preload("res://src/infrastructure/content_loading/knowledge_record_loader.gd")

const ProjectBootstrapSeed = preload("res://src/application/bootstrap/project_bootstrap_seed.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EmotionState = preload("res://src/domain/cognition/emotion_state.gd")

const SCHEMA_VERSION := 1

## Authored starting layout: which entities exist where, and Wilson's place, read from the
## "scenario" section of a content file. Definitions come from ContentPackLoader; the result
## is a plain bootstrap input that must still enter through DeterministicScenarioBootstrapService.
## A placement's optional "related" says what it hangs from or lies on.
## Its optional "knowledge" list is what Wilson believes when the run begins: that an
## action relieves a need (KnowledgeRecordLoader).
## A prepared scene may also say how he is: "needs" (need -> value), "works" already
## begun ({project, site, parts: {slot: placement}}), and "emotions" about a placement.
## "seeds" are goals something he saw may bring to mind ({goal, from: placement}).
## "variants" are named changes to it: needs to set, placements "without" and "with",
## emotions to add. varied() applies one.


func load_json(json_text: String) -> MutationResult:
	var parsed = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return MutationResult.failure(&"invalid_scenario_json", ["Scenario layout must decode to a Dictionary"])
	return load_dictionary(parsed)


## The pack with one variant of its scenario applied, or null when it has no such
## variant. The pack itself is not changed.
static func varied(pack: Dictionary, variant: String):
	var change = pack.get("scenario", {}).get("variants", {}).get(variant)
	if not (change is Dictionary) or change.keys().any(func(key): return not ["needs", "without", "with", "emotions"].has(key)):
		return null
	var scenario: Dictionary = pack["scenario"].duplicate(true)
	var without: Array = change.get("without", [])
	if without.any(func(id): return not scenario["placements"].any(func(placed): return placed["id"] == id)):
		return null
	scenario["needs"] = scenario.get("needs", {}).merged(change.get("needs", {}), true)
	scenario["placements"] = scenario["placements"].filter(func(placed): return not without.has(placed["id"])) + change.get("with", []).duplicate(true)
	scenario["emotions"] = scenario.get("emotions", []) + change.get("emotions", []).duplicate(true)
	scenario.erase("variants")
	var result := pack.duplicate()
	result["scenario"] = scenario
	return result


func load_dictionary(pack: Dictionary) -> MutationResult:
	if int(pack.get("schema_version", -1)) != SCHEMA_VERSION:
		return MutationResult.failure(&"unsupported_scenario_schema", ["Expected scenario schema version %d" % SCHEMA_VERSION])
	var scenario = pack.get("scenario")
	if not (scenario is Dictionary):
		return _shape_failure("scenario section is required")
	if not scenario.has("name") or not scenario.has("gameplay_seed") or not scenario.has("wilson_place"):
		return _shape_failure("scenario requires name, gameplay_seed and wilson_place")
	var placements = scenario.get("placements", [])
	if not (placements is Array):
		return _shape_failure("scenario placements must be an Array")
	# Points are all or nothing: distance to a thing without one means nothing.
	var positioned: bool = scenario.has("wilson_point")
	if positioned and point_of(scenario["wilson_point"]) == null:
		return _shape_failure("scenario wilson_point must be [x, y]")
	var entity_seeds: Array = []
	var actor_seeds: Array = []
	var relation_seeds: Array = []
	for record in placements:
		if not (record is Dictionary) or not record.has("id") or not record.has("type") or not record.has("place"):
			return _shape_failure("placement requires id, type and place")
		var quantity = record.get("quantity")
		if quantity != null and (not (quantity is int or quantity is float) or not is_finite(float(quantity)) or float(quantity) < 0.0):
			return _shape_failure("placement quantity must be a finite non-negative number")
		entity_seeds.append(EntityBootstrapSeed.new(
			DomainId.entity(StringName(record["id"])),
			DomainId.entity_type(StringName(record["type"])),
			DomainId.place(StringName(record["place"])),
			0,
			{},
			quantity
		))
		if record.has("point") != positioned or (positioned and point_of(record["point"]) == null):
			return _shape_failure("placements have a point [x, y] exactly when wilson_point is given")
		if positioned:
			entity_seeds.back().point = point_of(record["point"])
		if record.has("related"):
			var related = record["related"]
			if not (related is Dictionary) or related.size() != 2 or not (related.get("relation") is String) or not (related.get("to") is String):
				return _shape_failure("placement related takes exactly a relation and the thing it is to")
			relation_seeds.append(RelationBootstrapSeed.new(DomainId.relation_type(StringName(related["relation"])),
				RuntimeWorldRef.entity(DomainId.entity(StringName(record["id"]))), RuntimeWorldRef.entity(DomainId.entity(StringName(related["to"])))))
		if record.has("actor"):
			actor_seeds.append(ActorStateBootstrapSeed.new(
				RuntimeWorldRef.entity(DomainId.entity(StringName(record["id"]))), StringName(record["actor"]),
				StringName(record.get("mode", "idle"))
			))
	var knowledge := KnowledgeRecordLoader.load_records(scenario.get("knowledge", []))
	if not knowledge.ok:
		return _shape_failure(knowledge.diagnostics[0])
	var simulation = SimulationBootstrapDefinition.new(DomainId.place(StringName(scenario["wilson_place"])), entity_seeds, relation_seeds)
	simulation.knowledge = knowledge.value
	if positioned:
		simulation.wilson_point = point_of(scenario["wilson_point"])
	simulation.actor_state_seeds = actor_seeds
	var problem := _prepare(simulation, scenario, placements)
	if not problem.is_empty():
		return _shape_failure(problem)
	return MutationResult.success(&"scenario_layout_loaded", DeterministicScenarioDefinition.new(
		StringName(scenario["name"]),
		int(scenario["gameplay_seed"]),
		simulation
	))


## How he and his works are when a prepared scene begins. Returns what is wrong, or "".
func _prepare(simulation, scenario: Dictionary, placements: Array) -> String:
	var types := {}
	for record in placements:
		types[record["id"]] = StringName(record["type"])
	var needs = scenario.get("needs", {})
	if not (needs is Dictionary) or not needs.values().all(_is_share):
		return "scenario needs must map a need to a value within [0,1]"
	for need_id in needs:
		simulation.drive_values[StringName(need_id)] = float(needs[need_id])
	var works = scenario.get("works", [])
	if not (works is Array):
		return "scenario works must be an Array"
	for work in works:
		if not (work is Dictionary) or work.size() != 3 or not work.has_all(["project", "site", "parts"]) or not (work["parts"] is Dictionary) \
				or not ([work["site"]] + work["parts"].values()).all(func(id): return types.has(id)):
			return "scenario work takes exactly project, site and parts, of placements that exist"
		var site = _placed(work["site"])
		for slot in work["parts"]:
			simulation.relation_seeds.append(RelationBootstrapSeed.new(DomainId.relation_type(AssemblyDefinition.BINDING_RELATION),
				_placed(work["parts"][slot]), site, DomainId.assembly_slot(StringName(slot))))
		var bindings = RoleBinding.new()
		bindings.bind(&"site", site)
		var project := StringName(work["project"])
		simulation.project_seeds.append(ProjectBootstrapSeed.new(DomainId.new(DomainId.Kind.PROJECT_INSTANCE, project),
			DomainId.new(DomainId.Kind.PROJECT_DEFINITION, project), bindings, ProjectInstance.Lifecycle.ACTIVE, work["parts"].size()))
	var seeds = scenario.get("seeds", [])
	if not (seeds is Array) or not seeds.all(func(one): return one is Dictionary and one.size() == 2 and one.has_all(["goal", "from"]) \
			and one["goal"] is String and one["goal"] != "" and types.has(one["from"])):
		return "scenario seeds take exactly goal and from, of a placement that exists"
	for one in seeds:
		simulation.dream_seeds.append([DomainId.new(DomainId.Kind.PROJECT_DEFINITION, StringName(one["goal"])), _placed(one["from"])])
	var emotions = scenario.get("emotions", [])
	if not (emotions is Array):
		return "scenario emotions must be an Array"
	for felt in emotions:
		if not (felt is Dictionary) or not felt.has_all(["emotion", "appraisal", "intensity", "fade_seconds", "about"]) \
				or not types.has(felt["about"]) or not _is_share(felt["intensity"]) or not _is_share(felt.get("harm", 0.0)) \
				or not (felt["fade_seconds"] is float or felt["fade_seconds"] is int) or not (float(felt["fade_seconds"]) > 0.0 and is_finite(felt["fade_seconds"])):
			return "scenario emotion requires emotion, appraisal, intensity within [0,1], fade_seconds and the placement it is about"
		var state := EmotionState.new()
		state.emotion = StringName(felt["emotion"])
		state.appraisal = StringName(felt["appraisal"])
		state.peak = float(felt["intensity"])
		state.fade = float(felt["fade_seconds"])
		state.subject = _placed(felt["about"])
		state.kind = types[felt["about"]]
		state.action = StringName(felt.get("action", ""))
		state.harm = float(felt.get("harm", 0.0))
		simulation.emotion_seeds.append(state)
	return ""


static func _placed(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


static func _is_share(value) -> bool:
	return (value is float or value is int) and float(value) >= 0.0 and float(value) <= 1.0


## The authored [x, y], or null when it is not one.
static func point_of(value):
	if not (value is Array) or value.size() != 2 or not value.all(func(part): return (part is float or part is int) and is_finite(part)):
		return null
	return Vector2(value[0], value[1])


func _shape_failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_scenario_shape", [message])
