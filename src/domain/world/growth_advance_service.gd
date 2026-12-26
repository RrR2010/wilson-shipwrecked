class_name GrowthAdvanceService
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")

## Advances every growth rule over one segment of constant environment conditions,
## stretch by stretch, so one long advance equals many short ones. A host at its own
## cap, or in a full place, does not progress. Hosts are read once per call: a new
## product is evaluated from the next advance. It reads World truth only.

const EPSILON := 1.0e-9

var _entities
var _relations
var _query
var _definitions: Array
var _evaluator
var _random
## ComingDown, for rules by which what grew comes down.
var _down
## rule id -> {entity key -> the entity's revision when the rule did not select
## it}. Never saved.
var _outside: Dictionary = {}
## rule id -> [revisions, the things of a kind the rule could ever select]. Never saved.
var _within: Dictionary = {}
## What came down in this advance.
var _events: Array = []


func _init(entity_store, relation_store, world_query, definitions: Array, predicate_evaluator, run_random = null, coming_down = null) -> void:
	assert(entity_store != null and relation_store != null and world_query != null, "GrowthAdvanceService requires World stores and query")
	assert(predicate_evaluator != null, "GrowthAdvanceService requires predicate evaluator")
	_entities = entity_store
	_relations = relation_store
	_query = world_query
	_definitions = definitions.duplicate()
	_definitions.sort_custom(func(a, b): return String(a.id) < String(b.id))
	_evaluator = predicate_evaluator
	assert(coming_down != null or not definitions.any(func(rule): return rule.falls != null), "What grows and falls requires ComingDown")
	_down = coming_down
	_random = run_random if run_random != null else RunRandomState.new()


func advance(elapsed: float, conditions: Dictionary = {}) -> Dictionary:
	assert(is_finite(elapsed) and elapsed >= 0.0, "Growth elapsed must be finite and non-negative")
	var change_set = SemanticChangeSet.new()
	var diagnostics: Array[String] = []
	_events = []
	if elapsed > 0.0:
		for definition in _definitions:
			_advance_rule(definition, elapsed, conditions, change_set, diagnostics)
	return {"change_set": change_set, "diagnostics": diagnostics, "events": _events}


func _advance_rule(definition, elapsed: float, conditions: Dictionary, change_set, diagnostics: Array[String]) -> void:
	var factor := 1.0
	for condition in definition.conditions:
		factor *= condition.factor(float(conditions.get(condition.condition_id, 0.0)))
	var hosts: Array = _hosts(definition, diagnostics)
	if hosts.is_empty():
		return
	# place key -> live products there; kept up to date as this call creates.
	var population: Dictionary = _population(definition)
	var remaining := elapsed
	while remaining > EPSILON:
		var next_attempt := INF
		for host in hosts:
			host.rate = 0.0
			if _has_room(definition, host, population) and _qualifies(definition, host.subject):
				host.rate = factor / definition.seconds_per_attempt
			if host.rate > 0.0:
				next_attempt = minf(next_attempt, (1.0 - host.progress) / host.rate)
		if next_attempt == INF:
			break
		var segment := minf(remaining, next_attempt)
		for host in hosts:
			if host.rate > 0.0:
				host.progress += host.rate * segment
				if host.progress >= 1.0 - EPSILON:
					host.progress = 0.0
					# An earlier host in this same instant may have filled the place.
					if _has_room(definition, host, population) and _attempt_succeeds(definition, host):
						_create(definition, host, population, change_set, diagnostics)
		remaining -= segment
	for host in hosts:
		if not _has_room(definition, host, population):
			host.progress = 0.0
		_write(host, definition.progress_property, host.progress, diagnostics)
		if definition.chance < 1.0:
			_write(host, definition.cycle_property, host.cycle, diagnostics)


## Stable order: by entity id.
func _hosts(definition, diagnostics: Array[String]) -> Array:
	var result: Array = []
	for entity in _selectable(definition):
		if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
			continue
		if _known_outside(definition, entity):
			continue
		WorkMeter.add(&"growth_checks")
		var subject = RuntimeWorldRef.entity(entity.id)
		if not _query.has_authored_capability(subject, definition.required_capability):
			_remember_outside(definition, entity, subject)
			continue
		var progress: Variant = _query.get_instance_property(subject, definition.progress_property)
		var cycle: Variant = null if definition.cycle_property == null else _query.get_instance_property(subject, definition.cycle_property)
		progress = 0.0 if progress == null else progress
		cycle = 0 if cycle == null else cycle
		if not (progress is int or progress is float) or float(progress) < 0.0 or float(progress) >= 1.0 \
				or not (cycle is int or cycle is float) or float(cycle) < 0.0:
			diagnostics.append("Growth state is invalid: %s" % entity.id.sort_key())
			continue
		result.append({
			"entity_id": entity.id,
			"place_id": entity.place_id,
			"subject": subject,
			"progress": float(progress),
			"cycle": int(cycle),
			"rate": 0.0,
		})
	return result


## The things of a kind that can ever do what the rule asks, in the store's order.
func _selectable(definition) -> Array:
	if not RecomputeShortcuts.enabled or not _query.has_method("may_show_capability"):
		return _entities.entities()
	var state: int = _entities.kind_revision()
	if not _within.has(definition.id) or _within[definition.id][0] != state:
		_within[definition.id] = [state, _entities.entities().filter(func(entity):
			return _query.may_show_capability(entity, definition.required_capability))]
	return _within[definition.id][1]


## Whether this rule did not select the entity and nothing about it changed since.
func _known_outside(definition, entity) -> bool:
	return RecomputeShortcuts.enabled and _outside.get(definition.id, {}).get(entity.id.key(), -1) == _entities.revision_of(entity.id)


## Only a thing that shows nothing through parts: its selection follows from itself.
func _remember_outside(definition, entity, subject) -> void:
	if _query.has_method("shows_through_parts") and not _query.shows_through_parts(subject):
		_outside.get_or_add(definition.id, {})[entity.id.key()] = _entities.revision_of(entity.id)


func _population(definition) -> Dictionary:
	var result: Dictionary = {}
	for entity in _entities.entities():
		if entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and entity.type_id.equals(definition.product_type) \
				and (definition.falls == null or _is_down(definition, entity)):
			result[entity.place_id.key()] = int(result.get(entity.place_id.key(), 0)) + 1
	return result


func _has_room(definition, host, population: Dictionary) -> bool:
	if definition.falls != null and _hanging(definition, host).size() < definition.falls.hangs:
		return true
	if int(population.get(host.place_id.key(), 0)) >= definition.max_per_place:
		return false
	if definition.falls != null:
		return _lying_near(definition, host) < definition.max_per_host
	return _hanging(definition, host).size() < definition.max_per_host


## Its products still on the host, in the order they grew. What hangs until it falls
## may have become something else by then.
func _hanging(definition, host) -> Array:
	var result: Array = []
	for relation in _relations.get_incoming(host.subject, definition.relation_type):
		var entity = _entities.get_entity(relation.subject.id)
		if entity != null and entity.lifecycle == EntityInstance.Lifecycle.ACTIVE \
				and (definition.falls != null or entity.type_id.equals(definition.product_type)):
			result.append(entity)
	result.sort_custom(func(a, b): return a.id.sort_key().naturalnocasecmp_to(b.id.sort_key()) < 0)
	return result.map(func(entity): return RuntimeWorldRef.entity(entity.id))


func _is_down(definition, entity) -> bool:
	return _relations.get_outgoing(RuntimeWorldRef.entity(entity.id), definition.relation_type).is_empty()


## What came down from this host and still lies about, going by where it is.
func _lying_near(definition, host) -> int:
	var at = _entities.get_entity(host.entity_id).point
	return _entities.entities().filter(func(entity):
		return entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and entity.type_id.equals(definition.product_type) \
				and entity.place_id.equals(host.place_id) \
				and _is_down(definition, entity) \
				and (at == null or entity.point == null or entity.point.distance_to(at) <= definition.falls.within + 0.5)).size()


func _qualifies(definition, subject) -> bool:
	if definition.requirement == null:
		return true
	var bindings = RoleBinding.new()
	bindings.bind(&"subject", subject)
	return _evaluator.evaluate(definition.requirement, bindings).passed


## Keyed by (run seed, attempt number, rule, host): no shared random stream.
func _attempt_succeeds(definition, host) -> bool:
	if definition.chance >= 1.0:
		return true
	var key := "growth/%s/%s" % [definition.id, host.entity_id.sort_key()]
	var draw := RunRandomState.keyed_unit(_random.run_seed, host.cycle, key)
	host.cycle += 1
	return draw < definition.chance


func _create(definition, host, population: Dictionary, change_set, diagnostics: Array[String]) -> void:
	var product = EntityInstance.new(
		_entities.next_derived_id(host.entity_id, definition.id), definition.product_type, host.place_id
	)
	product.point = _entities.get_entity(host.entity_id).point
	var waiting: Array = [] if definition.falls == null else _hanging(definition, host)
	var added = _entities.add_entity(product)
	if not added.ok:
		diagnostics.append("Growth creation failed: %s" % String(added.code))
		return
	population[host.place_id.key()] = int(population.get(host.place_id.key(), 0)) + 1
	var subject = RuntimeWorldRef.entity(product.id)
	change_set.add(SemanticChange.lifecycle_change(subject))
	var falling = null
	if definition.falls != null and waiting.size() >= definition.falls.hangs:
		falling = subject if waiting.is_empty() else waiting[0]
	if falling == null or not falling.equals(subject):
		var related = _relations.add_relation(WorldRelation.new(definition.relation_type, subject, host.subject))
		if not related.ok:
			diagnostics.append("Growth relation failed: %s" % String(related.code))
			return
		change_set.add(SemanticChange.relation_change(subject, definition.relation_type, host.subject))
	if falling != null:
		_events.append_array(_down.let_down(falling, host.subject, definition.falls.within, definition.falls.event, host.cycle, change_set))


func _write(host, property_id, value: Variant, diagnostics: Array[String]) -> void:
	var current: Variant = _query.get_instance_property(host.subject, property_id)
	if current != null and is_equal_approx(float(current), float(value)):
		return
	var mutation = _entities.set_property_override(host.entity_id, property_id, value)
	if not mutation.ok:
		diagnostics.append("Growth property mutation failed: %s" % String(mutation.code))
