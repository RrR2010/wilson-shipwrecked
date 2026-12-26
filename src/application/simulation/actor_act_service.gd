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

const ActorActDefinition = preload("res://src/domain/actors/actor_act_definition.gd")
const AreaSense = preload("res://src/domain/world/area_sense.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")

const ACTOR_ROLE: StringName = &"actor"
const TARGET_ROLE: StringName = &"target"
## The site an installed part was taken off, for whoever perceives it.
const SOURCE_ROLE: StringName = &"source"
## GUARDS_AND_CALIBRATION.md §11.12: an installed part of one work at most this often.
const ATTACHED_EVERY := 600.0

const SMELL: StringName = &"smell"
## How big Wilson is to the others.
const WILSON_SIZE: StringName = &"L"
const FLEEING := ActorActDefinition.FLEEING

enum Reach { NONE, LOOSE, INSTALLED }

var _actors
var _entities
var _world
var _content
var _executions
var _commands
var _run_seed: int
var _sense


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
	_sense = AreaSense.new(entities, world_query, content)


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
		if _runs(state, profile, running, elapsed):
			continue
		if running != null:
			_progress(state, running, elapsed, events, changes)
			continue
		if state.walk_to != null:
			_walk(state, profile, elapsed)
			continue
		if _hide(state, profile):
			continue
		state.act_cooldown = maxf(0.0, state.act_cooldown - elapsed)
		# It lingers with what it took until its next turn, then makes off with it.
		if state.act_cooldown > 0.0 or _carry_off(state, profile):
			continue
		if not _start(state, profile):
			_roam(state, profile)
	return {"events": events, "change_set": changes}


## Runs from a bigger being that is too near, to its home or just away, leaving what
## it was about. True while that is all it does.
func _runs(state, profile, running, elapsed: float) -> bool:
	if profile.wary_within <= 0.0:
		return false
	var here = _world.get_runtime_point(state.actor)
	if here == null:
		return false
	var threat = _nearest_bigger(state.actor, profile, here)
	if threat == null and state.walk_act != FLEEING:
		return false
	if running != null and running.committed:
		return false
	if threat != null:
		if running != null:
			_executions.interrupt(running.execution_id)
			_executions.forget(running.execution_id)
		state.stop_walking()
		state.walk_act = FLEEING
		if profile.home != &"":
			state.walk_to = _world.get_runtime_point(RuntimeWorldRef.place(DomainId.place(profile.home)))
		else:
			var away: Vector2 = here - threat
			state.walk_to = here + (Vector2.RIGHT if away == Vector2.ZERO else away.normalized()) * profile.wary_within
	var point: Vector2 = here.move_toward(state.walk_to, profile.walk_speed * elapsed)
	var region = _world.place_nearest(point)
	_entities.set_place(state.actor.id, _world.get_runtime_place(state.actor) if region == null else region, point)
	_bring_held(state.actor)
	if point == state.walk_to:
		state.stop_walking()
	return true


## The point of the nearest bigger being within the distance it minds, or null.
func _nearest_bigger(actor, profile, here: Vector2):
	var nearest = null
	var beings: Array = [[RuntimeWorldRef.wilson(), WILSON_SIZE]]
	for other in _actors.states():
		var its = _content.get_actor_profile_definition(other.profile_id)
		if its != null and not other.actor.equals(actor) and _world.is_live_subject(other.actor):
			beings.append([other.actor, its.size])
	for being in beings:
		var point = _world.get_runtime_point(being[0])
		if point == null or TraitSchema.SIZES.find(being[1]) <= TraitSchema.SIZES.find(profile.size) or here.distance_to(point) > profile.wary_within:
			continue
		if nearest == null or here.distance_to(point) < here.distance_to(nearest):
			nearest = point
	return nearest


func _progress(state, running, elapsed: float, events: Array, changes) -> void:
	# The thing left or someone else has it: give up.
	if not running.committed and not _holds(state.actor, running.bindings.get_subject(TARGET_ROLE)) and not _may_take(state, _takes_attached(state, running), running.bindings.get_subject(TARGET_ROLE)):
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


func _start(state, profile) -> bool:
	for act in profile.acts:
		var found: Array = []
		var installed: Array = []
		if not act.drawn_by.is_empty():
			var drawn = _drawn_to(state, act)
			if drawn != null and _go_to(state, act, drawn):
				return true
			continue
		for entity in _entities.entities():
			var subject = RuntimeWorldRef.entity(entity.id)
			if subject.equals(state.actor) or not _may_take(state, act.takes_attached, subject) \
					or _puts_off(act, subject):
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
		if _go_to(state, act, target):
			return true
	return false


## Walks to the thing, or acts on it where it is; false when it cannot.
func _go_to(state, act, target) -> bool:
	if _is_away(state.actor, target, act.resolution_id):
		state.walk_to = _world.get_runtime_point(target)
		state.walk_target = target
		state.walk_act = act.id
		return true
	return _begin(state, act, target, act.resolution_id)


## Not what it takes, or Wilson is too near to it.
func _puts_off(act, subject) -> bool:
	return act.but_not.any(func(tag): return _world.has_authored_capability(subject, DomainId.capability(tag))) \
			or _is_watched(act, _world.get_runtime_point(subject))


func _is_watched(act, point) -> bool:
	var his = _world.get_runtime_point(RuntimeWorldRef.wilson())
	return act.unseen_within > 0.0 and point != null and his != null and his.distance_to(point) < act.unseen_within


## Goes to leave what it holds behind something big elsewhere, where Wilson is not.
## True while it is about that.
func _hide(state, profile) -> bool:
	var held := _held(state.actor)
	for act in profile.acts:
		if held.is_empty() or act.hides == &"":
			continue
		var here = _world.get_runtime_place(state.actor)
		var spots: Array = _entities.entities().filter(func(entity):
			return entity.point != null and entity.place_id != null and not entity.place_id.equals(here) and _is_big(entity) \
				and not _is_watched(act, entity.point))
		if spots.is_empty():
			return false
		spots.sort_custom(func(a, b): return a.id.sort_key() < b.id.sort_key())
		var spot = spots[mini(int(_draw(state, "hide") * spots.size()), spots.size() - 1)]
		state.walk_to = spot.point + Vector2.from_angle(_draw(state, "behind") * TAU)
		state.walk_act = act.id
		return true
	return false


func _is_big(entity) -> bool:
	var composition = _world.composition_of(RuntimeWorldRef.entity(entity.id))
	var main = null if composition == null else composition.main_part()
	return main != null and main.size == TraitSchema.SIZES.back()


## With nothing to take here it goes to look elsewhere.
func _roam(state, profile) -> void:
	if profile.roams <= 0.0 or _world.get_runtime_point(state.actor) == null:
		return
	var here = _world.get_runtime_place(state.actor)
	var places: Array = _content.place_definitions().filter(func(place):
		return not place.id.equals(here) and _world.get_runtime_point(RuntimeWorldRef.place(place.id)) != null)
	if places.is_empty():
		return
	places.sort_custom(func(a, b): return a.id.sort_key() < b.id.sort_key())
	state.act_count += 1
	state.walk_to = _world.get_runtime_point(RuntimeWorldRef.place(places[mini(int(_draw(state, "roam") * places.size()), places.size() - 1)].id))
	state.walk_act = profile.acts[0].id
	state.act_cooldown = profile.roams


func _draw(state, what: String) -> float:
	return RunRandomState.keyed_unit(_run_seed, state.act_count + 1, "actor_%s|%s" % [what, state.actor.sort_key()])


func _holds(actor, subject) -> bool:
	return _held(actor).any(func(held): return held.equals(subject))


## The thing whose smell draws it most where it stands, among those it may take.
func _drawn_to(state, act):
	var best = null
	var strongest := 0.0
	for found in _sense.reaching(state.actor, SMELL):
		if not _may_take(state, act.takes_attached, found.subject) \
				or not act.wants.all(func(tag): return _world.has_authored_capability(found.subject, DomainId.capability(tag))):
			continue
		for quality in act.drawn_by:
			var strength: float = found.qualities.get(quality, 0.0)
			if strength > strongest and strength >= act.least_smell:
				strongest = strength
				best = found.subject
	return best


## Whether it must walk to the thing before acting on it: only where both have a
## point, and not for an act done at range.
func _is_away(actor, target, resolution_id: StringName) -> bool:
	var from = _world.get_runtime_point(actor)
	var to = _world.get_runtime_point(target)
	var resolution = _content.get_action_resolution_definition(resolution_id)
	return from != null and to != null and from != to and not _content.get_action_definition(resolution.action_id).at_range


## Starts the act on a thing within reach; false when it cannot start.
func _begin(state, act, target, resolution_id: StringName) -> bool:
	var resolution = _content.get_action_resolution_definition(resolution_id)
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
	if found.is_empty() or target != null and (not _may_take(state, found[0].takes_attached, target) or _is_watched(found[0], _world.get_runtime_point(target))):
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
		region = DomainId.place(found[0].carry_to) if arrived and found[0].carry_to != &"" else _world.place_nearest(point)
	_entities.set_place(state.actor.id, region, point)
	_bring_held(state.actor)
	if arrived:
		state.stop_walking()
		if target != null:
			_begin(state, found[0], target, found[0].resolution_id)
		elif found[0].hides != &"" and not _held(state.actor).is_empty():
			_begin(state, found[0], _held(state.actor)[0], found[0].hides)


func _may_take(state, takes_attached: bool, subject) -> bool:
	var reach := _reach(state.actor, subject)
	return reach == Reach.LOOSE or (reach == Reach.INSTALLED and takes_attached and _actors.site_wait(_site_of(subject)) <= 0.0)


## A thing where the actor is: loose, installed at a site, or out of reach (held,
## stored, part of a tool, or a site itself).
func _reach(actor, subject) -> Reach:
	var entity = _entities.get_entity(subject.id)
	if entity == null or entity.lifecycle != EntityInstance.Lifecycle.ACTIVE or not _world.are_co_located(actor, subject) \
			or _world.out_of_reach(subject):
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
