class_name ScenarioLayoutLoader
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const DeterministicScenarioDefinition = preload("res://src/application/bootstrap/deterministic_scenario_definition.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const ActorStateBootstrapSeed = preload("res://src/application/bootstrap/actor_state_bootstrap_seed.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const CapabilityCatalog = preload("res://src/domain/content/capability_catalog.gd")

const KNOWLEDGE_KEYS: Array[String] = ["action", "need", "confidence", "expected_relief", "role", "capability"]

const SCHEMA_VERSION := 1

## Authored starting layout: which entities exist where, and Wilson's place, read from the
## "scenario" section of a content file. Definitions come from ContentPackLoader; the result
## is a plain bootstrap input that must still enter through DeterministicScenarioBootstrapService.
## Its optional "knowledge" list is what Wilson believes when the run begins: that an
## action relieves a need, in itself or with whatever shows a capability in a role.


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
	var entity_seeds: Array = []
	var actor_seeds: Array = []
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
		if record.has("actor"):
			actor_seeds.append(ActorStateBootstrapSeed.new(
				RuntimeWorldRef.entity(DomainId.entity(StringName(record["id"]))), StringName(record["actor"]),
				StringName(record.get("mode", "idle"))
			))
	var knowledge := _load_knowledge(scenario.get("knowledge", []))
	if not knowledge.ok:
		return knowledge
	var simulation = SimulationBootstrapDefinition.new(DomainId.place(StringName(scenario["wilson_place"])), entity_seeds)
	simulation.knowledge = knowledge.value
	simulation.actor_state_seeds = actor_seeds
	return MutationResult.success(&"scenario_layout_loaded", DeterministicScenarioDefinition.new(
		StringName(scenario["name"]),
		int(scenario["gameplay_seed"]),
		simulation
	))


func _load_knowledge(records) -> MutationResult:
	if not (records is Array):
		return _shape_failure("scenario knowledge must be an Array")
	var result: Array = []
	for record in records:
		if not (record is Dictionary) or not record.has_all(["action", "need", "confidence", "expected_relief"]) \
				or record.has("role") != record.has("capability") \
				or record.keys().any(func(key): return not KNOWLEDGE_KEYS.has(String(key))):
			return _shape_failure("knowledge requires action, need, confidence, expected_relief and optionally role with capability")
		for key in ["confidence", "expected_relief"]:
			var number = record[key]
			if not (number is int or number is float) or not (float(number) > 0.0 and float(number) <= 1.0):
				return _shape_failure("knowledge %s must be within (0,1]" % key)
		if record.has("capability") and not CapabilityCatalog.is_known(StringName(record["capability"])):
			return _shape_failure("knowledge names an unknown capability: %s" % record["capability"])
		result.append({
			"action": StringName(record["action"]), "need": StringName(record["need"]),
			"confidence": float(record["confidence"]), "expected_relief": float(record["expected_relief"]),
			"role": StringName(record.get("role", "")), "capability": StringName(record.get("capability", "")),
		})
	return MutationResult.success(&"knowledge_loaded", result)


func _shape_failure(message: String) -> MutationResult:
	return MutationResult.failure(&"invalid_scenario_shape", [message])
