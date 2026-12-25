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

const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const AssemblyDefinition = preload("res://src/domain/physical/assembly_definition.gd")

const ACTOR_ROLE: StringName = &"actor"
const TARGET_ROLE: StringName = &"target"
## The site an installed part was taken off, for whoever perceives it.
const SOURCE_ROLE: StringName = &"source"
## GUARDS_AND_CALIBRATION.md §11.12: an installed part of one work at most this often.
const ATTACHED_EVERY := 600.0

enum Reach { NONE, LOOSE, INSTALLED }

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
			state.stop_walking()
			var profile = _content.get_actor_profile_definition(state.profile_id)
			for act in [] if profile == null else profile.acts:
				state.act_cooldown = maxf(state.act_cooldown, act.every)


## Returns {"events": Array[WorldEvent], "change_set": SemanticChangeSet}.
func advance(elapsed: float) -> Dictionary:
	var events: Array = []
	var changes = SemanticChangeSet.new()
	_actors.pass_time(elapsed)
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
		if state.walk_to != null:
			_walk(state, profile, elapsed)
			continue
		state.act_cooldown = maxf(0.0, state.act_cooldown - elapsed)
		# It lingers with what it took until its next turn, then makes off with it.
		if state.act_cooldown > 0.0 or _carry_off(state, profile):
			continue
		_start(state, profile)
	return {"events": events, "change_set": changes}


func _progress(state, running, elapsed: float, events: Array, changes) -> void:
	# The thing left or someone else has it: give up.
	if not running.committed and not _may_take(state, _takes_attached(state, running), running.bindings.get_subject(TARGET_ROLE)):
		_executions.interrupt(running.execution_id)
	else:
		var progress = _executions.advance(running.execution_id, elapsed)
		if progress != null and progress.new_outcome != null:
			var outcome = _loosened(progress.new_outcome)
			var committed = _commands.apply_outcome(outcome)
			if committed.ok:
				if outcome != progress.new_outcome:
					_actors.set_site_wait(outcome.bindings.get_subject(SOURCE_ROLE), ATTACHED_EVERY)
				events.append_array(committed.events)
				for change in committed.change_set.changes:
					changes.add(change)
	_executions.forget(running.execution_id)


func _start(state, profile) -> void:
	for act in profile.acts:
		var found: Array = []
		var installed: Array = []
		for entity in _entities.entities():
			var subject = RuntimeWorldRef.entity(entity.id)
			if subject.equals(state.actor) or not _may_take(state, act.takes_attached, subject):
				continue
			if act.wants.all(func(tag): return _world.has_authored_capability(subject, DomainId.capability(tag))):
				(found if _reach(state.actor, subject) == Reach.LOOSE else installed).append(subject)
		# Loose things first: what is installed only when nothing loose serves.
		if found.is_empty():
			found = installed
		if found.is_empty():
			continue
		found.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
		var draw := RunRandomState.keyed_unit(_run_seed, state.act_count + 1, "actor_act|%s" % state.actor.sort_key())
		var target = found[mini(int(draw * found.size()), found.size() - 1)]
		if _is_away(state.actor, target, act.resolution_id):
			state.walk_to = _world.get_runtime_point(target)
			state.walk_target = target
			state.walk_act = act.id
			return
		if _begin(state, act, target):
			return


## Whether it must walk to the thing before acting on it: only where both have a
## point, and not for an act done at range.
func _is_away(actor, target, resolution_id: StringName) -> bool:
	var from = _world.get_runtime_point(actor)
	var to = _world.get_runtime_point(target)
	var resolution = _content.get_action_resolution_definition(resolution_id)
	return from != null and to != null and from != to and not _content.get_action_definition(resolution.action_id).at_range


## Starts the act on a thing within reach; false when it cannot start.
func _begin(state, act, target) -> bool:
	var resolution = _content.get_action_resolution_definition(act.resolution_id)
	var bindings = RoleBinding.new()
	bindings.bind(ACTOR_ROLE, state.actor)
	bindings.bind(TARGET_ROLE, target)
	var execution_id := StringName("actor_%s_%d" % [String(state.actor.id.value), state.act_count + 1])
	var detached := {target.key(): true} if _reach(state.actor, target) == Reach.INSTALLED else {}
	if _executions.start(execution_id, _content.get_action_definition(resolution.action_id), resolution, bindings, detached) == null:
		return false
	state.act_count += 1
	state.act_cooldown = act.every
	return true


## One step of a walk, and what it does on arrival.
func _walk(state, profile, elapsed: float) -> void:
	var found: Array = profile.acts.filter(func(act): return act.id == state.walk_act)
	var target = state.walk_target
	if found.is_empty() or target != null and not _may_take(state, found[0].takes_attached, target):
		state.stop_walking()
		return
	if target != null:
		state.walk_to = _world.get_runtime_point(target)
	var point: Vector2 = _world.get_runtime_point(state.actor).move_toward(state.walk_to, profile.walk_speed * elapsed)
	var arrived: bool = point == state.walk_to
	# A walk to a thing stays in the region they share, even where the straight line
	# passes nearer another place; a walk that carries off changes region on the way.
	var region = _world.get_runtime_place(state.actor)
	if target == null:
		region = DomainId.place(found[0].carry_to) if arrived else _world.place_nearest(point)
	_entities.set_place(state.actor.id, region, point)
	_bring_held(state.actor)
	if arrived:
		state.stop_walking()
		if target != null:
			_begin(state, found[0], target)


func _may_take(state, takes_attached: bool, subject) -> bool:
	var reach := _reach(state.actor, subject)
	return reach == Reach.LOOSE or (reach == Reach.INSTALLED and takes_attached and _actors.site_wait(_site_of(subject)) <= 0.0)


## A thing where the actor is: loose, installed at a site, or out of reach (held,
## stored, part of a tool, or a site itself).
func _reach(actor, subject) -> Reach:
	var entity = _entities.get_entity(subject.id)
	if entity == null or entity.lifecycle != EntityInstance.Lifecycle.ACTIVE or not _world.are_co_located(actor, subject):
		return Reach.NONE
	if _is_site(subject):
		return Reach.NONE
	var result := Reach.LOOSE
	for name in RelationTypes.with_trait(RelationType.BOUND):
		for relation in _world.find_relations(DomainId.relation_type(name), subject):
			if name != AssemblyDefinition.BINDING_RELATION or not _is_site(relation.object):
				return Reach.NONE
			result = Reach.INSTALLED
	return result


## The work the thing is installed at, or null.
func _site_of(subject):
	for relation in _world.find_relations(DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), subject):
		if _is_site(relation.object):
			return relation.object
	return null


func _is_site(subject) -> bool:
	var entity = _entities.get_entity(subject.id) if subject.kind == RuntimeWorldRef.Kind.ENTITY else null
	var assembly = null if entity == null else _content.hosted_assembly(entity.type_id)
	return assembly != null and assembly.keeps_host


func _takes_attached(state, running) -> bool:
	return _content.get_actor_profile_definition(state.profile_id).acts.any(func(act):
		return act.takes_attached and act.resolution_id == running.resolution_definition.definition_id)


## Taking an installed part first takes it off, in the same commit and the same event.
func _loosened(outcome):
	var target = outcome.bindings.get_subject(TARGET_ROLE)
	for relation in _world.find_relations(DomainId.relation_type(AssemblyDefinition.BINDING_RELATION), target):
		if not _is_site(relation.object):
			continue
		var bindings = outcome.bindings.duplicate_binding()
		bindings.bind(SOURCE_ROLE, relation.object)
		var effects: Array = [ActionEffect.new(
			ActionEffect.Kind.DETACH, TARGET_ROLE, DomainId.relation_type(AssemblyDefinition.BINDING_RELATION))]
		effects.append_array(outcome.effects)
		return ActionOutcome.new(
			outcome.execution_id, outcome.action_id, bindings, effects, outcome.event_type, outcome.outcome_id)
	return outcome


## Takes what it holds to the act's place, walking where there are points. True
## while it was away from there.
func _carry_off(state, profile) -> bool:
	if _held(state.actor).is_empty():
		return false
	for act in profile.acts:
		if act.carry_to == &"" or _world.get_runtime_place(state.actor).value == act.carry_to:
			continue
		var there = DomainId.place(act.carry_to)
		var den = _world.get_runtime_point(RuntimeWorldRef.place(there))
		if den != null and _world.get_runtime_point(state.actor) != null:
			state.walk_to = den
			state.walk_act = act.id
			return true
		_entities.set_place(state.actor.id, there, den)
		_bring_held(state.actor)
		return true
	return false


## What an actor holds is where the actor is.
func _bring_held(actor) -> void:
	var here = _world.get_runtime_place(actor)
	for subject in _held(actor):
		if not _world.get_runtime_place(subject).equals(here) or _world.get_runtime_point(subject) != _world.get_runtime_point(actor):
			_entities.set_place(subject.id, here, _world.get_runtime_point(actor))


func _held(actor) -> Array:
	var held: Array = []
	for relation_name in RelationTypes.with_trait(RelationType.IN_HAND):
		held.append_array(_world.find_relations(DomainId.relation_type(relation_name), null, actor))
	return held.map(func(relation): return relation.subject)
