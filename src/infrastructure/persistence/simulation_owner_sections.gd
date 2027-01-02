class_name SimulationOwnerSections
extends RefCounted

## The registry of the state owners a simulation snapshot holds. Each owner is
## registered here once, with how it is written and how it is read back, and is
## then captured and restored. A test fails for an owner that is not registered.
##
## The list order is the order of capture and of decoding. Owners are built by
## SimulationOwnerBootstrapper, which every run, load and fixture goes through: a
## section decodes into a SimulationBootstrapDefinition and never builds a store.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")
const Pursuit = preload("res://src/domain/cognition/pursuit.gd")
const EmotionState = preload("res://src/domain/cognition/emotion_state.gd")
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const ProjectIdeaStore = preload("res://src/domain/cognition/project_idea_store.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const AssociationStore = preload("res://src/domain/cognition/association_store.gd")
const HabitStore = preload("res://src/domain/cognition/habit_store.gd")
const EpisodeStore = preload("res://src/domain/cognition/episode_store.gd")
const PresenceRelationship = preload("res://src/domain/cognition/presence_relationship.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const ProjectStore = preload("res://src/domain/projects/project_store.gd")
const StimulusStore = preload("res://src/domain/world/stimulus_store.gd")
const HappeningStore = preload("res://src/domain/world/happening_store.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const EnvironmentState = preload("res://src/domain/world/environment_state.gd")
const DynamicProcessStore = preload("res://src/domain/world/dynamic_process_store.gd")
const ActorStateStore = preload("res://src/domain/actors/actor_state_store.gd")
const ActorRelationshipStore = preload("res://src/domain/actors/actor_relationship_store.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const BeliefBootstrapSeed = preload("res://src/application/bootstrap/belief_bootstrap_seed.gd")
const IntentionBootstrapSeed = preload("res://src/application/bootstrap/intention_bootstrap_seed.gd")
const ProjectBootstrapSeed = preload("res://src/application/bootstrap/project_bootstrap_seed.gd")
const AssociationBootstrapSeed = preload("res://src/application/bootstrap/association_bootstrap_seed.gd")
const HabitBootstrapSeed = preload("res://src/application/bootstrap/habit_bootstrap_seed.gd")
const EpisodeMemory = preload("res://src/domain/cognition/episode_memory.gd")
const EpisodeBootstrapSeed = preload("res://src/application/bootstrap/episode_bootstrap_seed.gd")
const PresenceBootstrapSeed = preload("res://src/application/bootstrap/presence_bootstrap_seed.gd")
const DynamicProcessBootstrapSeed = preload("res://src/application/bootstrap/dynamic_process_bootstrap_seed.gd")
const ActorStateBootstrapSeed = preload("res://src/application/bootstrap/actor_state_bootstrap_seed.gd")
const ActorRelationshipBootstrapSeed = preload("res://src/application/bootstrap/actor_relationship_bootstrap_seed.gd")

## Owner stores persisted by another snapshot service.
const PERSISTED_ELSEWHERE := {
	"res://src/domain/director/director_state_store.gd": "DirectorPlayerSnapshotService",
}


class Section:
	extends RefCounted
	## Property name in SimulationOwnerSet, and in RestoredSimulationState.
	var owner: StringName
	var restored_as: StringName
	## The snapshot keys this owner writes.
	var keys: Array[String]
	## (owner, codec) -> {key: value}
	var capture: Callable
	## (snapshot, definition, codec, context) -> void
	var decode: Callable
	## () -> the empty owner captured when a caller has none; may give null.
	var empty: Callable

	func _init(p_owner: StringName, p_keys: Array[String], p_capture: Callable, p_decode: Callable, p_empty: Callable, p_restored_as: StringName = &"") -> void:
		owner = p_owner
		restored_as = p_owner if p_restored_as == &"" else p_restored_as
		keys = p_keys
		capture = p_capture
		decode = p_decode
		empty = p_empty


static func all() -> Array:
	var none := func(): return null
	return [
		Section.new(&"entities", ["entities"], _capture_entities, _decode_entities, none),
		Section.new(&"relations", ["relations"], _capture_relations, _decode_relations, none),
		Section.new(&"wilson_world_state", ["wilson_world"], _capture_wilson_world, _decode_wilson_world, none),
		Section.new(&"wilson_body_state", ["wilson_body"], _capture_wilson_body, _decode_wilson_body, none, &"wilson_body"),
		Section.new(&"beliefs", ["beliefs"], _capture_beliefs, _decode_beliefs, none),
		Section.new(&"current_intention", ["current_intention", "wants", "pursuit"], _capture_intentions, _decode_intentions, none),
		Section.new(&"drives", ["drives", "felt_needs", "relief_under_way"], _capture_drives, _decode_drives, DriveState.new),
		Section.new(&"projects", ["projects"], _capture_projects, _decode_projects, ProjectStore.new),
		Section.new(&"project_ideas", ["project_ideas"], _capture_project_ideas, _decode_project_ideas, ProjectIdeaStore.new),
		Section.new(&"associations", ["associations"], _capture_associations, _decode_associations, AssociationStore.new),
		Section.new(&"habits", ["habits"], _capture_habits, _decode_habits, HabitStore.new),
		Section.new(&"episodes", ["episodes", "episode_mind"], _capture_episodes, _decode_episodes, EpisodeStore.new),
		Section.new(&"presence", ["presence"], _capture_presence, _decode_presence, PresenceRelationship.new),
		Section.new(&"environment", ["environment"], _capture_environment, _decode_environment, EnvironmentState.new),
		Section.new(&"dynamic_processes", ["dynamic_processes"], _capture_dynamic_processes, _decode_dynamic_processes, DynamicProcessStore.new),
		Section.new(&"actors", ["actors", "site_waits"], _capture_actors, _decode_actors, ActorStateStore.new),
		Section.new(&"actor_relationships", ["actor_relationships"], _capture_actor_relationships, _decode_actor_relationships, ActorRelationshipStore.new),
		Section.new(&"run_random", ["run_random"], _capture_run_random, _decode_run_random, RunRandomState.new),
		Section.new(&"traits", ["traits"], _capture_traits, _decode_traits, none),
		Section.new(&"experience", ["experience"], _capture_experience, _decode_experience, ExperienceLedger.new),
		Section.new(&"emotions", ["emotions"], _capture_emotions, _decode_emotions, none),
		Section.new(&"suspicions", ["suspicions"], _capture_suspicions, _decode_suspicions, SuspicionStore.new),
		Section.new(&"stimuli", ["stimuli"], _capture_stimuli, _decode_stimuli, StimulusStore.new),
		Section.new(&"happenings", ["happenings"], _capture_happenings, _decode_happenings, HappeningStore.new),
		Section.new(&"attention", ["attention"], _capture_attention, _decode_attention, AttentionStore.new),
	]


static func _capture_entities(store, codec) -> Dictionary:
	var result: Array = []
	for entity in store.snapshot_entries():
		result.append({
			"id": codec.encode(entity.id),
			"type_id": codec.encode(entity.type_id),
			"place_id": codec.encode(entity.place_id),
			"point": _point(entity.point),
			"lifecycle": entity.lifecycle,
			"quantity": codec.encode(entity.quantity),
			"state_overrides": codec.encode(entity.state_overrides()),
		})
	return {"entities": result}


static func _decode_entities(snapshot: Dictionary, definition, codec, _context: Dictionary) -> void:
	for record in snapshot.get("entities", []):
		definition.entity_seeds.append(EntityBootstrapSeed.new(codec.decode(record["id"]), codec.decode(record["type_id"]), codec.decode(record["place_id"]), int(record["lifecycle"]), codec.decode(record["state_overrides"]), codec.decode(record["quantity"])))
		definition.entity_seeds.back().point = _read_point(record["point"])


static func _capture_relations(relation_store, codec) -> Dictionary:
	var result: Array = []
	for relation in relation_store.snapshot_entries():
		result.append({
			"relation_type": codec.encode(relation.relation_type),
			"subject": codec.encode(relation.subject),
			"object": codec.encode(relation.object),
			"qualifier": codec.encode(relation.qualifier),
		})
	return {"relations": result}


static func _decode_relations(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("relations", []):
		definition.relation_seeds.append(RelationBootstrapSeed.new(codec.decode(record["relation_type"]), codec.decode(record["subject"]), codec.decode(record["object"]), codec.decode(record["qualifier"])))


static func _capture_wilson_world(state, codec) -> Dictionary:
	return {"wilson_world": {"place_id": codec.encode(state.place_id), "point": _point(state.point)}}


static func _decode_wilson_world(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	definition.wilson_point = _read_point(snapshot["wilson_world"]["point"])


static func _capture_wilson_body(body, _codec) -> Dictionary:
	return {"wilson_body": {"vitality": 1.0 if body == null else float(body.vitality)}}


static func _decode_wilson_body(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	var record = snapshot.get("wilson_body")
	assert(record is Dictionary and record.has("vitality"), "Snapshot missing Wilson body state")
	definition.wilson_body_vitality = float(record["vitality"])


static func _capture_beliefs(belief_store, codec) -> Dictionary:
	var result: Array = []
	for entry in belief_store.snapshot_entries():
		result.append({
			"claim": codec.encode(entry.proposition.claim),
			"confidence": entry.confidence,
			"evidence_count": entry.evidence_count,
			"last_source_execution_id": String(entry.last_source_execution_id),
			"last_modality": String(entry.last_modality),
			"observed_age": entry.observed_age,
			"missing": entry.missing,
			"searched": entry.searched.duplicate(),
			"point": _point(entry.point),
		})
	return {"beliefs": result}


static func _decode_beliefs(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("beliefs", []):
		definition.belief_seeds.append(BeliefBootstrapSeed.new(BeliefProposition.new(codec.decode(record["claim"])), float(record["confidence"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", "")), StringName(record.get("last_modality", "")), float(record.get("observed_age", 0.0)), bool(record.get("missing", false)), record.get("searched", [])))
		definition.belief_seeds.back().point = _read_point(record["point"])


static func _capture_intentions(store, codec) -> Dictionary:
	var current = null
	if store.has_current():
		var held = store.current()
		current = {
			"intention_id": codec.encode(held.intention_id),
			"bindings": _encode_binding(held.bindings, codec),
			"selected_step_id": String(held.selected_step_id),
			"steps": held.steps.map(func(step): return {
				"kind": step.kind,
				"role": String(step.role_name),
				"resolution_id": String(step.resolution_id),
				"time_limit": step.time_limit,
			}),
			"step_elapsed": held.step_elapsed,
		}
	var after = store.pursuit()
	return {
		"pursuit": null if after == null else {
			"condition": String(after.condition), "source": String(after.source), "age": after.age, "failures": after.failures,
			"act": String(after.act), "sought": after.sought.duplicate(),
			"returns_to": null if after.returns_to == null else {
				"condition": String(after.returns_to["condition"]), "source": String(after.returns_to["source"]), "left": after.returns_to["left"],
			},
		},
		"current_intention": current,
		"wants": store.snapshot_entries()["wants"].map(func(want): return {
			"intention_id": codec.encode(want.intention_id),
			"bindings": _encode_binding(want.bindings, codec),
			"reason": String(want.reason),
			"strength": want.strength,
			"age": want.age,
			"facts": want.facts.duplicate(),
		}),
	}


static func _decode_intentions(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	var intention_record = snapshot.get("current_intention")
	if intention_record != null:
		var steps: Array = []
		for record in intention_record["steps"]:
			steps.append(ActivityStep.new(int(record["kind"]), StringName(record["role"]), StringName(record["resolution_id"]), float(record["time_limit"])))
		definition.intention_seed = IntentionBootstrapSeed.new(codec.decode(intention_record["intention_id"]), _decode_binding(intention_record["bindings"], codec), StringName(intention_record["selected_step_id"]), steps, float(intention_record["step_elapsed"]))
	assert(snapshot.get("wants") is Array, "Snapshot missing agenda wants")
	for record in snapshot["wants"]:
		definition.want_seeds.append(AgendaWant.new(
			codec.decode(record["intention_id"]), _decode_binding(record["bindings"], codec), StringName(record["reason"]),
			float(record["strength"]), record["facts"], float(record["age"])
		))
	assert(snapshot.has("pursuit"), "Snapshot missing what he is after")
	var held = snapshot["pursuit"]
	if held != null:
		var pursuit = Pursuit.new(StringName(held["condition"]), StringName(held["source"]))
		pursuit.age = float(held["age"])
		pursuit.failures = int(held["failures"])
		pursuit.act = StringName(held["act"])
		pursuit.sought = Array(held["sought"]).duplicate()
		if held["returns_to"] != null:
			var before: Dictionary = held["returns_to"]
			pursuit.returns_to = {"condition": StringName(before["condition"]), "source": StringName(before["source"]), "left": float(before["left"])}
		definition.pursuit = pursuit


static func _capture_drives(drives, _codec) -> Dictionary:
	var values: Dictionary = {}
	for drive_id in drives.need_ids():
		values[String(drive_id)] = drives.value(drive_id)
	return {"drives": values, "felt_needs": drives.felt_needs().map(func(need_id): return String(need_id)),
		"relief_under_way": {"need": String(drives.relief_need()), "acts": drives.relief_acts()}}


static func _decode_drives(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	var record = snapshot.get("drives")
	assert(record is Dictionary, "Snapshot missing Wilson drive state")
	var needs = context["needs"]
	assert(record.size() == needs.ids().size(), "Drive snapshot does not match the content's needs")
	for drive_id in needs.ids():
		var key: String = String(drive_id)
		assert(record.has(key), "Drive snapshot missing %s" % key)
		definition.drive_values[drive_id] = float(record[key])
	assert(snapshot.get("felt_needs") is Array, "Snapshot missing felt needs")
	definition.felt_needs = snapshot["felt_needs"].map(func(name): return StringName(name))
	var relief = snapshot.get("relief_under_way")
	assert(relief is Dictionary, "Snapshot missing the relief under way")
	definition.relief_under_way = {"need": StringName(relief["need"]), "acts": int(relief["acts"])}


static func _capture_projects(project_store, codec) -> Dictionary:
	var result: Array = []
	for project in project_store.snapshot_entries():
		result.append({
			"id": codec.encode(project.id),
			"definition_id": codec.encode(project.definition_id),
			"lifecycle": project.lifecycle,
			"subject_bindings": _encode_binding(project.subject_bindings, codec),
			"contribution_count": project.contribution_count,
			"interest": project.interest,
			"idle_seconds": project.idle_seconds,
			"revive_wait": project.revive_wait,
			"met": project.met.map(func(key): return String(key)),
			"parts_set": project.parts_set,
			"ordinal": project.ordinal,
			"away_from_site": project.away_from_site,
			"setbacks": project.setbacks,
			"blocked": project.blocked,
		})
	return {"projects": result}


static func _decode_projects(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("projects", []):
		var seed_record = ProjectBootstrapSeed.new(codec.decode(record["id"]), codec.decode(record["definition_id"]), _decode_binding(record["subject_bindings"], codec), int(record["lifecycle"]), int(record["contribution_count"]))
		seed_record.interest = float(record["interest"])
		seed_record.idle_seconds = float(record["idle_seconds"])
		seed_record.revive_wait = float(record["revive_wait"])
		seed_record.met = record["met"].map(func(key): return StringName(key))
		seed_record.parts_set = int(record["parts_set"])
		seed_record.ordinal = int(record["ordinal"])
		seed_record.away_from_site = bool(record["away_from_site"])
		seed_record.setbacks = int(record["setbacks"])
		seed_record.blocked = bool(record["blocked"])
		definition.project_seeds.append(seed_record)


static func _capture_project_ideas(store, codec) -> Dictionary:
	return {"project_ideas": {"wait": store.wait, "seeds": store.seeds().map(func(left): return [codec.encode(left[0]), codec.encode(left[1])]), "ideas": store.snapshot_entries().map(func(idea): return {
		"definition_id": codec.encode(idea.definition_id),
		"inspiration": codec.encode(idea.inspiration),
		"status": idea.status,
		"failures": idea.failures,
		"untried": idea.untried,
		"guesses": _named(idea.guesses),
		"tried": _named(idea.tried),
	})}}


static func _decode_project_ideas(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	assert(snapshot.get("project_ideas") is Dictionary, "Snapshot missing project ideas")
	var idea_record: Dictionary = snapshot["project_ideas"]
	var ideas: Array = []
	for record in idea_record["ideas"]:
		var idea = ProjectIdeaStore.Idea.new(
			codec.decode(record["definition_id"]), codec.decode(record["inspiration"]), int(record["status"]))
		idea.failures = int(record["failures"])
		idea.untried = float(record["untried"])
		for slot_id in record["guesses"]:
			idea.guesses[StringName(slot_id)] = String(record["guesses"][slot_id])
		for slot_id in record["tried"]:
			idea.tried[StringName(slot_id)] = Array(record["tried"][slot_id]).duplicate()
		ideas.append(idea)
	for left in idea_record["seeds"]:
		definition.dream_seeds.append([codec.decode(left[0]), codec.decode(left[1])])
	definition.project_ideas = {"wait": float(idea_record["wait"]), "ideas": ideas}


static func _capture_associations(association_store, codec) -> Dictionary:
	var result: Array = []
	for entry in association_store.snapshot_entries():
		result.append({
			"subject": codec.encode(entry["subject"]),
			"valence": entry["valence"],
			"attachment": entry["attachment"],
			"evidence_count": entry["evidence_count"],
			"last_source_execution_id": String(entry["last_source_execution_id"]),
		})
	return {"associations": result}


static func _decode_associations(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("associations", []):
		definition.association_seeds.append(AssociationBootstrapSeed.new(codec.decode(record["subject"]), float(record["valence"]), float(record["attachment"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", ""))))


static func _capture_habits(habit_store, codec) -> Dictionary:
	var result: Array = []
	for entry in habit_store.snapshot_entries():
		result.append({
			"cue_id": String(entry["cue_id"]),
			"intention_id": codec.encode(entry["intention_id"]),
			"bindings": _encode_binding(entry["bindings"], codec),
			"strength": entry["strength"],
			"evidence_count": entry["evidence_count"],
			"last_source_execution_id": String(entry["last_source_execution_id"]),
		})
	return {"habits": result}


static func _decode_habits(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("habits", []):
		definition.habit_seeds.append(HabitBootstrapSeed.new(StringName(record["cue_id"]), codec.decode(record["intention_id"]), _decode_binding(record["bindings"], codec), float(record["strength"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", ""))))


static func _capture_episodes(episode_store, codec) -> Dictionary:
	var result: Array = []
	for entry in episode_store.snapshot_entries():
		result.append({
			"claim": codec.encode(entry["claim"]),
			"importance": entry["importance"],
			"source_execution_id": String(entry["source_execution_id"]),
			"modality": String(entry["modality"]),
			"sequence": entry["sequence"],
			"memory": null if entry["memory"] == null else _memory_record(entry["memory"]),
		})
	var mind: Dictionary = episode_store.saved_mind()
	return {"episodes": result, "episode_mind": {
		"clock": mind["clock"], "sequence": mind["sequence"],
		"noticed": mind["noticed"].map(func(subject): return codec.encode(subject)),
		"reminders": mind["reminders"].map(func(held): return {
			"subject": codec.encode(held["subject"]), "emotion": String(held["emotion"]), "calm": held["calm"], "at": held["at"]}),
	}}


static func _memory_record(memory) -> Dictionary:
	var traits: Array = []
	for name in memory.traits:
		traits.append([String(name), memory.traits[name]])
	traits.sort()
	return {
		"emotion": String(memory.emotion), "happening": String(memory.happening), "harm": memory.harm, "felt": memory.felt,
		"traits": traits, "first_level": memory.first_level, "level": memory.level, "kept": String(memory.kept),
		"lived_at": memory.lived_at, "strength": memory.strength, "touched_at": memory.touched_at,
		"recalled_at": memory.recalled_at, "lasting": memory.lasting,
	}


static func _memory_from(record: Dictionary):
	var memory = EpisodeMemory.new()
	memory.emotion = StringName(record["emotion"])
	memory.happening = StringName(record["happening"])
	memory.harm = float(record["harm"])
	memory.felt = float(record["felt"])
	for pair in record["traits"]:
		memory.traits[StringName(pair[0])] = String(pair[1])
	memory.first_level = int(record["first_level"])
	memory.level = int(record["level"])
	memory.kept = StringName(record["kept"])
	memory.lived_at = float(record["lived_at"])
	memory.strength = float(record["strength"])
	memory.touched_at = float(record["touched_at"])
	memory.recalled_at = float(record["recalled_at"])
	memory.lasting = bool(record["lasting"])
	return memory


static func _decode_episodes(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("episodes", []):
		definition.episode_seeds.append(EpisodeBootstrapSeed.new(codec.decode(record["claim"]), float(record["importance"]), StringName(record["source_execution_id"]), StringName(record["modality"]), int(record["sequence"])))
		if record["memory"] != null:
			definition.episode_seeds.back().memory = _memory_from(record["memory"])
	var mind = snapshot.get("episode_mind")
	assert(mind is Dictionary, "Snapshot missing episode mind")
	definition.episode_mind = {
		"clock": float(mind["clock"]), "sequence": int(mind["sequence"]),
		"noticed": mind["noticed"].map(func(subject): return codec.decode(subject)),
		"reminders": mind["reminders"].map(func(held): return {
			"subject": codec.decode(held["subject"]), "emotion": StringName(held["emotion"]), "calm": int(held["calm"]), "at": float(held["at"])}),
	}


static func _capture_presence(presence, codec) -> Dictionary:
	return {"presence": {
		"presence_belief": presence.presence_belief,
		"trust": presence.trust,
		"dependency": presence.dependency,
		"evidence_count": presence.evidence_count,
		"last_source_execution_id": String(presence.last_source_execution_id),
	}}


static func _decode_presence(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	var record = snapshot.get("presence")
	assert(record is Dictionary, "Snapshot missing Presence relationship")
	definition.presence_seed = PresenceBootstrapSeed.new(float(record["presence_belief"]), float(record["trust"]), float(record["dependency"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", "")))


static func _capture_environment(environment, codec) -> Dictionary:
	return {"environment": {
		"weather": String(environment.weather),
		"daylight_phase": String(environment.daylight_phase),
		"day_elapsed": environment.day_elapsed,
		"weather_elapsed": environment.weather_elapsed,
		"weather_planned_duration": environment.weather_planned_duration,
		"weather_transition_index": environment.weather_transition_index,
	}}


static func _decode_environment(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	var record = snapshot.get("environment")
	assert(record is Dictionary, "Snapshot missing environment state")
	assert(record.has("weather_elapsed"), "Snapshot missing procedural weather elapsed")
	assert(record.has("weather_planned_duration"), "Snapshot missing procedural weather planned duration")
	assert(record.has("weather_transition_index"), "Snapshot missing procedural weather transition index")
	definition.environment_weather = StringName(record["weather"])
	definition.environment_daylight_phase = StringName(record["daylight_phase"])
	assert(record.has("day_elapsed"), "Snapshot missing the time lived")
	definition.environment_day_elapsed = float(record["day_elapsed"])
	definition.environment_weather_elapsed = float(record["weather_elapsed"])
	definition.environment_weather_planned_duration = float(record["weather_planned_duration"])
	definition.environment_weather_transition_index = int(record["weather_transition_index"])


static func _capture_dynamic_processes(dynamic_process_store, codec) -> Dictionary:
	var result: Array = []
	for process in dynamic_process_store.snapshot_entries():
		result.append({
			"id": String(process.id),
			"definition_id": String(process.definition_id),
			"subject": codec.encode(process.subject),
			"lifecycle": process.lifecycle,
			"elapsed": process.elapsed,
		})
	return {"dynamic_processes": result}


static func _decode_dynamic_processes(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("dynamic_processes", []):
		definition.dynamic_process_seeds.append(DynamicProcessBootstrapSeed.new(StringName(record["id"]), StringName(record["definition_id"]), codec.decode(record["subject"]), int(record["lifecycle"]), float(record["elapsed"])))


static func _capture_actors(actor_state_store, codec) -> Dictionary:
	var result: Array = []
	for state in actor_state_store.snapshot_entries():
		result.append({
			"actor": codec.encode(state.actor),
			"profile_id": String(state.profile_id),
			"mode": String(state.mode),
			"decision_cooldown": state.decision_cooldown,
			"last_rule_id": String(state.last_rule_id),
			"act_cooldown": state.act_cooldown,
			"act_count": state.act_count,
		})
		# Written only during a walk: content without points never has one.
		if state.walk_to != null:
			result.back()["walk"] = {
				"to": _point(state.walk_to), "act": String(state.walk_act),
				"target": null if state.walk_target == null else codec.encode(state.walk_target),
			}
	return {"actors": result, "site_waits": actor_state_store.site_waits().map(func(record): return {
		"site": codec.encode(record["site"]), "wait": record["wait"],
	})}


static func _decode_actors(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("actors", []):
		var actor_seed = ActorStateBootstrapSeed.new(
			codec.decode(record["actor"]),
			StringName(record["profile_id"]),
			StringName(record["mode"]),
			float(record["decision_cooldown"]),
			StringName(record.get("last_rule_id", ""))
		)
		actor_seed.act_cooldown = float(record["act_cooldown"])
		actor_seed.act_count = int(record["act_count"])
		var walk = record.get("walk")
		if walk != null:
			actor_seed.walk_to = _read_point(walk["to"])
			actor_seed.walk_target = null if walk["target"] == null else codec.decode(walk["target"])
			actor_seed.walk_act = StringName(walk["act"])
		definition.actor_state_seeds.append(actor_seed)
	assert(snapshot.get("site_waits") is Array, "Snapshot missing site waits")
	definition.site_waits = snapshot["site_waits"].map(func(record): return {
		"site": codec.decode(record["site"]), "wait": float(record["wait"]),
	})


static func _capture_actor_relationships(actor_relationship_store, codec) -> Dictionary:
	var result: Array = []
	for entry in actor_relationship_store.snapshot_entries():
		result.append({
			"actor": codec.encode(entry["actor"]),
			"subject": codec.encode(entry["subject"]),
			"affinity": entry["affinity"],
			"evidence_count": entry["evidence_count"],
			"last_source_execution_id": String(entry["last_source_execution_id"]),
		})
	return {"actor_relationships": result}


static func _decode_actor_relationships(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	for record in snapshot.get("actor_relationships", []):
		definition.actor_relationship_seeds.append(ActorRelationshipBootstrapSeed.new(
			codec.decode(record["actor"]),
			codec.decode(record["subject"]),
			float(record["affinity"]),
			int(record["evidence_count"]),
			StringName(record.get("last_source_execution_id", ""))
		))


## The run seed is a 64-bit integer that JSON numbers cannot always carry exactly,
## so it is persisted as a decimal string.
static func _capture_run_random(run_random, _codec) -> Dictionary:
	return {"run_random": {"run_seed": str(run_random.run_seed), "decision_number": run_random.decision_number}}


## The decision counter is not part of the definition: the bootstrapper takes it
## beside it, from context["run_random"].
static func _decode_run_random(snapshot: Dictionary, _definition, _codec, context: Dictionary) -> void:
	var record = snapshot.get("run_random")
	assert(record is Dictionary and record.has("run_seed") and record.has("decision_number"), "Snapshot missing run random state")
	context["run_random"] = RunRandomState.new(String(record["run_seed"]).to_int(), int(record["decision_number"]))


static func _capture_traits(traits, _codec) -> Dictionary:
	return {"traits": null if traits == null else traits.to_record()}


static func _decode_traits(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	assert(snapshot.has("traits"), "Snapshot missing Wilson traits")
	if snapshot["traits"] != null:
		definition.traits = TraitProfile.from_record(snapshot["traits"])


static func _capture_experience(experience, _codec) -> Dictionary:
	return {"experience": experience.to_record()}


static func _decode_experience(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	assert(snapshot.get("experience") is Dictionary, "Snapshot missing experience ledger")
	definition.experience = snapshot["experience"].duplicate(true)


static func _capture_emotions(emotion_store, codec) -> Dictionary:
	return {"emotions": [] if emotion_store == null else emotion_store.snapshot_entries().map(func(state): return {
		"emotion": String(state.emotion),
		"appraisal": String(state.appraisal),
		"peak": state.peak,
		"age": state.age,
		"fade": state.fade,
		"subject": null if state.subject == null else codec.encode(state.subject),
		"kind": String(state.kind),
		"action": String(state.action),
		"harm": state.harm,
		"answered": state.answered,
		"blows": state.blows,
		"shown": state.shown,
	})}


static func _decode_emotions(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	assert(snapshot.get("emotions") is Array, "Snapshot missing emotions")
	for record in snapshot["emotions"]:
		var state = EmotionState.new()
		state.emotion = StringName(record["emotion"])
		state.appraisal = StringName(record["appraisal"])
		state.peak = float(record["peak"])
		state.age = float(record["age"])
		state.fade = float(record["fade"])
		state.subject = null if record["subject"] == null else codec.decode(record["subject"])
		state.kind = StringName(record["kind"])
		state.action = StringName(record["action"])
		state.harm = float(record["harm"])
		state.answered = bool(record["answered"])
		state.blows = int(record["blows"])
		state.shown = bool(record["shown"])
		definition.emotion_seeds.append(state)


static func _capture_suspicions(store, codec) -> Dictionary:
	var entries: Array = []
	for entry in store.snapshot_entries()["entries"]:
		entries.append({
			"subject": codec.encode(entry.subject),
			"anomaly": String(entry.anomaly),
			"cause": String(entry.cause),
			"actor": null if entry.actor == null else codec.encode(entry.actor),
			"confidence": entry.confidence,
			"confirmed": entry.confirmed,
		})
	var actors: Array = []
	for record in store.snapshot_entries()["actors"]:
		actors.append({"actor": codec.encode(record["actor"]), "takes": record["takes"]})
	return {"suspicions": {"formed": store.formed, "entries": entries, "actors": actors}}


static func _decode_suspicions(snapshot: Dictionary, definition, codec, context: Dictionary) -> void:
	assert(snapshot.get("suspicions") is Dictionary, "Snapshot missing suspicions")
	var suspicion_record: Dictionary = snapshot["suspicions"]
	var hunches: Array = []
	for record in suspicion_record["entries"]:
		hunches.append(SuspicionStore.Entry.new(
			codec.decode(record["subject"]), StringName(record["anomaly"]), StringName(record["cause"]),
			null if record["actor"] == null else codec.decode(record["actor"]),
			float(record["confidence"]), bool(record["confirmed"])
		))
	var actors_seen: Array = []
	for record in suspicion_record["actors"]:
		actors_seen.append({"actor": codec.decode(record["actor"]), "takes": int(record["takes"])})
	definition.suspicions = {"formed": int(suspicion_record["formed"]), "entries": hunches, "actors": actors_seen}


static func _capture_stimuli(store, codec) -> Dictionary:
	var held: Dictionary = store.snapshot_entries()
	var came := {}
	for id in held["came"]:
		came[String(id)] = held["came"][id]
	return {"stimuli": {
		"turn": held["turn"], "came": came, "costly_at": held["costly_at"],
		"waiting": held["waiting"].map(func(entry): return {
			"stimulus": String(entry.stimulus), "strength": entry.strength,
			"source": null if entry.source == null else codec.encode(entry.source), "target": codec.encode(entry.target),
			"doer": null if entry.get("doer") == null else codec.encode(entry.doer),
		}),
		"owed": held["owed"].map(func(group):
			var doses := {}
			for stimulus_id in group.doses:
				doses[String(stimulus_id)] = group.doses[stimulus_id]
			return {"elapsed": group.elapsed, "doses": doses}),
	}}


static func _decode_stimuli(snapshot: Dictionary, definition, codec, _context: Dictionary) -> void:
	assert(snapshot.get("stimuli") is Dictionary, "Snapshot missing stimuli")
	var held: Dictionary = snapshot["stimuli"]
	var came := {}
	for id in held["came"]:
		came[StringName(id)] = float(held["came"][id])
	definition.stimuli = {
		"turn": int(held["turn"]), "came": came, "costly_at": null if held["costly_at"] == null else float(held["costly_at"]),
		"waiting": held["waiting"].map(func(entry): return {
			"stimulus": StringName(entry["stimulus"]), "strength": float(entry["strength"]),
			"source": null if entry["source"] == null else codec.decode(entry["source"]), "target": codec.decode(entry["target"]),
			"doer": null if entry.get("doer") == null else codec.decode(entry["doer"]),
		}),
		"owed": held["owed"].map(func(group):
			var doses := {}
			for stimulus_id in group["doses"]:
				doses[StringName(stimulus_id)] = float(group["doses"][stimulus_id])
			return {"elapsed": float(group["elapsed"]), "doses": doses}),
	}


static func _capture_happenings(store, codec) -> Dictionary:
	return {"happenings": store.happenings().map(func(held): return {
		"event": String(held.event), "subject": codec.encode(held.subject), "elapsed": held.elapsed, "seconds": held.seconds,
		"from": _point(held.from),
	})}


static func _decode_happenings(snapshot: Dictionary, definition, codec, _context: Dictionary) -> void:
	assert(snapshot.get("happenings") is Array, "Snapshot missing happenings")
	definition.happenings = snapshot["happenings"].map(func(record): return {
		"event": StringName(record["event"]), "subject": codec.decode(record["subject"]), "elapsed": float(record["elapsed"]),
		"seconds": float(record["seconds"]), "from": _read_point(record["from"]),
	})


static func _capture_attention(store, codec) -> Dictionary:
	var held: Dictionary = store.snapshot_entries()
	var record := {
		"moments": held.moments.map(func(one): return {
			"kind": String(one.kind), "left": one.left, "subject": null if one.subject == null else codec.encode(one.subject),
			"thought": String(one.get("thought", "")),
		}),
		"trail": held.trail.map(func(done): return {
			"action": String(done.action), "subjects": done.subjects.map(func(subject): return codec.encode(subject)),
			"kinds": done.kinds.map(func(kind): return String(kind)), "purpose": done.purpose, "regard": done.regard, "age": done.age,
		}),
		"tries": held.tries, "seen": held.seen, "leisure_age": held.leisure_age, "regard": held.regard, "odd": held.odd, "since_odd": held.since_odd,
		"watching": null if held.watching == null else codec.encode(held.watching), "intent": held.intent,
		"strange": held.strange.map(func(subject): return codec.encode(subject)), "encounter": null if held.encounter == null else codec.encode(held.encounter),
		"encounter_stage": held.encounter_stage, "encounter_age": held.encounter_age,
		"shown_needs": held.shown_needs.map(func(pair): return [String(pair[0]), pair[1]]), "eased": held.eased, "pause_age": held.pause_age,
		"giving_up": null if held.giving_up == null else codec.encode(held.giving_up), "dropping": held.dropping,
	}
	# Only content that says how boredom behaves writes these.
	if held.stay_seconds > 0.0 or held.stay_at != null or not held.met.is_empty():
		record.merge({"stay_at": _point(held.stay_at), "stay_seconds": held.stay_seconds, "place": held.place, "met": held.met})
	return {"attention": record}


static func _decode_attention(snapshot: Dictionary, definition, codec, _context: Dictionary) -> void:
	assert(snapshot.get("attention") is Dictionary, "Snapshot missing attention")
	var record: Dictionary = snapshot["attention"]
	definition.attention = {
		"moments": record["moments"].map(func(one): return {
			"kind": StringName(one["kind"]), "left": float(one["left"]), "subject": null if one["subject"] == null else codec.decode(one["subject"]),
		}.merged({} if one["thought"] == "" else {"thought": StringName(one["thought"])})),
		"shown_needs": record["shown_needs"].map(func(pair): return [StringName(pair[0]), int(pair[1])]),
		"eased": bool(record["eased"]), "pause_age": float(record["pause_age"]),
		"giving_up": null if record["giving_up"] == null else codec.decode(record["giving_up"]), "dropping": bool(record["dropping"]),
		"trail": record["trail"].map(func(done): return {
			"action": StringName(done["action"]), "subjects": done["subjects"].map(func(subject): return codec.decode(subject)),
			"kinds": done["kinds"].map(func(kind): return StringName(kind)), "purpose": String(done["purpose"]), "regard": float(done["regard"]), "age": float(done["age"]),
		}),
		"tries": record["tries"].map(func(held): return [String(held[0]), int(held[1]), float(held[2])]),
		"seen": record["seen"].map(func(pair): return [String(pair[0]), int(pair[1])]),
		"leisure_age": float(record["leisure_age"]),
		"regard": float(record["regard"]),
		"odd": bool(record["odd"]), "since_odd": int(record["since_odd"]),
		"watching": null if record["watching"] == null else codec.decode(record["watching"]),
		"strange": record["strange"].map(func(subject): return codec.decode(subject)),
		"encounter": null if record["encounter"] == null else codec.decode(record["encounter"]),
		"encounter_stage": int(record["encounter_stage"]), "encounter_age": float(record["encounter_age"]),
		"intent": {"of": String(record["intent"]["of"]), "purpose": String(record["intent"]["purpose"])},
		"stay_at": _read_point(record.get("stay_at")), "stay_seconds": float(record.get("stay_seconds", 0.0)),
		"place": String(record.get("place", "")), "met": record.get("met", []).map(func(pair): return [String(pair[0]), int(pair[1])]),
	}


static func _point(point):
	return null if point == null else [point.x, point.y]


static func _read_point(record):
	return null if record == null else Vector2(float(record[0]), float(record[1]))


static func _named(by_slot: Dictionary) -> Dictionary:
	var result := {}
	for slot_id in by_slot:
		result[String(slot_id)] = by_slot[slot_id]
	return result


static func _encode_binding(binding, codec) -> Array:
	var result: Array = []
	for role_name in binding.role_names():
		result.append({"role": String(role_name), "subject": codec.encode(binding.get_subject(role_name))})
	return result


static func _decode_binding(records: Array, codec):
	var binding = RoleBinding.new()
	for record in records:
		binding.bind(StringName(record["role"]), codec.decode(record["subject"]))
	return binding
