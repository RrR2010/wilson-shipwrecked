class_name QuantityReplenishmentAdvanceService
extends RefCounted

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")

## Advances every authored renewal rule over one segment of constant environment
## conditions. Progress is linear inside each stretch of constant rate; a stretch ends
## exactly when the next attempt completes, so one long advance equals the same time
## split into many short ones. Scarcity is computed per definition from total stock /
## total capacity of its own members, never from Wilson's state or perception.

const EPSILON := 1.0e-9

var _entities
var _query
var _definitions: Array
var _evaluator
var _random
## rule id -> {entity key -> the entity's revision when the rule did not select
## it}. Never saved.
var _outside: Dictionary = {}
## rule id -> [revisions, the things of a kind the rule could ever select]. Never saved.
var _within: Dictionary = {}


## `definitions` is one QuantityReplenishmentDefinition or an Array of them.
## `predicate_evaluator` is needed by rules with requirements; `run_random` supplies
## the run seed for keyed chance.
func _init(entity_store, world_query, definitions, predicate_evaluator = null, run_random = null) -> void:
	assert(entity_store != null, "QuantityReplenishmentAdvanceService requires EntityStore")
	assert(world_query != null, "QuantityReplenishmentAdvanceService requires WorldQuery")
	assert(definitions != null, "QuantityReplenishmentAdvanceService requires definitions")
	_entities = entity_store
	_query = world_query
	_definitions = (definitions as Array).duplicate() if definitions is Array else [definitions]
	_definitions.sort_custom(func(a, b): return String(a.id) < String(b.id))
	for definition in _definitions:
		assert(definition.requirement == null and definition.partner_requirement == null or predicate_evaluator != null, "Renewal requirements need a predicate evaluator")
	_evaluator = predicate_evaluator
	_random = run_random if run_random != null else RunRandomState.new()


func advance(elapsed: float, conditions: Dictionary = {}) -> Dictionary:
	assert(is_finite(elapsed) and elapsed >= 0.0, "Replenishment elapsed must be finite and non-negative")
	var change_set = SemanticChangeSet.new()
	var diagnostics: Array[String] = []
	var regrown_units := 0
	# One entity has one stock, so the first rule by id that selects it owns it.
	var claimed: Dictionary = {}
	for definition in _definitions:
		var patches: Array = _patches(definition, claimed, diagnostics)
		if elapsed > 0.0 and not patches.is_empty():
			regrown_units += _advance_pool(definition, patches, elapsed, conditions, change_set, diagnostics)
	return _result(change_set, regrown_units, diagnostics)


func _advance_pool(definition, patches: Array, elapsed: float, conditions: Dictionary, change_set, diagnostics: Array[String]) -> int:
	var regrown_units := 0
	var condition_factor := 1.0
	for condition in definition.conditions:
		condition_factor *= condition.factor(float(conditions.get(condition.condition_id, 0.0)))
	var remaining := elapsed
	while remaining > EPSILON:
		var multiplier := _scarcity_multiplier(definition, patches) * condition_factor
		var next_gain_time := INF
		for patch in patches:
			patch.rate = 0.0
			if patch.quantity < patch.capacity and _is_satisfied(definition, patch.subject):
				patch.rate = multiplier * patch.capacity / definition.seconds_empty_to_full
			if patch.rate > 0.0:
				next_gain_time = minf(next_gain_time, (1.0 - patch.progress) / patch.rate)
		if next_gain_time == INF:
			break
		var segment := minf(remaining, next_gain_time)
		for patch in patches:
			if patch.rate > 0.0:
				patch.progress += patch.rate * segment
				if patch.progress >= 1.0 - EPSILON:
					patch.progress = 0.0
					if _attempt_succeeds(definition, patch):
						_gain_unit(patch, change_set)
						regrown_units += 1
		remaining -= segment

	for patch in patches:
		if patch.quantity >= patch.capacity:
			patch.progress = 0.0
		_write(patch, definition.progress_property, patch.progress, diagnostics)
		if definition.chance < 1.0:
			_write(patch, definition.cycle_property, patch.cycle, diagnostics)
	return regrown_units


func _patches(definition, claimed: Dictionary, diagnostics: Array[String]) -> Array:
	var result: Array = []
	for entity in _selectable(definition):
		if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
			continue
		if _known_outside(definition, entity):
			continue
		WorkMeter.add(&"renewal_checks")
		var subject = RuntimeWorldRef.entity(entity.id)
		# A capacity a whole only shows belongs to its part.
		if _query.has_method("lending_part") and _query.lending_part(subject, definition.capacity_property) != null:
			continue
		var raw_capacity: Variant = _query.get_instance_property(subject, definition.capacity_property)
		if raw_capacity == null or definition.required_capability != null and not _query.has_authored_capability(subject, definition.required_capability):
			_remember_outside(definition, entity, subject)
			continue
		var key: String = entity.id.sort_key()
		if claimed.has(key):
			diagnostics.append("Renewal rule %s skips %s: already renewed by %s" % [definition.id, key, claimed[key]])
			continue
		claimed[key] = definition.id
		var quantity: Variant = entity.quantity
		if not (raw_capacity is int or raw_capacity is float) or not (quantity is int or quantity is float):
			diagnostics.append("Replenishment patch lacks numeric capacity or quantity: %s" % key)
			continue
		var capacity_value := float(raw_capacity)
		if not is_finite(capacity_value) or capacity_value <= 0.0 or not is_equal_approx(capacity_value, roundf(capacity_value)):
			diagnostics.append("Replenishment capacity must be a positive whole number: %s" % key)
			continue
		var progress_value: Variant = _query.get_instance_property(subject, definition.progress_property)
		if progress_value == null:
			progress_value = 0.0
		if not (progress_value is int or progress_value is float) or not _query.validate_property_value(definition.progress_property, progress_value) or float(progress_value) >= 1.0:
			diagnostics.append("Replenishment progress is invalid: %s" % key)
			continue
		var cycle_value: Variant = null
		if definition.chance < 1.0:
			cycle_value = _query.get_instance_property(subject, definition.cycle_property)
			if cycle_value == null:
				cycle_value = 0
			if not (cycle_value is int or cycle_value is float) or float(cycle_value) < 0.0:
				diagnostics.append("Replenishment attempt counter is invalid: %s" % key)
				continue
		result.append({
			"entity_id": entity.id,
			"subject": subject,
			"capacity": capacity_value,
			"quantity": float(quantity),
			"progress": float(progress_value),
			"cycle": 0 if cycle_value == null else int(cycle_value),
			"rate": 0.0,
		})
	return result


## The things that can ever show what the rule asks, in the store's order; which they
## are changes only with what things there are and which properties they override.
func _selectable(definition) -> Array:
	if not RecomputeShortcuts.enabled or not _query.has_method("may_show_property"):
		return _entities.entities()
	var state := [_entities.kind_revision(), _entities.overrides_revision()]
	if not _within.has(definition.id) or _within[definition.id][0] != state:
		_within[definition.id] = [state, _entities.entities().filter(func(entity):
			return _query.may_show_property(entity, definition.capacity_property) \
				and (definition.required_capability == null or _query.may_show_capability(entity, definition.required_capability)))]
	return _within[definition.id][1]


## Whether this rule did not select the entity and nothing about it changed since.
func _known_outside(definition, entity) -> bool:
	return RecomputeShortcuts.enabled and _outside.get(definition.id, {}).get(entity.id.key(), -1) == _entities.revision_of(entity.id)


## Only a thing that shows nothing through parts: its selection follows from itself.
func _remember_outside(definition, entity, subject) -> void:
	if _query.has_method("shows_through_parts") and not _query.shows_through_parts(subject):
		_outside.get_or_add(definition.id, {})[entity.id.key()] = _entities.revision_of(entity.id)


func _is_satisfied(definition, subject) -> bool:
	if definition.requirement != null and not _passes(definition.requirement, &"subject", subject):
		return false
	if definition.partner_relation_type == null:
		return true
	for relation in _query.get_outgoing_relations(subject, definition.partner_relation_type):
		if _query.is_live_subject(relation.object) and _passes(definition.partner_requirement, &"partner", relation.object):
			return true
	return false


func _passes(predicate, role: StringName, subject) -> bool:
	var bindings = RoleBinding.new()
	bindings.bind(role, subject)
	return _evaluator.evaluate(predicate, bindings).passed


## Keyed by (run seed, attempt number, rule, subject): no shared random stream.
func _attempt_succeeds(definition, patch) -> bool:
	if definition.chance >= 1.0:
		return true
	var key := "renewal/%s/%s" % [definition.id, patch.entity_id.sort_key()]
	var draw := RunRandomState.keyed_unit(_random.run_seed, patch.cycle, key)
	patch.cycle += 1
	return draw < definition.chance


func _scarcity_multiplier(definition, patches: Array) -> float:
	var stock := 0.0
	var total := 0.0
	for patch in patches:
		stock += patch.quantity
		total += patch.capacity
	var ratio := stock / total
	var scarcity := clampf((definition.scarcity_threshold - ratio) / definition.scarcity_threshold, 0.0, 1.0)
	return 1.0 + (definition.max_multiplier - 1.0) * scarcity


func _gain_unit(patch, change_set) -> void:
	var result = _entities.change_quantity(patch.entity_id, 1)
	if not result.ok:
		return
	patch.quantity += 1.0
	change_set.add(SemanticChange.quantity_change(patch.subject))


func _write(patch, property_id, value: Variant, diagnostics: Array[String]) -> void:
	var current: Variant = _query.get_instance_property(patch.subject, property_id)
	if current != null and is_equal_approx(float(current), float(value)):
		return
	var mutation = _entities.set_property_override(patch.entity_id, property_id, value)
	if not mutation.ok:
		diagnostics.append("Replenishment property mutation failed: %s" % String(mutation.code))


func _result(change_set, regrown_units: int, diagnostics: Array[String]) -> Dictionary:
	return {
		"change_set": change_set,
		"regrown_units": regrown_units,
		"diagnostics": diagnostics,
	}
