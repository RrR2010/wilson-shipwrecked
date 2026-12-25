class_name SimulationSnapshotBootstrapDecoder
extends RefCounted

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const DomainValueCodec = preload("res://src/infrastructure/persistence/domain_value_codec.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const EntityBootstrapSeed = preload("res://src/application/bootstrap/entity_bootstrap_seed.gd")
const RelationBootstrapSeed = preload("res://src/application/bootstrap/relation_bootstrap_seed.gd")
const BeliefBootstrapSeed = preload("res://src/application/bootstrap/belief_bootstrap_seed.gd")
const IntentionBootstrapSeed = preload("res://src/application/bootstrap/intention_bootstrap_seed.gd")
const AgendaWant = preload("res://src/domain/cognition/agenda_want.gd")
const EmotionState = preload("res://src/domain/cognition/emotion_state.gd")
const ProjectBootstrapSeed = preload("res://src/application/bootstrap/project_bootstrap_seed.gd")
const AssociationBootstrapSeed = preload("res://src/application/bootstrap/association_bootstrap_seed.gd")
const HabitBootstrapSeed = preload("res://src/application/bootstrap/habit_bootstrap_seed.gd")
const EpisodeBootstrapSeed = preload("res://src/application/bootstrap/episode_bootstrap_seed.gd")
const PresenceBootstrapSeed = preload("res://src/application/bootstrap/presence_bootstrap_seed.gd")
const DynamicProcessBootstrapSeed = preload("res://src/application/bootstrap/dynamic_process_bootstrap_seed.gd")
const ActorStateBootstrapSeed = preload("res://src/application/bootstrap/actor_state_bootstrap_seed.gd")
const ActorRelationshipBootstrapSeed = preload("res://src/application/bootstrap/actor_relationship_bootstrap_seed.gd")
const ProjectIdeaStore = preload("res://src/domain/cognition/project_idea_store.gd")

## Persistence-facing decoder from schema DTOs into the application bootstrap
## contract. Snapshot schema/codec concerns stay here; owner construction stays in
## SimulationOwnerBootstrapper.

var _codec

func _init(codec = null) -> void:
	_codec = codec if codec != null else DomainValueCodec.new()

func _point(record):
	return null if record == null else Vector2(float(record[0]), float(record[1]))


func decode(snapshot: Dictionary, need_set = null) -> SimulationBootstrapDefinition:
	var wilson_record = snapshot.get("wilson_world")
	assert(wilson_record is Dictionary and wilson_record.has("place_id"), "Snapshot missing Wilson world state")
	var body_record = snapshot.get("wilson_body")
	assert(body_record is Dictionary and body_record.has("vitality"), "Snapshot missing Wilson body state")
	var drive_record = snapshot.get("drives")
	assert(drive_record is Dictionary, "Snapshot missing Wilson drive state")
	var presence_record = snapshot.get("presence")
	assert(presence_record is Dictionary, "Snapshot missing Presence relationship")
	var environment_record = snapshot.get("environment")
	assert(environment_record is Dictionary, "Snapshot missing environment state")
	assert(environment_record.has("weather_elapsed"), "Snapshot missing procedural weather elapsed")
	assert(environment_record.has("weather_planned_duration"), "Snapshot missing procedural weather planned duration")
	assert(environment_record.has("weather_transition_index"), "Snapshot missing procedural weather transition index")

	var entity_seeds: Array = []
	for record in snapshot.get("entities", []):
		entity_seeds.append(EntityBootstrapSeed.new(_codec.decode(record["id"]), _codec.decode(record["type_id"]), _codec.decode(record["place_id"]), int(record["lifecycle"]), _codec.decode(record["state_overrides"]), _codec.decode(record["quantity"])))
		entity_seeds.back().point = _point(record["point"])

	var relation_seeds: Array = []
	for record in snapshot.get("relations", []):
		relation_seeds.append(RelationBootstrapSeed.new(_codec.decode(record["relation_type"]), _codec.decode(record["subject"]), _codec.decode(record["object"]), _codec.decode(record["qualifier"])))

	var belief_seeds: Array = []
	for record in snapshot.get("beliefs", []):
		belief_seeds.append(BeliefBootstrapSeed.new(BeliefProposition.new(_codec.decode(record["claim"])), float(record["confidence"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", "")), StringName(record.get("last_modality", "")), float(record.get("observed_age", 0.0)), bool(record.get("missing", false)), record.get("searched", [])))
		belief_seeds.back().point = _point(record["point"])

	var intention_seed = null
	var intention_record = snapshot.get("current_intention")
	if intention_record != null:
		var steps: Array = []
		for record in intention_record["steps"]:
			steps.append(ActivityStep.new(int(record["kind"]), StringName(record["role"]), StringName(record["resolution_id"]), float(record["time_limit"])))
		intention_seed = IntentionBootstrapSeed.new(_codec.decode(intention_record["intention_id"]), _decode_binding(intention_record["bindings"]), StringName(intention_record["selected_step_id"]), steps, float(intention_record["step_elapsed"]))

	var project_seeds: Array = []
	for record in snapshot.get("projects", []):
		var project_seed = ProjectBootstrapSeed.new(_codec.decode(record["id"]), _codec.decode(record["definition_id"]), _decode_binding(record["subject_bindings"]), int(record["lifecycle"]), int(record["contribution_count"]))
		project_seed.interest = float(record["interest"])
		project_seed.idle_seconds = float(record["idle_seconds"])
		project_seed.revive_wait = float(record["revive_wait"])
		project_seed.slots_held = record["slots_held"].map(func(name): return StringName(name))
		project_seed.away_from_site = bool(record["away_from_site"])
		project_seed.setbacks = int(record["setbacks"])
		project_seeds.append(project_seed)

	var association_seeds: Array = []
	for record in snapshot.get("associations", []):
		association_seeds.append(AssociationBootstrapSeed.new(_codec.decode(record["subject"]), float(record["valence"]), float(record["attachment"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", ""))))

	var habit_seeds: Array = []
	for record in snapshot.get("habits", []):
		habit_seeds.append(HabitBootstrapSeed.new(StringName(record["cue_id"]), _codec.decode(record["intention_id"]), _decode_binding(record["bindings"]), float(record["strength"]), int(record["evidence_count"]), StringName(record.get("last_source_execution_id", ""))))

	var episode_seeds: Array = []
	for record in snapshot.get("episodes", []):
		episode_seeds.append(EpisodeBootstrapSeed.new(_codec.decode(record["claim"]), float(record["importance"]), StringName(record["source_execution_id"]), StringName(record["modality"]), int(record["sequence"])))

	var presence_seed = PresenceBootstrapSeed.new(float(presence_record["presence_belief"]), float(presence_record["trust"]), float(presence_record["dependency"]), int(presence_record["evidence_count"]), StringName(presence_record.get("last_source_execution_id", "")))

	var dynamic_process_seeds: Array = []
	for record in snapshot.get("dynamic_processes", []):
		dynamic_process_seeds.append(DynamicProcessBootstrapSeed.new(StringName(record["id"]), StringName(record["definition_id"]), _codec.decode(record["subject"]), int(record["lifecycle"]), float(record["elapsed"])))

	var actor_state_seeds: Array = []
	for record in snapshot.get("actors", []):
		actor_state_seeds.append(ActorStateBootstrapSeed.new(
			_codec.decode(record["actor"]),
			StringName(record["profile_id"]),
			StringName(record["mode"]),
			float(record["decision_cooldown"]),
			StringName(record.get("last_rule_id", ""))
		))
		actor_state_seeds.back().act_cooldown = float(record["act_cooldown"])
		actor_state_seeds.back().act_count = int(record["act_count"])

	var actor_relationship_seeds: Array = []
	for record in snapshot.get("actor_relationships", []):
		actor_relationship_seeds.append(ActorRelationshipBootstrapSeed.new(
			_codec.decode(record["actor"]),
			_codec.decode(record["subject"]),
			float(record["affinity"]),
			int(record["evidence_count"]),
			StringName(record.get("last_source_execution_id", ""))
		))

	assert(snapshot.has("traits"), "Snapshot missing Wilson traits")
	var trait_record = snapshot["traits"]
	var traits = null if trait_record == null else TraitProfile.from_record(trait_record)

	assert(snapshot.get("experience") is Dictionary, "Snapshot missing experience ledger")

	assert(snapshot.get("wants") is Array, "Snapshot missing agenda wants")

	var definition = SimulationBootstrapDefinition.new(
		_codec.decode(wilson_record["place_id"]), entity_seeds, relation_seeds, belief_seeds, intention_seed,
		float(body_record["vitality"]), _decode_drives(drive_record, need_set if need_set != null else NeedSet.core()), project_seeds, association_seeds,
		habit_seeds, episode_seeds, presence_seed, StringName(environment_record["weather"]),
		StringName(environment_record["daylight_phase"]), dynamic_process_seeds, actor_state_seeds,
		actor_relationship_seeds,
		float(environment_record["weather_elapsed"]),
		float(environment_record["weather_planned_duration"]),
		int(environment_record["weather_transition_index"]),
		traits,
		snapshot["experience"]
	)
	assert(snapshot.get("felt_needs") is Array, "Snapshot missing felt needs")
	assert(snapshot.get("site_waits") is Array, "Snapshot missing site waits")
	definition.site_waits = snapshot["site_waits"].map(func(record): return {
		"site": _codec.decode(record["site"]), "wait": float(record["wait"]),
	})
	assert(snapshot.get("project_ideas") is Dictionary, "Snapshot missing project ideas")
	var idea_record: Dictionary = snapshot["project_ideas"]
	var ideas: Array = []
	for record in idea_record["ideas"]:
		var idea = ProjectIdeaStore.Idea.new(
			_codec.decode(record["definition_id"]), _codec.decode(record["inspiration"]), int(record["status"]))
		idea.failures = int(record["failures"])
		for slot_id in record["guesses"]:
			idea.guesses[StringName(slot_id)] = String(record["guesses"][slot_id])
		for slot_id in record["tried"]:
			idea.tried[StringName(slot_id)] = Array(record["tried"][slot_id]).duplicate()
		ideas.append(idea)
	definition.project_ideas = {"wait": float(idea_record["wait"]), "ideas": ideas}
	definition.felt_needs = snapshot["felt_needs"].map(func(name): return StringName(name))
	assert(snapshot.get("suspicions") is Dictionary, "Snapshot missing suspicions")
	var suspicion_record: Dictionary = snapshot["suspicions"]
	var hunches: Array = []
	for record in suspicion_record["entries"]:
		hunches.append(SuspicionStore.Entry.new(
			_codec.decode(record["subject"]), StringName(record["anomaly"]), StringName(record["cause"]),
			null if record["actor"] == null else _codec.decode(record["actor"]),
			float(record["confidence"]), bool(record["confirmed"])
		))
	var actors_seen: Array = []
	for record in suspicion_record["actors"]:
		actors_seen.append({"actor": _codec.decode(record["actor"]), "takes": int(record["takes"])})
	definition.suspicions = {"formed": int(suspicion_record["formed"]), "entries": hunches, "actors": actors_seen}
	for record in snapshot["wants"]:
		definition.want_seeds.append(AgendaWant.new(
			_codec.decode(record["intention_id"]), _decode_binding(record["bindings"]), StringName(record["reason"]),
			float(record["strength"]), record["facts"], float(record["age"])
		))
	assert(snapshot.get("emotions") is Array, "Snapshot missing emotions")
	for record in snapshot["emotions"]:
		var state = EmotionState.new()
		state.emotion = StringName(record["emotion"])
		state.appraisal = StringName(record["appraisal"])
		state.peak = float(record["peak"])
		state.age = float(record["age"])
		state.fade = float(record["fade"])
		state.subject = null if record["subject"] == null else _codec.decode(record["subject"])
		state.kind = StringName(record["kind"])
		state.action = StringName(record["action"])
		state.harm = float(record["harm"])
		state.answered = bool(record["answered"])
		definition.emotion_seeds.append(state)
	definition.wilson_point = _point(wilson_record["point"])
	return definition

func _decode_drives(record: Dictionary, needs) -> Dictionary:
	assert(record.size() == needs.ids().size(), "Drive snapshot does not match the content's needs")
	var result: Dictionary = {}
	for drive_id in needs.ids():
		var key: String = String(drive_id)
		assert(record.has(key), "Drive snapshot missing %s" % key)
		result[drive_id] = float(record[key])
	return result

func _decode_binding(records: Array):
	var binding = RoleBinding.new()
	for record in records:
		binding.bind(StringName(record["role"]), _codec.decode(record["subject"]))
	return binding
