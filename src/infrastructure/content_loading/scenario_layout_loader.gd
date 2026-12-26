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

const SCHEMA_VERSION := 1

## Authored starting layout: which entities exist where, and Wilson's place, read from the
## "scenario" section of a content file. Definitions come from ContentPackLoader; the result
## is a plain bootstrap input that must still enter through DeterministicScenarioBootstrapService.
## A placement's optional "related" says what it hangs from or lies on.
## Its optional "knowledge" list is what Wilson believes when the run begins: that an
## action relieves a need (KnowledgeRecordLoader).


func load_json(json_text: String) -> MutationResult:
	var parsed = JSON.parse_string(json_text)
	if not (parsed is Dictionary):
		return MutationResult.failure(&"invalid_scenario_json", ["Scenario layout must decode to a Dictionary"])
	return load_dictionary(parsed)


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
	return MutationResult.success(&"scenario_layout_loaded", DeterministicScenarioDefinition.new(
		StringName(scenario["name"]),
		int(scenario["gameplay_seed"]),
		simulation
	))


## The authored [x, y], or null when it is not one.
static func point_of(value):
	if not (value is Array) or value.size() != 2 or not value.all(func(part): return (part is float or part is int) and is_finite(part)):
		return null
	return Vector2(value[0], value[1])


func _shape_failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_scenario_shape", [message])
