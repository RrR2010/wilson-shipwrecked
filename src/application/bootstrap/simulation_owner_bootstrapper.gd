class_name SimulationOwnerBootstrapper
extends RefCounted

const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const WilsonBodyState = preload("res://src/domain/world/wilson_body_state.gd")
const EnvironmentState = preload("res://src/domain/world/environment_state.gd")
const DynamicProcessInstance = preload("res://src/domain/world/dynamic_process_instance.gd")
const DynamicProcessStore = preload("res://src/domain/world/dynamic_process_store.gd")
const ActorRuntimeState = preload("res://src/domain/actors/actor_runtime_state.gd")
const ActorStateStore = preload("res://src/domain/actors/actor_state_store.gd")
const ActorRelationshipStore = preload("res://src/domain/actors/actor_relationship_store.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const AssociationStore = preload("res://src/domain/cognition/association_store.gd")
const HabitStore = preload("res://src/domain/cognition/habit_store.gd")
const BirthMemories = preload("res://src/application/bootstrap/birth_memories.gd")
const EpisodeStore = preload("res://src/domain/cognition/episode_store.gd")
const StimulusStore = preload("res://src/domain/world/stimulus_store.gd")
const HappeningStore = preload("res://src/domain/world/happening_store.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const ProjectIdeaStore = preload("res://src/domain/cognition/project_idea_store.gd")
const PresenceRelationship = preload("res://src/domain/cognition/presence_relationship.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ProjectStore = preload("res://src/domain/projects/project_store.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const EmotionStore = preload("res://src/domain/cognition/emotion_store.gd")
const NeedSet = preload("res://src/domain/content/need_set.gd")
const SimulationOwnerSet = preload("res://src/application/bootstrap/simulation_owner_set.gd")
const SimulationBootstrapResult = preload("res://src/application/bootstrap/simulation_bootstrap_result.gd")

## Common construction boundary for authoritative owners required by runtime
## composition/bootstrap. Declarative seeds are copied into fresh owner instances;
## callers cannot manufacture post-bootstrap state by retaining mutable owner refs.

## run_random is copied so callers cannot keep mutating the run's decision counter
## after bootstrap. Null means a fresh run with seed 0 and decision 0.
## need_set is the content's needs; null means the core needs.
## starting_hunches are {action, effect, cue, weight, size}, added to the ledger.
func bootstrap(definition, run_random = null, need_set = null, starting_hunches: Array = []):
	assert(definition != null, "bootstrap requires SimulationBootstrapDefinition")
	var run_random_source = run_random if run_random != null else RunRandomState.new()
	assert(run_random_source is RunRandomState, "bootstrap requires RunRandomState")

	var needs = need_set if need_set != null else NeedSet.core()
	for need_id in definition.drive_values:
		if not needs.has(need_id):
			return SimulationBootstrapResult.failure(&"unknown_need", ["Initial value for unknown need: %s" % String(need_id)])

	var entities = EntityStore.new()
	for seed in definition.entity_seeds:
		var entity = EntityInstance.new(seed.id, seed.type_id, seed.place_id, seed.state_overrides, seed.quantity)
		entity.lifecycle = seed.lifecycle
		entity.point = seed.point
		var add_result = entities.add_entity(entity)
		if not add_result.ok:
			return SimulationBootstrapResult.failure(add_result.code, add_result.diagnostics)

	var relations = WorldRelationStore.new()
	for seed in definition.relation_seeds:
		var relation_result = relations.add_relation(WorldRelation.new(seed.relation_type, seed.subject, seed.object, seed.qualifier))
		if not relation_result.ok:
			return SimulationBootstrapResult.failure(relation_result.code, relation_result.diagnostics)
	relations.rebuild_indexes()
	var index_result = relations.validate_indexes()
	if not index_result.ok:
		return SimulationBootstrapResult.failure(index_result.code, index_result.diagnostics)

	var beliefs = BeliefStore.new()
	for seed in definition.belief_seeds:
		var belief_result = beliefs.restore_entry(seed.proposition, seed.confidence, seed.evidence_count, seed.last_source_execution_id, seed.last_modality, seed.observed_age, seed.missing, seed.searched, seed.point)
		if not belief_result.ok:
			return SimulationBootstrapResult.failure(belief_result.code, belief_result.diagnostics)

	var intentions = CurrentIntentionStore.new()
	for want in definition.want_seeds:
		var want_result = intentions.add_want(want.intention_id, want.bindings, want.reason, want.strength, want.facts, want.age)
		if not want_result.ok:
			return SimulationBootstrapResult.failure(want_result.code, want_result.diagnostics)
	if definition.pursuit != null:
		var pursuit_result = intentions.restore_pursuit(definition.pursuit)
		if not pursuit_result.ok:
			return SimulationBootstrapResult.failure(pursuit_result.code, pursuit_result.diagnostics)
	# Restoring is not a change to the agenda.
	intentions.drain_events()
	if definition.intention_seed != null:
		var seed = definition.intention_seed
		var intention_result = intentions.select(seed.intention_id, seed.bindings, seed.selected_step_id, seed.steps)
		if not intention_result.ok:
			return SimulationBootstrapResult.failure(intention_result.code, intention_result.diagnostics)
		if not seed.steps.is_empty():
			intentions.add_step_time(seed.step_elapsed)

	for drive_id in definition.felt_needs:
		if not needs.has(drive_id):
			return SimulationBootstrapResult.failure(&"unknown_need", ["Felt need the content does not have: %s" % drive_id])
	var drives = drives_from(definition, needs)

	var projects = ProjectStore.new()
	for seed in definition.project_seeds:
		var project = ProjectInstance.new(seed.id, seed.definition_id, seed.subject_bindings, seed.lifecycle, seed.contribution_count)
		if not is_finite(seed.interest) or seed.interest < 0.0 or seed.interest > 1.0 \
				or not is_finite(seed.idle_seconds) or seed.idle_seconds < 0.0 \
				or not is_finite(seed.revive_wait) or seed.revive_wait < 0.0 or seed.setbacks < 0 or seed.parts_set < 0 or seed.ordinal < 0 \
				or not seed.met.all(func(key): return key is StringName and key != &""):
			return SimulationBootstrapResult.failure(&"invalid_project_state", ["Invalid project state: %s" % seed.id.sort_key()])
		project.interest = seed.interest
		project.idle_seconds = seed.idle_seconds
		project.revive_wait = seed.revive_wait
		project.met.assign(seed.met)
		project.parts_set = seed.parts_set
		project.ordinal = seed.ordinal
		project.setbacks = seed.setbacks
		project.away_from_site = seed.away_from_site
		project.blocked = seed.blocked
		if not projects.add(project):
			return SimulationBootstrapResult.failure(&"duplicate_project_instance", ["Duplicate project instance: %s" % seed.id.sort_key()])

	var associations = AssociationStore.new()
	for seed in definition.association_seeds:
		associations.restore_entry(seed.subject, seed.valence, seed.attachment, seed.evidence_count, seed.last_source_execution_id)

	var habits = HabitStore.new()
	for seed in definition.habit_seeds:
		habits.restore_entry(seed.cue_id, seed.intention_id, seed.bindings, seed.strength, seed.evidence_count, seed.last_source_execution_id)

	var episodes = EpisodeStore.new()
	if not definition.episode_mind.is_empty():
		episodes.restore_mind(definition.episode_mind)
	for seed in definition.episode_seeds:
		episodes.restore_entry(seed.claim, seed.importance, seed.source_execution_id, seed.modality, seed.sequence, seed.memory)
	BirthMemories.seed(definition.profile_memories, episodes)

	var presence = PresenceRelationship.new()
	if definition.presence_seed != null:
		presence.restore(definition.presence_seed.presence_belief, definition.presence_seed.trust, definition.presence_seed.dependency, definition.presence_seed.evidence_count, definition.presence_seed.last_source_execution_id)
	elif definition.traits != null:
		presence.presence_belief = definition.traits.presence_belief

	var environment = EnvironmentState.new(
		definition.environment_weather,
		definition.environment_daylight_phase,
		definition.environment_weather_elapsed,
		definition.environment_weather_planned_duration,
		definition.environment_weather_transition_index
	)

	environment.pass_time(definition.environment_day_elapsed)

	var dynamic_processes = DynamicProcessStore.new()
	for seed in definition.dynamic_process_seeds:
		var process = DynamicProcessInstance.new(seed.id, seed.definition_id, seed.subject, seed.lifecycle, seed.elapsed)
		if not dynamic_processes.add(process):
			return SimulationBootstrapResult.failure(&"duplicate_dynamic_process", ["Duplicate dynamic process: %s" % String(seed.id)])

	var actors = ActorStateStore.new()
	for seed in definition.actor_state_seeds:
		var actor_state = ActorRuntimeState.new(seed.actor, seed.profile_id, seed.mode, seed.decision_cooldown, seed.last_rule_id)
		actor_state.act_cooldown = seed.act_cooldown
		actor_state.act_count = seed.act_count
		actor_state.walk_to = seed.walk_to
		actor_state.walk_target = seed.walk_target
		actor_state.walk_act = seed.walk_act
		if not actors.add(actor_state):
			return SimulationBootstrapResult.failure(&"duplicate_actor_state", ["Duplicate actor state: %s" % seed.actor.sort_key()])

	for record in definition.site_waits:
		if record["site"] == null or not is_finite(record["wait"]) or record["wait"] < 0.0:
			return SimulationBootstrapResult.failure(&"invalid_site_wait", ["Invalid wait of a work"])
		actors.set_site_wait(record["site"], record["wait"])

	var actor_relationships = ActorRelationshipStore.new()
	for seed in definition.actor_relationship_seeds:
		actor_relationships.restore_entry(seed.actor, seed.subject, seed.affinity, seed.evidence_count, seed.last_source_execution_id)

	var experience = ExperienceLedger.new()
	var experience_result = restore_experience(experience, definition, starting_hunches)
	if not experience_result.ok:
		return SimulationBootstrapResult.failure(experience_result.code, experience_result.diagnostics)

	var emotions = emotions_from(definition)

	var suspicions = SuspicionStore.new()
	suspicions.formed = int(definition.suspicions.get("formed", 0))
	for entry in definition.suspicions.get("entries", []):
		suspicions.put(entry)
	for record in definition.suspicions.get("actors", []):
		suspicions.remember_actor(record["actor"], int(record["takes"]))

	var project_ideas = ProjectIdeaStore.new()
	var idea_wait: float = definition.project_ideas.get("wait", 0.0)
	if not is_finite(idea_wait) or idea_wait < 0.0:
		return SimulationBootstrapResult.failure(&"invalid_project_idea", ["Invalid wait between ideas"])
	project_ideas.wait = idea_wait
	for left in definition.dream_seeds:
		if not project_ideas.sow(left[0], left[1]):
			return SimulationBootstrapResult.failure(&"duplicate_dream_seed", ["A goal has one seed: %s" % left[0].sort_key()])
	for idea in definition.project_ideas.get("ideas", []):
		if idea.failures < 0 or not project_ideas.add(idea):
			return SimulationBootstrapResult.failure(&"invalid_project_idea", ["Invalid idea: %s" % idea.definition_id.sort_key()])

	var wilson_world = WilsonWorldState.new(definition.wilson_place_id)
	wilson_world.point = definition.wilson_point

	var owner_set = SimulationOwnerSet.new(
		entities,
		relations,
		wilson_world,
		beliefs,
		intentions,
		WilsonBodyState.new(definition.wilson_body_vitality),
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
		RunRandomState.new(run_random_source.run_seed, run_random_source.decision_number),
		definition.traits,
		experience,
		emotions
	)
	owner_set.suspicions = suspicions
	owner_set.project_ideas = project_ideas
	owner_set.stimuli = StimulusStore.new()
	if not definition.stimuli.is_empty():
		owner_set.stimuli.restore(definition.stimuli["turn"], definition.stimuli["waiting"], definition.stimuli["owed"])
		owner_set.stimuli.came = definition.stimuli.get("came", {}).duplicate()
		owner_set.stimuli.costly_at = definition.stimuli.get("costly_at")
	owner_set.happenings = HappeningStore.new()
	owner_set.happenings.restore(definition.happenings)
	owner_set.attention = AttentionStore.new()
	if not definition.attention.is_empty():
		owner_set.attention.restore(definition.attention)
	return SimulationBootstrapResult.success(owner_set)


## The rules of single owners, also for a tool that varies one of them over an
## already bootstrapped run. Needs must be known to `needs`.
static func drives_from(definition, needs):
	var drives = DriveState.new(definition.drive_values, needs)
	drives.restore_felt(definition.felt_needs)
	if not definition.relief_under_way.is_empty():
		drives.restore_relief(definition.relief_under_way["need"], definition.relief_under_way["acts"])
	if definition.traits != null:
		drives.set_curves(definition.traits.need_curves)
	return drives


static func emotions_from(definition):
	var emotions = EmotionStore.new()
	for state in definition.emotion_seeds:
		emotions.restore_entry(state)
	return emotions


## Fills a new ledger; returns the MutationResult of its restore.
static func restore_experience(experience, definition, starting_hunches: Array):
	var result = experience.restore(definition.experience)
	if result.ok:
		for hunch in starting_hunches:
			experience.seed_hunch(hunch["action"], hunch["effect"], hunch["cue"], hunch["weight"], hunch["size"])
	return result
