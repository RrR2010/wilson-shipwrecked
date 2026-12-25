class_name ActorActService
extends RefCounted

## Runs the authored acts of other actors through ordinary action execution and
## World commit, so what they do are World events. An actor is not Wilson: it reads
## World truth about what is around it and has no cognition of its own.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")
const WorldCommands = preload("res://src/domain/world/default_world_command_port.gd")

const ACTOR_ROLE: StringName = &"actor"
const TARGET_ROLE: StringName = &"target"

var _actors
var _entities
var _world
var _content
var _executions
var _commands
var _run_seed: int


func _init(actor_states, entities, world_query, content, action_execution, world_commands, run_seed: int) -> void:
	assert(actor_states != null and entities != null and world_query != null, "ActorActService requires actor states and World reads")
	assert(content != null and action_execution != null and world_commands != null, "ActorActService requires content, execution and commands")
	_actors = actor_states
	_entities = entities
	_world = world_query
	_content = content
	_executions = action_execution
	_commands = world_commands
	_run_seed = run_seed


## An actor made to drop what it held is put off for its longest interval, so what
## it dropped can be picked up.
func apply_grounded(commit_result) -> void:
	if commit_result == null or not commit_result.ok:
		return
	for applied in commit_result.mutation_results:
		if applied.code != WorldCommands.RELEASED_CODE or applied.value["released"].is_empty():
			continue
		for state in _actors.states():
			if not state.actor.equals(applied.value["holder"]):
				continue
			var profile = _content.get_actor_profile_definition(state.profile_id)
			for act in [] if profile == null else profile.acts:
				state.act_cooldown = maxf(state.act_cooldown, act.every)


## Returns {"events": Array[WorldEvent], "change_set": SemanticChangeSet}.
func advance(elapsed: float) -> Dictionary:
	var events: Array = []
	var changes = SemanticChangeSet.new()
	for state in _actors.states():
		var profile = _content.get_actor_profile_definition(state.profile_id)
		if profile == null or profile.acts.is_empty():
			continue
		_bring_held(state.actor)
		var execution_id := StringName("actor_%s_%d" % [String(state.actor.id.value), state.act_count])
		var running = _executions.get_state(execution_id)
		if running != null:
			_progress(state, running, elapsed, events, changes)
			continue
		state.act_cooldown = maxf(0.0, state.act_cooldown - elapsed)
		# It lingers with what it took until its next turn, then makes off with it.
		if state.act_cooldown > 0.0 or _carry_off(state, profile):
			continue
		_start(state, profile)
	return {"events": events, "change_set": changes}


func _progress(state, running, elapsed: float, events: Array, changes) -> void:
	# The thing left or someone else has it: give up.
	if not running.committed and not _within_reach(state.actor, running.bindings.get_subject(TARGET_ROLE)):
		_executions.interrupt(running.execution_id)
	else:
		var progress = _executions.advance(running.execution_id, elapsed)
		if progress != null and progress.new_outcome != null:
			var committed = _commands.apply_outcome(progress.new_outcome)
			if committed.ok:
				events.append_array(committed.events)
				for change in committed.change_set.changes:
					changes.add(change)
	_executions.forget(running.execution_id)


func _start(state, profile) -> void:
	for act in profile.acts:
		var resolution = _content.get_action_resolution_definition(act.resolution_id)
		var found: Array = []
		for entity in _entities.entities():
			var subject = RuntimeWorldRef.entity(entity.id)
			if subject.equals(state.actor) or not _within_reach(state.actor, subject):
				continue
			if act.wants.all(func(tag): return _world.has_authored_capability(subject, DomainId.capability(tag))):
				found.append(subject)
		if found.is_empty():
			continue
		found.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
		var draw := RunRandomState.keyed_unit(_run_seed, state.act_count + 1, "actor_act|%s" % state.actor.sort_key())
		var bindings = RoleBinding.new()
		bindings.bind(ACTOR_ROLE, state.actor)
		bindings.bind(TARGET_ROLE, found[mini(int(draw * found.size()), found.size() - 1)])
		var execution_id := StringName("actor_%s_%d" % [String(state.actor.id.value), state.act_count + 1])
		if _executions.start(execution_id, _content.get_action_definition(resolution.action_id), resolution, bindings) == null:
			continue
		state.act_count += 1
		state.act_cooldown = act.every
		return


func _within_reach(actor, subject) -> bool:
	var entity = _entities.get_entity(subject.id)
	if entity == null or entity.lifecycle != EntityInstance.Lifecycle.ACTIVE or not _world.are_co_located(actor, subject):
		return false
	return not RelationTypes.with_trait(RelationType.BOUND).any(func(name): return not _world.find_relations(DomainId.relation_type(name), subject).is_empty())


## Takes what it holds to the act's place. True while it was away from there.
func _carry_off(state, profile) -> bool:
	if _held(state.actor).is_empty():
		return false
	for act in profile.acts:
		if act.carry_to == &"" or _world.get_runtime_place(state.actor).value == act.carry_to:
			continue
		_entities.set_place(state.actor.id, DomainId.place(act.carry_to))
		_bring_held(state.actor)
		return true
	return false


## What an actor holds is where the actor is.
func _bring_held(actor) -> void:
	var here = _world.get_runtime_place(actor)
	for subject in _held(actor):
		if not _world.get_runtime_place(subject).equals(here):
			_entities.set_place(subject.id, here)


func _held(actor) -> Array:
	var held: Array = []
	for relation_name in RelationTypes.with_trait(RelationType.IN_HAND):
		held.append_array(_world.find_relations(DomainId.relation_type(relation_name), null, actor))
	return held.map(func(relation): return relation.subject)
