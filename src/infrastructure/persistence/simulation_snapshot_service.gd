class_name SimulationSnapshotService
extends RefCounted

const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const EpistemicGraphProjection = preload("res://src/domain/cognition/epistemic_graph_projection.gd")
const DomainValueCodec = preload("res://src/infrastructure/persistence/domain_value_codec.gd")
const RestoredSimulationState = preload("res://src/infrastructure/persistence/restored_simulation_state.gd")
const SimulationSnapshotBootstrapDecoder = preload("res://src/infrastructure/persistence/simulation_snapshot_bootstrap_decoder.gd")
const SimulationOwnerSections = preload("res://src/infrastructure/persistence/simulation_owner_sections.gd")
const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")

const SCHEMA_VERSION := 29

var _codec


func _init(codec = null) -> void:
	_codec = codec if codec != null else DomainValueCodec.new()


## The same capture, naming every store by the owner set that holds it: a fresh
## SimulationOwnerSet or a RestoredSimulationState.
func capture_owners(owners) -> Dictionary:
	assert(owners != null, "capture_owners requires an owner set")
	var held := {}
	for section in SimulationOwnerSections.all():
		# The two sets may name an owner differently.
		held[section.owner] = owners.get(section.owner if section.owner in owners else section.restored_as)
	return _capture_held(held)


func capture(
	entity_store,
	relation_store,
	wilson_world_state,
	belief_store,
	intention_store,
	drive_state = null,
	project_store = null,
	association_store = null,
	habit_store = null,
	episode_store = null,
	presence_relationship = null,
	environment_state = null,
	dynamic_process_store = null,
	actor_state_store = null,
	wilson_body_state = null,
	actor_relationship_store = null,
	run_random = null,
	trait_profile = null,
	experience_ledger = null,
	emotion_store = null,
	suspicion_store = null,
	project_idea_store = null,
	stimulus_store = null
) -> Dictionary:
	assert(entity_store != null, "capture requires EntityStore")
	assert(relation_store != null, "capture requires WorldRelationStore")
	assert(wilson_world_state != null, "capture requires WilsonWorldState")
	assert(belief_store != null, "capture requires BeliefStore")
	assert(intention_store != null, "capture requires CurrentIntentionStore")
	return _capture_held({
		&"entities": entity_store,
		&"relations": relation_store,
		&"wilson_world_state": wilson_world_state,
		&"beliefs": belief_store,
		&"current_intention": intention_store,
		&"drives": drive_state,
		&"projects": project_store,
		&"associations": association_store,
		&"habits": habit_store,
		&"episodes": episode_store,
		&"presence": presence_relationship,
		&"environment": environment_state,
		&"dynamic_processes": dynamic_process_store,
		&"actors": actor_state_store,
		&"wilson_body_state": wilson_body_state,
		&"actor_relationships": actor_relationship_store,
		&"run_random": run_random,
		&"traits": trait_profile,
		&"experience": experience_ledger,
		&"emotions": emotion_store,
		&"suspicions": suspicion_store,
		&"project_ideas": project_idea_store,
		&"stimuli": stimulus_store,
	})


## owner name -> owner; a missing one is captured empty.
func _capture_held(held: Dictionary) -> Dictionary:
	var snapshot := {"schema_version": SCHEMA_VERSION}
	for section in SimulationOwnerSections.all():
		var owner = held.get(section.owner)
		if owner == null:
			owner = section.empty.call()
		snapshot.merge(section.capture.call(owner, _codec))
	return snapshot


## need_set is the content's needs; null means the core needs.
func restore(snapshot: Dictionary, need_set = null):
	assert(int(snapshot.get("schema_version", -1)) == SCHEMA_VERSION, "Unsupported simulation snapshot schema")
	var context := {}
	var definition = SimulationSnapshotBootstrapDecoder.new(_codec).decode(snapshot, need_set, context)
	var owner_result = SimulationOwnerBootstrapper.new().bootstrap(definition, context["run_random"], need_set)
	assert(owner_result.ok, "Failed to restore core simulation owners: %s" % str(owner_result.diagnostics))
	var restored = RestoredSimulationState.new()
	for section in SimulationOwnerSections.all():
		restored.set(section.restored_as, owner_result.owners.get(section.owner))
	restored.epistemic_projection = EpistemicGraphProjection.new()
	restored.epistemic_projection.rebuild(restored.beliefs)
	return restored
