class_name InteractionReactor
extends RefCounted

## Carries out the composition rules (DOMAIN_OPERATIONS.md §15): a stimulus reaches a
## thing, the rules its parts fit say what comes of it, and the World's command port
## changes it. It names no object, form or material.
##
## Blows are delivered in the step they are set off by an act, or in the next when an
## effect sets them off, so a chain goes one link a step. What lasts (rain, air, water
## passing between things that touch) is added up and applied to a tenth of the things
## each step.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const SiteFunctions = preload("res://src/domain/world/site_functions.gd")
const StimulusDefinition = preload("res://src/domain/composition/stimulus_definition.gd")
const EffectDefinition = preload("res://src/domain/composition/effect_definition.gd")
const StimulusStore = preload("res://src/domain/world/stimulus_store.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")

const ACTOR: StringName = &"actor"
## Most blows delivered in one step; the rest wait their turn.
const STIMULI_PER_STEP := 32
## A blow this much above what a thing bears always tells, and this much below never
## does. Between the two it is drawn.
const CHANCE_MARGIN := 0.1
## Two things that differ by less than this in a state no longer exchange it.
const SETTLED_DIFFERENCE := 0.0001

var _entities
var _relations
var _content
var _store
var _commands
var _run_seed: int
## WorldQuery, kept only where some site changes what hangs on it.
var _world = null
## ExposureResolver, or null where nothing protects.
var _exposure
## ComingDown.
var _down
## Exposure stimuli some rule reads, in id order.
var _exposures: Array = []
## Contact stimuli that last and some rule reads, in id order.
var _seeping: Array = []
## Blows still deliverable in this step.
var _budget := STIMULI_PER_STEP
## RareLuck, or null where nothing rare happens.
var luck = null
var _events: Array = []
var _changes = null
## What his body felt of what he set off (BodyEffect): {effect, amount, need, rule, source}.
var _felt: Array = []
## Derived; brought up to date when what exists or is related changes.
var _known_kinds := -1
var _known_relations := -1
var _known_kind_changes := 0
var _known_relation_changes := 0
## subject key -> each composed active thing: {entity, subject, composition, order: its
## place among all, closed_in: shut in something, touching: keys of what it is in contact with, in order,
## partners: of those, the later ones that may share a state with it, group: the one it is in, or -1}.
var _things: Dictionary = {}
## Group -> its things that have a state, in order.
var _groups: Array = []


func _init(entities, relations, content, store, commands, run_random, exposure_resolver = null, coming_down = null, world = null) -> void:
	assert(content.composition != null, "InteractionReactor requires composition content")
	_entities = entities
	_relations = relations
	_content = content
	_store = store
	_commands = commands
	_run_seed = run_random.run_seed
	_exposure = exposure_resolver
	_down = coming_down
	_world = world if world != null and SiteFunctions.offered(content, SiteFunctions.DRIES) else null
	var read := {}
	for rule in content.composition.rules():
		read[rule.stimulus] = true
	for stimulus in content.composition.stimuli():
		if not read.has(stimulus.id):
			continue
		if stimulus.channel == StimulusDefinition.EXPOSURE:
			_exposures.append(stimulus)
		elif stimulus.unit == StimulusDefinition.PER_SECOND:
			_seeping.append(stimulus)


## Time under one weather; called for each stretch of it in a step.
func add_time(elapsed: float, weather: Dictionary) -> void:
	var strengths := {}
	for stimulus in _exposures:
		var strength: float = stimulus.strength_in(weather)
		if strength > 0.0:
			strengths[stimulus.id] = strength
	_store.add_time(elapsed, strengths)


## The step's own work: the blows that waited, then one group's slow changes.
## {events, change_set}
func advance() -> Dictionary:
	_begin()
	_store.turn += 1
	_budget = STIMULI_PER_STEP
	for stimulus in _store.take_waiting(_budget):
		_budget -= 1
		_deliver(stimulus)
	_advance_group(_store.turn % StimulusStore.SLOW_GROUPS)
	return _finish()


## What committed events set off in the things they happened to, in the same step, and
## in him when the act was his.
func react(events: Array) -> Dictionary:
	_begin()
	for event in events:
		if event.rare_id != &"" and luck != null:
			luck.came_about(event.rare_id, event.rare)
		var definition = _content.get_event_definition(event.event_type)
		if definition == null:
			continue
		for emission in definition.emissions:
			if not event.bindings.has(emission.to):
				continue
			var stimulus := {"stimulus": emission.stimulus, "strength": emission.strength, "source": null, "target": event.bindings.get_subject(emission.to),
				"doer": event.bindings.get_subject(ACTOR) if event.bindings.has(ACTOR) else null, "bindings": event.bindings}
			if _budget > 0:
				_budget -= 1
				_deliver(stimulus)
			else:
				_store.wait(stimulus)
	return _finish()


func _begin() -> void:
	_events = []
	_changes = SemanticChangeSet.new()
	_felt = []


func _finish() -> Dictionary:
	return {"events": _events, "change_set": _changes, "felt": _felt}


func _composition_of(entity):
	var definition = null if entity == null else _content.get_entity_definition(entity.type_id)
	return null if definition == null else definition.composition


func _entity(subject):
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return null
	var entity = _entities.get_entity(subject.id)
	return entity if entity != null and entity.lifecycle == entity.Lifecycle.ACTIVE else null


func _deliver(stimulus: Dictionary) -> void:
	var entity = _entity(stimulus.target)
	var composition = _composition_of(entity)
	if composition == null:
		return
	WorkMeter.add(&"stimuli")
	for reaction in _applying(composition, stimulus.stimulus, entity):
		if not _tells(stimulus, reaction) or not _happens(stimulus, reaction.rule):
			continue
		_feel(stimulus, reaction.rule)
		var before := _events.size()
		for use in reaction.effects:
			_apply(use, stimulus, reaction.rule.id)
		if reaction.rule.rare != null:
			luck.came_about(reaction.rule.id, reaction.rule.rare)
			for event in _events.slice(before):
				event.rare_id = reaction.rule.id
				event.rare = reaction.rule.rare
		if _composition_of(_entity(stimulus.target)) != composition:
			return


## The reactions to a stimulus the thing's states allow now; of a group, the most
## specific, which comes first.
func _applying(composition, stimulus_id: StringName, entity) -> Array:
	var result: Array = []
	var known = composition.reactions.get(stimulus_id)
	if known == null:
		return result
	var groups := {}
	for reaction in known:
		if groups.has(reaction.rule.group) or not _in_state(reaction.rule, composition, entity):
			continue
		if reaction.rule.group != &"":
			groups[reaction.rule.group] = true
		result.append(reaction)
	return result if result.size() < 2 else _in_order(result)


## What ends the thing or makes it another comes after what only happens to it, and
## of several such, what gives most easily gives first.
func _in_order(applying: Array) -> Array:
	var turning: Array = applying.filter(func(reaction): return reaction.turns)
	if turning.is_empty():
		return applying
	turning.sort_custom(func(a, b): return a.against < b.against if a.against != b.against else String(a.rule.id) < String(b.rule.id))
	return applying.filter(func(reaction): return not reaction.turns) + turning


func _in_state(rule, composition, entity) -> bool:
	if rule.stock != null and rule.stock != (entity.quantity != null and entity.quantity > 0):
		return false
	for axis_id in rule.state:
		var axis = _content.composition.axis(axis_id)
		if not composition.has_axis(axis) or not rule.state[axis_id].has(axis.band_in(entity)):
			return false
	return true


func _tells(stimulus: Dictionary, reaction: Dictionary) -> bool:
	if reaction.rule.against == &"":
		return true
	var over: float = stimulus.strength - reaction.against
	if over >= CHANCE_MARGIN:
		return true
	if over <= -CHANCE_MARGIN:
		return false
	var source: String = "" if stimulus.source == null else stimulus.source.sort_key()
	return RunRandomState.keyed_unit(_run_seed, _store.turn, "reaction|%s|%s|%s" % [reaction.rule.id, stimulus.target.sort_key(), source]) \
		< (over + CHANCE_MARGIN) / (2.0 * CHANCE_MARGIN)


## One draw per group: whichever of its rules applies, his luck is the same.
func _happens(stimulus: Dictionary, rule) -> bool:
	if rule.rare != null:
		if luck == null:
			return false
		return RunRandomState.keyed_unit(_run_seed, _store.turn, "rare|%s|%s" % [rule.id, stimulus.target.sort_key()]) \
				< luck.chance(rule.id, rule.rare, stimulus.get("bindings", RoleBinding.new()), stimulus.target)
	return rule.chance >= 1.0 or RunRandomState.keyed_unit(_run_seed, _store.turn, "chance|%s|%s" % [rule.draw_key(), stimulus.target.sort_key()]) < rule.chance


## Only who did the act feels it, and only he has a body that feels.
func _feel(stimulus: Dictionary, rule) -> void:
	var doer = stimulus.get("doer")
	if doer == null or not doer.equals(RuntimeWorldRef.wilson()):
		return
	for one in rule.wilson:
		_felt.append(one.merged({"rule": rule.id, "source": stimulus.target}))


func _apply(use: Dictionary, stimulus: Dictionary, rule_id: StringName) -> void:
	var effect = use.effect
	var target = stimulus.target
	# Who hears of it must be known before the thing is gone.
	var near: Array = [] if effect.emits.is_empty() else _touched_by(target)
	match effect.operation:
		EffectDefinition.CHANGE_STATE:
			_change(target, use.axis, use.axis.number_in(_entity(target)) + float(use.values[&"amount"]) * stimulus.strength)
		EffectDefinition.REMOVE:
			# Only the parts the rule is about go; what is left of the thing stays.
			if use.results.is_empty():
				if not _commands.remove_subject(target, _changes).ok:
					return
			elif not _commands.strip_subject(target, use.results, rule_id, _changes):
				return
		EffectDefinition.SPLIT, EffectDefinition.UNRELATE:
			var lets_go: bool = use.values.get(&"releases_contents", true)
			if not _commands.split_subject(target, use.results, lets_go, rule_id, _changes):
				return
		EffectDefinition.BECOME:
			if not _commands.become_subject(target, use.results, _changes):
				return
		EffectDefinition.LET_FALL:
			_let_fall(effect, use, stimulus)
			return
		EffectDefinition.MOVE:
			var doer = stimulus.get("doer")
			var from = null if doer == null else _down.point_of(doer)
			_events.append_array(_down.send(target, from, float(use.values[&"distance"]) * stimulus.strength, effect.event, _store.turn, _changes))
			return
		EffectDefinition.STRIKE_BACK:
			var struck = null if stimulus.get("doer") == null else _down.blow(stimulus.doer, target, stimulus.strength, _store.turn)
			if struck != null:
				_events.append(struck)
			return
	for emission in effect.emits:
		for thing in near:
			if thing.composition.reactions.has(emission.stimulus):
				_store.wait({"stimulus": emission.stimulus, "strength": emission.strength, "source": target, "target": thing.subject})
	if effect.event != &"":
		var bindings = RoleBinding.new()
		bindings.bind(&"target", target)
		_events.append(WorldEvent.new(DomainId.event_definition(effect.event), null, bindings,
			StringName("%s:%s:%d" % [effect.event, target.sort_key(), _store.turn])))


## What it sends goes to each thing that came down, a step later.
func _let_fall(effect, use: Dictionary, stimulus: Dictionary) -> void:
	for thing in _down.loose_on(stimulus.target):
		var share: float = float(use.values[&"share"]) * stimulus.strength * _down.looseness(thing)
		if RunRandomState.keyed_unit(_run_seed, _store.turn, "let_go|%s" % thing.sort_key()) >= share:
			continue
		_events.append_array(_down.let_down(thing, stimulus.target, float(use.values[&"reach"]), effect.event, _store.turn, _changes))
		for emission in effect.emits:
			_store.wait({"stimulus": emission.stimulus, "strength": emission.strength, "source": stimulus.target, "target": thing})


func _change(subject, axis, value: float) -> void:
	_entered(subject, axis, _commands.change_state(subject, axis, value, _changes))


## A band newly entered may set something off in the thing itself, a step later.
func _entered(subject, axis, band: StringName) -> void:
	if band == &"":
		return
	var composition = _composition_of(_entity(subject))
	for emission in axis.emissions_of(band):
		if composition.reactions.has(emission.stimulus):
			_store.wait({"stimulus": emission.stimulus, "strength": emission.strength, "source": null, "target": subject})


func _advance_group(index: int) -> void:
	_refresh_index()
	var owed: Dictionary = _store.take_time(index)
	if owed.elapsed <= 0.0:
		return
	for thing in _groups[index]:
		WorkMeter.add(&"state_checks")
		_expose(thing, owed.doses)
		for other in thing.partners:
			_even_out(thing, other, owed.elapsed)


func _expose(thing: Dictionary, doses: Dictionary) -> void:
	var by_axis := {}
	var kept := _kept(thing)
	for stimulus in _exposures:
		var share: float = stimulus.into_closed if thing.closed_in else 1.0
		if not doses.has(stimulus.id) or share == 0.0:
			continue
		for reaction in _applying(thing.composition, stimulus.id, thing.entity):
			for use in reaction.effects:
				var amount: float = float(use.values[&"amount"]) * doses[stimulus.id] * share * kept.get(use.effect.id, 1.0)
				if by_axis.has(use.axis):
					by_axis[use.axis].append([amount, stimulus])
				else:
					by_axis[use.axis] = [[amount, stimulus]]
	for axis in by_axis:
		var now: float = axis.number_in(thing.entity)
		if RecomputeShortcuts.enabled and _is_at_its_end(axis, now, by_axis[axis]):
			continue
		WorkMeter.add(&"state_updates")
		var total := 0.0
		for push in by_axis[axis]:
			total += push[0] * _reaching(thing.subject, push[1])
		_change(thing.subject, axis, now + total)


## What the site it hangs from or lies on makes of the effects of time and weather.
func _kept(thing: Dictionary) -> Dictionary:
	if _world == null:
		return {}
	for relation in _relations.get_outgoing(thing.subject):
		if RelationTypes.has_trait(relation.relation_type.value, RelationType.LOOSE):
			var numbers: Dictionary = SiteFunctions.at(_world, _content, _entities, relation.object, SiteFunctions.DRIES)
			if not numbers.is_empty():
				return numbers
	return {}


## At the end of its range and pushed further, nothing can come of it.
func _is_at_its_end(axis, now: float, pushes: Array) -> bool:
	for push in pushes:
		if not ((push[0] <= 0.0 and now <= axis.min_value) or (push[0] >= 0.0 and now >= axis.max_value)):
			return false
	return true


func _reaching(subject, stimulus) -> float:
	if _exposure == null or stimulus.protection == &"":
		return 1.0
	return _exposure.resolve(subject, stimulus.protection, 1.0).exposure_level


## Moves a state between two things that touch, toward the level both would share.
## What one gains the other loses.
func _even_out(thing: Dictionary, other: Dictionary, elapsed: float) -> void:
	for stimulus in _seeping:
		var theirs: Array = _applying(other.composition, stimulus.id, other.entity)
		for reaction in _applying(thing.composition, stimulus.id, thing.entity):
			for use in reaction.effects:
				var rate := _shared_rate(use, theirs)
				var here: float = use.axis.number_in(thing.entity)
				var there: float = use.axis.number_in(other.entity)
				if rate <= 0.0 or absf(here - there) < SETTLED_DIFFERENCE:
					continue
				WorkMeter.add(&"state_updates")
				var room: float = thing.composition.capacity_of(use.axis)
				var other_room: float = other.composition.capacity_of(use.axis)
				var level: float = (here * room + there * other_room) / (room + other_room)
				var moved: float = (here - level) * room * (1.0 - exp(-rate * elapsed))
				var bands: Array = _commands.transfer_state(thing.subject, other.subject, use.axis, moved, _changes)
				_entered(thing.subject, use.axis, bands[0])
				_entered(other.subject, use.axis, bands[1])


## As fast as the slower of the two lets it pass; 0 when the other takes no part.
func _shared_rate(use: Dictionary, theirs: Array) -> float:
	for reaction in theirs:
		for other_use in reaction.effects:
			if other_use.axis == use.axis:
				return minf(float(use.values[&"rate"]), float(other_use.values[&"rate"]))
	return 0.0


func _touched_by(subject) -> Array:
	_refresh_index()
	var thing = _things.get(subject.key())
	return [] if thing == null else thing.touching.map(func(key): return _things[key]).filter(func(other): return _entity(other.subject) != null)


func _refresh_index() -> void:
	if _entities.kind_revision() == _known_kinds and _relations.revision() == _known_relations:
		return
	var kinds = _entities.kind_log().after(_known_kind_changes)
	var ends = _relations.change_log().after(_known_relation_changes)
	_known_kinds = _entities.kind_revision()
	_known_relations = _relations.revision()
	_known_kind_changes = _entities.kind_log().cursor()
	_known_relation_changes = _relations.change_log().cursor()
	if _groups.is_empty() or kinds == null or ends == null or not RecomputeShortcuts.enabled:
		_index_all()
	else:
		_index_changed(kinds, ends)


func _index_all() -> void:
	_things = {}
	_groups = []
	for index in StimulusStore.SLOW_GROUPS:
		_groups.append([])
	var entities: Array = _entities.entities()
	WorkMeter.add(&"contact_index", entities.size())
	for entity in entities:
		_index_thing(RuntimeWorldRef.entity(entity.id))
	WorkMeter.add(&"contact_index", _things.size())
	for key in _things:
		_index_contacts(_things[key])
	for key in _things:
		_index_partners(_things[key])


## Only what a change can reach: the things themselves, what they touch or touched,
## and what is shut in them.
func _index_changed(kinds: Array, ends: Array) -> void:
	var reached := {}
	for subject in kinds + ends:
		if subject.kind != RuntimeWorldRef.Kind.ENTITY or reached.has(subject.key()):
			continue
		reached[subject.key()] = subject
		if _things.has(subject.key()):
			for key in _things[subject.key()].touching:
				reached[key] = _things[key].subject
	var made := {}
	for subject in kinds:
		if made.has(subject.key()):
			continue
		made[subject.key()] = true
		_index_thing(subject)
		# What it lies on or in did not know it while it had no parts.
		for relation in _relations.get_outgoing(subject):
			if RelationTypes.has_trait(relation.relation_type.value, RelationType.TOUCHES):
				reached[relation.object.key()] = relation.object
	var pending: Array = reached.values()
	while not pending.is_empty():
		var holder = pending.pop_back()
		for type_id in RelationTypes.ids_with_trait(RelationType.TOUCHES) + RelationTypes.ids_with_trait(RelationType.CONCEALS):
			for relation in _relations.get_incoming(holder, type_id):
				if not reached.has(relation.subject.key()):
					reached[relation.subject.key()] = relation.subject
					pending.append(relation.subject)
	WorkMeter.add(&"contact_index", reached.size())
	var things: Array = reached.keys().filter(func(key): return _things.has(key)).map(func(key): return _things[key])
	for thing in things:
		_index_contacts(thing)
	for thing in things:
		_index_partners(thing)


## The thing as it is now, in place of what was known of it.
func _index_thing(subject) -> void:
	var known = _things.get(subject.key())
	if known != null:
		_things.erase(subject.key())
		if known.group >= 0:
			_groups[known.group].remove_at(_groups[known.group].bsearch_custom(known, _comes_before))
	var entity = _entity(subject)
	var composition = _composition_of(entity)
	if composition == null:
		return
	var thing := {"entity": entity, "subject": subject, "composition": composition, "order": subject.sort_key(), "closed_in": false, "touching": [], "partners": [], "group": -1}
	_things[subject.key()] = thing
	if composition.axes.is_empty():
		return
	thing.group = String(entity.id.value).hash() % StimulusStore.SLOW_GROUPS
	_groups[thing.group].insert(_groups[thing.group].bsearch_custom(thing, _comes_before), thing)


func _comes_before(thing: Dictionary, other: Dictionary) -> bool:
	return thing.order < other.order


## An open thing keeps nothing off; what holds that one may. What is not described by
## parts says nothing of its mouth, and counts as closed as it always did.
func _is_closed_in(subject) -> bool:
	var passed := {}
	while not passed.has(subject.key()):
		passed[subject.key()] = true
		var holder = null
		for type_id in RelationTypes.ids_with_trait(RelationType.CONCEALS):
			for relation in _relations.get_outgoing(subject, type_id):
				holder = relation.object
		if holder == null:
			return false
		if not _things.has(holder.key()) or _things[holder.key()].composition.is_closed():
			return true
		subject = holder
	return false


func _index_contacts(thing: Dictionary) -> void:
	thing.closed_in = _is_closed_in(thing.subject)
	thing.touching = []
	for relation in _relations.get_outgoing(thing.subject) + _relations.get_incoming(thing.subject):
		var other = relation.object if relation.subject.equals(thing.subject) else relation.subject
		if RelationTypes.has_trait(relation.relation_type.value, RelationType.TOUCHES) and _things.has(other.key()) and not thing.touching.has(other.key()):
			thing.touching.append(other.key())
	if thing.touching.size() > 1:
		thing.touching.sort_custom(func(a, b): return String(a) < String(b))


func _index_partners(thing: Dictionary) -> void:
	thing.partners = []
	if thing.composition.axes.is_empty():
		return
	for key in thing.touching:
		var other: Dictionary = _things[key]
		if thing.order < other.order and not other.composition.axes.is_empty():
			thing.partners.append(other)
