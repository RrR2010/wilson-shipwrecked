class_name SimulationSnapshotService
extends RefCounted

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const EnvironmentState = preload("res://src/domain/world/environment_state.gd")
const DynamicProcessStore = preload("res://src/domain/world/dynamic_process_store.gd")
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const ProjectIdeaStore = preload("res://src/domain/cognition/project_idea_store.gd")
const ActorStateStore = preload("res://src/domain/actors/actor_state_store.gd")
const ActorRelationshipStore = preload("res://src/domain/actors/actor_relationship_store.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const AssociationStore = preload("res://src/domain/cognition/association_store.gd")
const HabitStore = preload("res://src/domain/cognition/habit_store.gd")
const EpisodeStore = preload("res://src/domain/cognition/episode_store.gd")
const PresenceRelationship = preload("res://src/domain/cognition/presence_relationship.gd")
const ProjectStore = preload("res://src/domain/projects/project_store.gd")
const EpistemicGraphProjection = preload("res://src/domain/cognition/epistemic_graph_projection.gd")
const DomainValueCodec = preload("res://src/infrastructure/persistence/domain_value_codec.gd")
const RestoredSimulationState = preload("res://src/infrastructure/persistence/restored_simulation_state.gd")
const SimulationSnapshotBootstrapDecoder = preload("res://src/infrastructure/persistence/simulation_snapshot_bootstrap_decoder.gd")
const SimulationOwnerBootstrapper = preload("res://src/application/bootstrap/simulation_owner_bootstrapper.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")

const SCHEMA_VERSION := 26

var _codec


func _init(codec = null) -> void:
	_codec = codec if codec != null else DomainValueCodec.new()


## The same capture, naming every store by the owner set that holds it: a fresh
## SimulationOwnerSet or a RestoredSimulationState.
func capture_owners(owners) -> Dictionary:
	assert(owners != null, "capture_owners requires an owner set")
	# They name the body differently.
	var body = owners.wilson_body_state if "wilson_body_state" in owners else owners.wilson_body
	return capture(
		owners.entities, owners.relations, owners.wilson_world_state, owners.beliefs, owners.current_intention,
		owners.drives, owners.projects, owners.associations, owners.habits, owners.episodes, owners.presence,
		owners.environment, owners.dynamic_processes, owners.actors, body,
		owners.actor_relationships, owners.run_random, owners.traits, owners.experience, owners.emotions,
		owners.suspicions, owners.project_ideas
	)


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
	project_idea_store = null
) -> Dictionary:
	assert(entity_store != null, "capture requires EntityStore")
	assert(relation_store != null, "capture requires WorldRelationStore")
	assert(wilson_world_state != null, "capture requires WilsonWorldState")
	assert(belief_store != null, "capture requires BeliefStore")
	assert(intention_store != null, "capture requires CurrentIntentionStore")
	var drives = drive_state if drive_state != null else DriveState.new()
	var projects = project_store if project_store != null else ProjectStore.new()
	var associations = association_store if association_store != null else AssociationStore.new()
	var habits = habit_store if habit_store != null else HabitStore.new()
	var episodes = episode_store if episode_store != null else EpisodeStore.new()
	var presence = presence_relationship if presence_relationship != null else PresenceRelationship.new()
	var environment = environment_state if environment_state != null else EnvironmentState.new()
	var dynamic_processes = dynamic_process_store if dynamic_process_store != null else DynamicProcessStore.new()
	var actors = actor_state_store if actor_state_store != null else ActorStateStore.new()
	var actor_relationships = actor_relationship_store if actor_relationship_store != null else ActorRelationshipStore.new()
	var body_vitality: float = 1.0 if wilson_body_state == null else float(wilson_body_state.vitality)
	var randomness = run_random if run_random != null else RunRandomState.new()
	return {
		"schema_version": SCHEMA_VERSION,
		"entities": _capture_entities(entity_store),
		"relations": _capture_relations(relation_store),
		"wilson_world": {"place_id": _codec.encode(wilson_world_state.place_id), "point": _point(wilson_world_state.point)},
		"wilson_body": {"vitality": body_vitality},
		"beliefs": _capture_beliefs(belief_store),
		"current_intention": _capture_intention(intention_store),
		"wants": _capture_wants(intention_store),
		"drives": _capture_drives(drives),
		"felt_needs": drives.felt_needs().map(func(need_id): return String(need_id)),
		"projects": _capture_projects(projects),
		"project_ideas": _capture_project_ideas(project_idea_store if project_idea_store != null else ProjectIdeaStore.new()),
		"associations": _capture_associations(associations),
		"habits": _capture_habits(habits),
		"episodes": _capture_episodes(episodes),
		"presence": _capture_presence(presence),
		"environment": _capture_environment(environment),
		"dynamic_processes": _capture_dynamic_processes(dynamic_processes),
		"actors": _capture_actors(actors),
		"site_waits": actors.site_waits().map(func(record): return {
			"site": _codec.encode(record["site"]), "wait": record["wait"],
		}),
		"actor_relationships": _capture_actor_relationships(actor_relationships),
		"run_random": _capture_run_random(randomness),
		"traits": null if trait_profile == null else trait_profile.to_record(),
		"experience": (experience_ledger if experience_ledger != null else ExperienceLedger.new()).to_record(),
		"emotions": [] if emotion_store == null else _capture_emotions(emotion_store),
		"suspicions": _capture_suspicions(suspicion_store if suspicion_store != null else SuspicionStore.new()),
	}


## need_set is the content's needs; null means the core needs.
func restore(snapshot: Dictionary, need_set = null):
	assert(int(snapshot.get("schema_version", -1)) == SCHEMA_VERSION, "Unsupported simulation snapshot schema")
	var definition = SimulationSnapshotBootstrapDecoder.new(_codec).decode(snapshot, need_set)
	var run_random = _decode_run_random(snapshot)
	var owner_result = SimulationOwnerBootstrapper.new().bootstrap(definition, run_random, need_set)
	assert(owner_result.ok, "Failed to restore core simulation owners: %s" % str(owner_result.diagnostics))
	var owners = owner_result.owners
	var entities = owners.entities
	var relations = owners.relations
	var wilson_world_state = owners.wilson_world_state
	var wilson_body = owners.wilson_body_state
	var beliefs = owners.beliefs
	var intention_store = owners.current_intention
	var drives = owners.drives
	var projects = owners.projects
	var associations = owners.associations
	var habits = owners.habits
	var episodes = owners.episodes
	var presence = owners.presence
	var environment = owners.environment
	var dynamic_processes = owners.dynamic_processes
	var actors = owners.actors
	var actor_relationships = owners.actor_relationships
	var restored_run_random = owners.run_random

	var epistemic_projection = EpistemicGraphProjection.new()
	epistemic_projection.rebuild(beliefs)
	var restored = RestoredSimulationState.new(
		entities,
		relations,
		wilson_world_state,
		wilson_body,
		beliefs,
		intention_store,
		drives,
		projects,
		associations,
		habits,
		episodes,
		presence,
		environment,
		dynamic_processes,
		actors,
		actor_relationships,
		epistemic_projection,
		restored_run_random,
		owners.traits,
		owners.experience,
		owners.emotions
	)
	restored.suspicions = owners.suspicions
	restored.project_ideas = owners.project_ideas
	return restored


## The run seed is a 64-bit integer that JSON numbers cannot always carry exactly,
## so it is persisted as a decimal string.
func _capture_run_random(run_random) -> Dictionary:
	return {
		"run_seed": str(run_random.run_seed),
		"decision_number": run_random.decision_number,
	}


func _decode_run_random(snapshot: Dictionary):
	var record = snapshot.get("run_random")
	assert(record is Dictionary and record.has("run_seed") and record.has("decision_number"), "Snapshot missing run random state")
	return RunRandomState.new(String(record["run_seed"]).to_int(), int(record["decision_number"]))


func _capture_entities(entity_store) -> Array:
	var result: Array = []
	for entity in entity_store.snapshot_entries():
		result.append({
			"id": _codec.encode(entity.id),
			"type_id": _codec.encode(entity.type_id),
			"place_id": _codec.encode(entity.place_id),
			"point": _point(entity.point),
			"lifecycle": entity.lifecycle,
			"quantity": _codec.encode(entity.quantity),
			"state_overrides": _codec.encode(entity.state_overrides()),
		})
	return result


func _point(point):
	return null if point == null else [point.x, point.y]


func _capture_relations(relation_store) -> Array:
	var result: Array = []
	for relation in relation_store.snapshot_entries():
		result.append({
			"relation_type": _codec.encode(relation.relation_type),
			"subject": _codec.encode(relation.subject),
			"object": _codec.encode(relation.object),
			"qualifier": _codec.encode(relation.qualifier),
		})
	return result


func _capture_beliefs(belief_store) -> Array:
	var result: Array = []
	for entry in belief_store.snapshot_entries():
		result.append({
			"claim": _codec.encode(entry.proposition.claim),
			"confidence": entry.confidence,
			"evidence_count": entry.evidence_count,
			"last_source_execution_id": String(entry.last_source_execution_id),
			"last_modality": String(entry.last_modality),
			"observed_age": entry.observed_age,
			"missing": entry.missing,
			"searched": entry.searched.duplicate(),
			"point": _point(entry.point),
		})
	return result


func _capture_wants(intention_store) -> Array:
	return intention_store.snapshot_entries()["wants"].map(func(want): return {
		"intention_id": _codec.encode(want.intention_id),
		"bindings": _encode_binding(want.bindings),
		"reason": String(want.reason),
		"strength": want.strength,
		"age": want.age,
		"facts": want.facts.duplicate(),
	})


func _capture_emotions(emotion_store) -> Array:
	return emotion_store.snapshot_entries().map(func(state): return {
		"emotion": String(state.emotion),
		"appraisal": String(state.appraisal),
		"peak": state.peak,
		"age": state.age,
		"fade": state.fade,
		"subject": null if state.subject == null else _codec.encode(state.subject),
		"kind": String(state.kind),
		"action": String(state.action),
		"harm": state.harm,
		"answered": state.answered,
	})


func _capture_intention(intention_store):
	if not intention_store.has_current():
		return null
	var current = intention_store.current()
	return {
		"intention_id": _codec.encode(current.intention_id),
		"bindings": _encode_binding(current.bindings),
		"selected_step_id": String(current.selected_step_id),
		"steps": current.steps.map(_capture_step),
		"step_elapsed": current.step_elapsed,
	}


func _capture_step(step) -> Dictionary:
	return {
		"kind": step.kind,
		"role": String(step.role_name),
		"resolution_id": String(step.resolution_id),
		"time_limit": step.time_limit,
	}


func _capture_drives(drive_state) -> Dictionary:
	var result: Dictionary = {}
	for drive_id in drive_state.need_ids():
		result[String(drive_id)] = drive_state.value(drive_id)
	return result


func _capture_projects(project_store) -> Array:
	var result: Array = []
	for project in project_store.snapshot_entries():
		result.append({
			"id": _codec.encode(project.id),
			"definition_id": _codec.encode(project.definition_id),
			"lifecycle": project.lifecycle,
			"subject_bindings": _encode_binding(project.subject_bindings),
			"contribution_count": project.contribution_count,
			"interest": project.interest,
			"idle_seconds": project.idle_seconds,
			"revive_wait": project.revive_wait,
			"slots_held": project.slots_held.map(func(slot_id): return String(slot_id)),
			"away_from_site": project.away_from_site,
			"setbacks": project.setbacks,
		})
	return result


func _capture_project_ideas(store) -> Dictionary:
	return {"wait": store.wait, "ideas": store.snapshot_entries().map(func(idea): return {
		"definition_id": _codec.encode(idea.definition_id),
		"inspiration": _codec.encode(idea.inspiration),
		"status": idea.status,
		"failures": idea.failures,
		"guesses": _named(idea.guesses),
		"tried": _named(idea.tried),
	})}


func _named(by_slot: Dictionary) -> Dictionary:
	var result := {}
	for slot_id in by_slot:
		result[String(slot_id)] = by_slot[slot_id]
	return result


func _capture_associations(association_store) -> Array:
	var result: Array = []
	for entry in association_store.snapshot_entries():
		result.append({
			"subject": _codec.encode(entry["subject"]),
			"valence": entry["valence"],
			"attachment": entry["attachment"],
			"evidence_count": entry["evidence_count"],
			"last_source_execution_id": String(entry["last_source_execution_id"]),
		})
	return result


func _capture_habits(habit_store) -> Array:
	var result: Array = []
	for entry in habit_store.snapshot_entries():
		result.append({
			"cue_id": String(entry["cue_id"]),
			"intention_id": _codec.encode(entry["intention_id"]),
			"bindings": _encode_binding(entry["bindings"]),
			"strength": entry["strength"],
			"evidence_count": entry["evidence_count"],
			"last_source_execution_id": String(entry["last_source_execution_id"]),
		})
	return result


func _capture_episodes(episode_store) -> Array:
	var result: Array = []
	for entry in episode_store.snapshot_entries():
		result.append({
			"claim": _codec.encode(entry["claim"]),
			"importance": entry["importance"],
			"source_execution_id": String(entry["source_execution_id"]),
			"modality": String(entry["modality"]),
			"sequence": entry["sequence"],
		})
	return result


func _capture_presence(presence) -> Dictionary:
	return {
		"presence_belief": presence.presence_belief,
		"trust": presence.trust,
		"dependency": presence.dependency,
		"evidence_count": presence.evidence_count,
		"last_source_execution_id": String(presence.last_source_execution_id),
	}


func _capture_environment(environment) -> Dictionary:
	return {
		"weather": String(environment.weather),
		"daylight_phase": String(environment.daylight_phase),
		"weather_elapsed": environment.weather_elapsed,
		"weather_planned_duration": environment.weather_planned_duration,
		"weather_transition_index": environment.weather_transition_index,
	}


func _capture_dynamic_processes(dynamic_process_store) -> Array:
	var result: Array = []
	for process in dynamic_process_store.snapshot_entries():
		result.append({
			"id": String(process.id),
			"definition_id": String(process.definition_id),
			"subject": _codec.encode(process.subject),
			"lifecycle": process.lifecycle,
			"elapsed": process.elapsed,
		})
	return result


func _capture_actors(actor_state_store) -> Array:
	var result: Array = []
	for state in actor_state_store.snapshot_entries():
		result.append({
			"actor": _codec.encode(state.actor),
			"profile_id": String(state.profile_id),
			"mode": String(state.mode),
			"decision_cooldown": state.decision_cooldown,
			"last_rule_id": String(state.last_rule_id),
			"act_cooldown": state.act_cooldown,
			"act_count": state.act_count,
		})
	return result


func _capture_suspicions(store) -> Dictionary:
	var entries: Array = []
	for entry in store.snapshot_entries()["entries"]:
		entries.append({
			"subject": _codec.encode(entry.subject),
			"anomaly": String(entry.anomaly),
			"cause": String(entry.cause),
			"actor": null if entry.actor == null else _codec.encode(entry.actor),
			"confidence": entry.confidence,
			"confirmed": entry.confirmed,
		})
	var actors: Array = []
	for record in store.snapshot_entries()["actors"]:
		actors.append({"actor": _codec.encode(record["actor"]), "takes": record["takes"]})
	return {"formed": store.formed, "entries": entries, "actors": actors}


func _capture_actor_relationships(actor_relationship_store) -> Array:
	var result: Array = []
	for entry in actor_relationship_store.snapshot_entries():
		result.append({
			"actor": _codec.encode(entry["actor"]),
			"subject": _codec.encode(entry["subject"]),
			"affinity": entry["affinity"],
			"evidence_count": entry["evidence_count"],
			"last_source_execution_id": String(entry["last_source_execution_id"]),
		})
	return result


func _encode_binding(binding) -> Array:
	var result: Array = []
	for role_name in binding.role_names():
		result.append({
			"role": String(role_name),
			"subject": _codec.encode(binding.get_subject(role_name)),
		})
	return result


func _decode_binding(records: Array):
	var binding = RoleBinding.new()
	for record in records:
		binding.bind(StringName(record["role"]), _codec.decode(record["subject"]))
	return binding
