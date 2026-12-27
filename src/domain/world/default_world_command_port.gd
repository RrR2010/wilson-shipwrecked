class_name DefaultWorldCommandPort
extends RefCounted

const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const WorldCommitResult = preload("res://src/domain/world/world_commit_result.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const Possession = preload("res://src/domain/world/possession.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

const ComingApart = preload("res://src/domain/world/coming_apart.gd")

## The trigger of a transformation that says what an object opens into.
const SPLIT_TRIGGER: StringName = &"split"
const RELEASED_CODE: StringName = &"held_released"

## Owner-local mutation boundary for committed ActionOutcome effects.
## Prevalidation simulates relation presence and quantity values in effect order so
## the supported mutation set is logically transactional without generic rollback.

const HandRoom = preload("res://src/domain/world/hand_room.gd")
## Metres from him that what he puts down comes to lie.
const BESIDE := 0.45

var _entities
var _relations
var _property_schema_query
var _transformations
var _assemblies
var _coming_apart


func _init(entities, relations, property_schema_query = null, transformations = null, assemblies = null) -> void:
	assert(entities != null, "DefaultWorldCommandPort requires EntityStore")
	assert(relations != null, "DefaultWorldCommandPort requires WorldRelationStore")
	_entities = entities
	_relations = relations
	_property_schema_query = property_schema_query
	_transformations = transformations
	_assemblies = assemblies
	_coming_apart = null if transformations == null else ComingApart.new(entities, relations, transformations)


func apply_outcome(committed):
	assert(committed != null, "apply_outcome requires ActionOutcome")
	var validation_errors: Array[String] = []
	var outcome = _aimed_at_parts(committed, validation_errors)
	## part key -> true once the batch attaches it somewhere.
	var attaching: Dictionary = {}
	var relation_shadow: Dictionary = {}
	var relation_pending: Dictionary = {}
	var quantity_shadow: Dictionary = {}
	## subject key -> the transformation found for it before the batch mutates anything.
	var forms: Dictionary = {}
	## subject key -> true once the batch transforms or destroys it.
	var ended: Dictionary = {}
	var property_shadow: Dictionary = {}
	## part key -> true once the batch takes it off what it was part of.
	var detached: Dictionary = {}
	# Another actor may have taken a participant since the act began.
	if outcome.bindings.has(&"actor"):
		for role in outcome.bindings.role_names():
			if role != &"actor" and Possession.held_by_other(_relations, outcome.bindings.get_subject(role), outcome.bindings.get_subject(&"actor")):
				validation_errors.append("Another actor holds %s" % String(role))
	for effect in outcome.effects:
		if _touches_any(effect, outcome.bindings, ended):
			validation_errors.append("No effect may follow a transformation or destruction of its subject")
			continue
		var gone := _gone_participant(effect, outcome.bindings)
		if gone != "":
			validation_errors.append("Effect on a destroyed thing: %s" % gone)
			continue
		if _assemblies != null:
			var refused: String = _assemblies.refusal(effect, outcome.bindings, detached)
			if refused != "":
				validation_errors.append(refused)
				continue
		if _attaches(effect) and outcome.bindings.has(effect.subject_role):
			var part_key = outcome.bindings.get_subject(effect.subject_role).key()
			if attaching.has(part_key):
				validation_errors.append("One thing attached twice in a batch")
				continue
			attaching[part_key] = true
		if effect.kind == ActionEffect.Kind.DETACH and RelationTypes.has_trait(effect.semantic_id.value, RelationType.BINDS_PART) \
				and outcome.bindings.has(effect.subject_role):
			detached[outcome.bindings.get_subject(effect.subject_role).key()] = true
		match effect.kind:
			ActionEffect.Kind.ASSEMBLE:
				if _assemblies == null:
					validation_errors.append("ASSEMBLE needs the assembly service")
				for slot_name in effect.value:
					for role in effect.value[slot_name]:
						if outcome.bindings.has(role) and ended.has(outcome.bindings.get_subject(role).key()):
							validation_errors.append("A part was already used in this batch: %s" % String(role))
						elif outcome.bindings.has(role):
							ended[outcome.bindings.get_subject(role).key()] = true
			ActionEffect.Kind.TRANSFORM:
				_validate_transformation(effect, outcome.bindings, validation_errors, forms)
				_end(effect, outcome.bindings, ended)
				_end_wholes(effect, outcome.bindings, ended)
			ActionEffect.Kind.RELEASE_HELD:
				if not outcome.bindings.has(effect.subject_role) \
						or outcome.bindings.get_subject(effect.subject_role).kind != RuntimeWorldRef.Kind.ENTITY \
						or not _entities.has_entity(outcome.bindings.get_subject(effect.subject_role).id):
					validation_errors.append("Effect subject must be an existing entity: %s" % String(effect.subject_role))
				else:
					for relation in _held_relations(outcome.bindings.get_subject(effect.subject_role)):
						relation_shadow[relation.key()] = false
			ActionEffect.Kind.DESTROY, ActionEffect.Kind.DETACH:
				if not outcome.bindings.has(effect.subject_role) \
						or outcome.bindings.get_subject(effect.subject_role).kind != RuntimeWorldRef.Kind.ENTITY \
						or not _entities.has_entity(outcome.bindings.get_subject(effect.subject_role).id):
					validation_errors.append("Effect subject must be an existing entity: %s" % String(effect.subject_role))
				elif effect.kind == ActionEffect.Kind.DESTROY:
					_end(effect, outcome.bindings, ended)
					_end_wholes(effect, outcome.bindings, ended)
			ActionEffect.Kind.CHANGE_PROPERTY:
				_validate_property_change(effect, outcome.bindings, validation_errors, property_shadow)
			_:
				_validate_effect(effect, outcome, validation_errors, relation_shadow, relation_pending, quantity_shadow)
				if effect.kind == ActionEffect.Kind.SET_PROPERTY and outcome.bindings.has(effect.subject_role):
					property_shadow[_property_key(outcome.bindings.get_subject(effect.subject_role), effect)] = effect.value
	if not validation_errors.is_empty():
		return WorldCommitResult.new(false, [], [], validation_errors)

	var mutation_results: Array = []
	var change_set = SemanticChangeSet.new()
	for effect in outcome.effects:
		var result = null
		match effect.kind:
			ActionEffect.Kind.ASSEMBLE:
				result = _assemblies.assemble(effect, outcome.bindings, change_set)
			ActionEffect.Kind.TRANSFORM:
				var subject = outcome.bindings.get_subject(effect.subject_role)
				var held: Array = _slots_held(subject)
				result = _transformations.apply(subject, forms[subject.key()], change_set)
				result = _settled(result, subject, held, change_set)
			ActionEffect.Kind.DESTROY:
				var subject = outcome.bindings.get_subject(effect.subject_role)
				var held: Array = _slots_held(subject)
				var parts: Array = [] if _assemblies == null else _property_schema_query.assembly_parts(subject)
				var place = null if parts.is_empty() else _assemblies.whereabouts(subject)
				var point = null if parts.is_empty() else _assemblies.whereabouts_point(subject)
				result = _destroy(subject, change_set)
				# Destroying a whole takes it apart; its parts survive.
				if result.ok and not parts.is_empty():
					for part in parts:
						_assemblies.put_at(part.part, place, point)
					result = MutationResult.success(&"entity_destroyed_apart", parts)
				result = _settled(result, subject, held, change_set)
			ActionEffect.Kind.RELEASE_HELD:
				result = _release_held(outcome.bindings.get_subject(effect.subject_role), change_set)
			ActionEffect.Kind.DETACH:
				result = _detach(outcome.bindings.get_subject(effect.subject_role), effect.semantic_id, change_set)
			_:
				result = _apply_effect(effect, outcome, change_set)
		mutation_results.append(result)
		if result.ok and effect.kind != ActionEffect.Kind.ASSEMBLE:
			_record_change(effect, outcome, change_set)
		if not result.ok:
			return WorldCommitResult.new(
				false,
				mutation_results,
				[],
				["World mutation failed after successful sequential prevalidation: %s" % String(result.code)],
				change_set
			)

	var event = WorldEvent.new(
		committed.event_type,
		committed.action_id,
		committed.bindings,
		committed.execution_id
	)
	if committed.rare != null:
		event.rare = committed.rare
		event.rare_id = committed.outcome_id
	return WorldCommitResult.new(true, mutation_results, [event], [], change_set)


## Effects that land on a part are rewritten to name it, under a role of their own.
## The event keeps the roles the action had.
func _aimed_at_parts(committed, errors: Array[String]):
	if _assemblies == null:
		return committed
	var bindings = committed.bindings.duplicate_binding()
	var effects: Array = []
	var aimed := false
	for effect in committed.effects:
		var subject = _assemblies.subject_of(effect, committed.bindings)
		if subject == null:
			if effect.part_slot != null:
				errors.append("No part in slot %s" % String(effect.part_slot.value))
			effects.append(effect)
			continue
		if subject.equals(committed.bindings.get_subject(effect.subject_role)):
			effects.append(effect)
			continue
		var role := StringName("%s/%s" % [effect.subject_role, subject.sort_key()])
		bindings.bind(role, subject)
		var moved = ActionEffect.new(effect.kind, role, effect.semantic_id, effect.value, effect.object_role)
		effects.append(moved)
		aimed = true
	if not aimed:
		return committed
	return ActionOutcome.new(
		committed.execution_id, committed.action_id, bindings, effects, committed.event_type, committed.outcome_id
	)


func _attaches(effect) -> bool:
	return effect.kind == ActionEffect.Kind.CREATE_RELATION and RelationTypes.has_trait(effect.semantic_id.value, RelationType.BINDS_PART)


## A whole that may come apart takes no further effects in this batch.
func _end_wholes(effect, bindings, ended: Dictionary) -> void:
	if bindings.has(effect.subject_role):
		for held in _slots_held(bindings.get_subject(effect.subject_role)):
			var assembly = _assemblies.assembly_of(held.host)
			if not assembly.keeps_host and assembly.get_slot(held.slot_id).min_count > 0:
				ended[held.host.key()] = true


## Each slot the subject fills, with the parts of that whole as they are now.
func _slots_held(subject) -> Array:
	var held: Array = [] if _assemblies == null else _assemblies.slots_held(subject)
	for slot in held:
		slot["parts"] = _property_schema_query.assembly_parts(slot.host)
	return held


## Settles every slot the subject no longer fills.
func _settled(result, subject, held: Array, change_set):
	if not result.ok or held.is_empty():
		return result
	var still: Array = _slots_held(subject)
	for lost in held:
		if still.any(func(kept): return kept.host.equals(lost.host) and kept.slot_id.equals(lost.slot_id)):
			continue
		# The lost part is reported with the others, so presentation can drop it too.
		if _assemblies.settle(lost, change_set) != null:
			result = MutationResult.success(&"entity_destroyed_apart", lost.parts)
	return result


func _validate_effect(
	effect,
	outcome,
	errors: Array[String],
	relation_shadow: Dictionary,
	relation_pending: Dictionary,
	quantity_shadow: Dictionary
) -> void:
	assert(effect != null, "ActionOutcome effects cannot contain null")
	var bindings = outcome.bindings
	if not bindings.has(effect.subject_role):
		errors.append("Missing effect subject role: %s" % String(effect.subject_role))
		return
	var subject = bindings.get_subject(effect.subject_role)
	match effect.kind:
		ActionEffect.Kind.SET_PROPERTY:
			if subject.kind != RuntimeWorldRef.Kind.ENTITY:
				errors.append("SET_PROPERTY subject must be an entity")
				return
			if not _entities.has_entity(subject.id):
				errors.append("SET_PROPERTY entity not found: %s" % subject.sort_key())
				return
			if _property_schema_query != null and _property_schema_query.has_method("validate_property_value"):
				if not _property_schema_query.validate_property_value(effect.semantic_id, effect.value):
					errors.append("Invalid property value for %s" % effect.semantic_id.sort_key())
		ActionEffect.Kind.RECORD_EXECUTION_RECEIPT:
			var receipt = _receipt_for_effect(effect, outcome)
			var receipt_key = receipt.key()
			if relation_shadow.get(receipt_key, _relations.get_relation(receipt_key) != null):
				errors.append("Execution receipt already committed: %s" % receipt.sort_key())
			else:
				relation_shadow[receipt_key] = true
		ActionEffect.Kind.CREATE_RELATION, ActionEffect.Kind.REMOVE_RELATION:
			if not bindings.has(effect.object_role):
				errors.append("Missing effect object role: %s" % String(effect.object_role))
				return
			var relation = _relation_for_effect(effect, bindings)
			var relation_key = relation.key()
			var present: bool
			if relation_shadow.has(relation_key):
				present = bool(relation_shadow[relation_key])
			else:
				present = _relations.get_relation(relation_key) != null
			if effect.kind == ActionEffect.Kind.CREATE_RELATION and _is_exclusive_inventory_relation(effect.semantic_id):
				for stored_relation in _relations.get_outgoing(subject):
					if not _is_exclusive_inventory_relation(stored_relation.relation_type):
						continue
					if relation_shadow.get(stored_relation.key(), true):
						errors.append("Item already has a physical inventory parent: %s" % subject.sort_key())
						return
				for pending_key in relation_pending.keys():
					var pending_relation = relation_pending[pending_key]
					if bool(relation_shadow.get(pending_key, false)) and pending_relation.subject.equals(subject) and _is_exclusive_inventory_relation(pending_relation.relation_type):
						errors.append("Item already has an inventory parent in the same batch: %s" % subject.sort_key())
						return
			if effect.kind == ActionEffect.Kind.CREATE_RELATION:
				if present:
					errors.append("Exact relation already exists in sequential batch state: %s" % relation.sort_key())
					return
				if RelationTypes.has_trait(effect.semantic_id.value, RelationType.IN_HAND) \
						and _hands_full(subject, relation.object, relation_shadow, relation_pending):
					errors.append("No hand is free for: %s" % subject.sort_key())
					return
				relation_shadow[relation_key] = true
				if _is_exclusive_inventory_relation(effect.semantic_id):
					relation_pending[relation_key] = relation
			else:
				if not present:
					errors.append("Exact relation does not exist in sequential batch state: %s" % relation.sort_key())
					return
				relation_shadow[relation_key] = false
		ActionEffect.Kind.CHANGE_QUANTITY:
			if subject.kind != RuntimeWorldRef.Kind.ENTITY:
				errors.append("CHANGE_QUANTITY subject must be an entity")
				return
			if not _entities.has_entity(subject.id):
				errors.append("CHANGE_QUANTITY entity not found: %s" % subject.sort_key())
				return
			var quantity_key = subject.key()
			var current: Variant
			if quantity_shadow.has(quantity_key):
				current = quantity_shadow[quantity_key]
			else:
				current = _entities.get_quantity(subject.id)
			if not (current is int or current is float) or not is_finite(float(current)):
				errors.append("CHANGE_QUANTITY subject does not track finite numeric quantity: %s" % subject.sort_key())
				return
			var next_quantity: Variant = current + effect.value
			if not is_finite(float(next_quantity)) or float(next_quantity) < 0.0:
				errors.append("Insufficient quantity for sequential batch state: %s" % subject.sort_key())
				return
			quantity_shadow[quantity_key] = next_quantity


func _validate_transformation(effect, bindings, errors: Array[String], forms: Dictionary) -> void:
	if not bindings.has(effect.subject_role):
		errors.append("Missing effect subject role: %s" % String(effect.subject_role))
		return
	var subject = bindings.get_subject(effect.subject_role)
	var definition = null if _transformations == null else _transformations.find(subject, effect.value)
	if definition == null:
		errors.append("No transformation for %s on %s" % [String(effect.value), subject.sort_key()])
		return
	forms[subject.key()] = definition


func _end(effect, bindings, ended: Dictionary) -> void:
	if bindings.has(effect.subject_role):
		ended[bindings.get_subject(effect.subject_role).key()] = true


func _gone_participant(effect, bindings) -> String:
	for role in [effect.subject_role, effect.object_role]:
		if not bindings.has(role) or bindings.get_subject(role).kind != RuntimeWorldRef.Kind.ENTITY:
			continue
		var entity = _entities.get_entity(bindings.get_subject(role).id)
		if entity != null and entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
			return bindings.get_subject(role).sort_key()
	return ""


func _property_key(subject, effect) -> String:
	return "%s|%s" % [String(subject.key()), String(effect.semantic_id.key())]


func _validate_property_change(effect, bindings, errors: Array[String], shadow: Dictionary) -> void:
	if not bindings.has(effect.subject_role) or bindings.get_subject(effect.subject_role).kind != RuntimeWorldRef.Kind.ENTITY:
		errors.append("CHANGE_PROPERTY subject must be an entity: %s" % String(effect.subject_role))
		return
	var subject = bindings.get_subject(effect.subject_role)
	if _property_schema_query == null:
		errors.append("CHANGE_PROPERTY needs a property query")
		return
	var key := _property_key(subject, effect)
	var current: Variant = shadow[key] if shadow.has(key) else _property_schema_query.get_instance_property(subject, effect.semantic_id)
	if not (current is int or current is float):
		errors.append("CHANGE_PROPERTY subject lacks numeric %s: %s" % [effect.semantic_id.sort_key(), subject.sort_key()])
		return
	var next := float(current) + float(effect.value)
	if not _property_schema_query.validate_property_value(effect.semantic_id, next):
		errors.append("CHANGE_PROPERTY leaves the bounds of %s: %s" % [effect.semantic_id.sort_key(), subject.sort_key()])
		return
	shadow[key] = next


func _destroy(subject, change_set):
	var result = _entities.destroy(subject.id)
	if not result.ok:
		return result
	var touching: Array = _relations.get_outgoing(subject)
	for relation in _relations.get_incoming(subject):
		if not relation.subject.equals(subject):
			touching.append(relation)
	for relation in touching:
		if _relations.remove_relation(relation).ok:
			change_set.add(SemanticChange.relation_change(relation.subject, relation.relation_type, relation.object))
	return result


## Moves a composed thing's state to `value`, within its range. Returns the band it
## entered, or &"" when it is in the one it was.
func change_state(subject, axis, value: float, change_set) -> StringName:
	var result = _entities.set_state(subject.id, axis, value)
	assert(result.ok, "change_state requires an existing thing and a finite value")
	if result.value != &"":
		change_set.add(SemanticChange.property_change(subject, axis.property_id))
	return result.value


## Moves an amount, in units of what each can hold, from one thing to another; a
## negative one goes the other way. What one loses the other gains: no more moves
## than one has and the other has room for. Returns the bands entered, as
## change_state does.
func transfer_state(from, to, axis, amount: float, change_set) -> Array:
	var room: float = _room(from, axis)
	var other_room: float = _room(to, axis)
	var here: float = axis.number_in(_entities.get_entity(from.id))
	var there: float = axis.number_in(_entities.get_entity(to.id))
	var most: float = minf((here - axis.min_value) * room, (axis.max_value - there) * other_room)
	var least: float = -minf((axis.max_value - here) * room, (there - axis.min_value) * other_room)
	var moved := clampf(amount, least, most)
	return [
		change_state(from, axis, here - moved / room, change_set),
		change_state(to, axis, there + moved / other_room, change_set),
	]


func _room(subject, axis) -> float:
	return _property_schema_query.state_capacity(subject, axis)


## Ends a thing and every relation it had.
func remove_subject(subject, change_set) -> MutationResult:
	var result = _destroy(subject, change_set)
	if result.ok:
		change_set.add(SemanticChange.lifecycle_change(subject))
	return result


## Breaks a thing into what `results` lists (PieceBook), or into what the object itself
## says it opens into. False when it stays whole.
func split_subject(subject, results: Array, releases_contents: bool, rule_id: StringName, change_set) -> bool:
	var held: Array = _slots_held(subject)
	var authored = _transformations.find(subject, SPLIT_TRIGGER)
	if authored != null:
		var opened = _transformations.apply(subject, authored, change_set)
		assert(opened.ok, "a transformation found for a thing applies to it")
		change_set.add(SemanticChange.type_change(subject))
		_settled(opened, subject, held, change_set)
		return true
	return _part(subject, results, releases_contents, rule_id, held, change_set)


## Takes some parts away from a thing, leaving what `results` lists (PieceBook). What
## is in it stays there when what is left can hold it. False when nothing changes.
func strip_subject(subject, results: Array, rule_id: StringName, change_set) -> bool:
	return _part(subject, results, not _coming_apart.holds_things(results[0].type), rule_id, _slots_held(subject), change_set)


func _part(subject, results: Array, releases_contents: bool, rule_id: StringName, held: Array, change_set) -> bool:
	var where := {
		"place": _property_schema_query.get_runtime_place(subject) if _assemblies == null else _assemblies.whereabouts(subject),
		"point": _property_schema_query.get_runtime_point(subject) if _assemblies == null else _assemblies.whereabouts_point(subject),
	}
	if not _coming_apart.split(subject, results, releases_contents, rule_id, where, change_set):
		return false
	_settled(MutationResult.success(&"subject_split"), subject, held, change_set)
	return true


## Makes a thing another kind of thing. False when it is that already.
func become_subject(subject, results: Array, change_set) -> bool:
	return _coming_apart.become(subject, results, change_set)


func _held_relations(holder) -> Array:
	var result: Array = []
	for name in Possession.RELATIONS:
		result.append_array(_relations.find_relations(DomainId.relation_type(name), null, holder))
	return result


## What the holder had lies where the holder is. Empty hands are not an error; the
## value lists what was let go, with the holder.
func _release_held(holder, change_set):
	var released: Array = []
	for relation in _held_relations(holder):
		var removed = _relations.remove_relation(relation)
		if not removed.ok:
			return removed
		var place = _entities.get_entity(holder.id).place_id
		if relation.subject.kind == RuntimeWorldRef.Kind.ENTITY and place != null:
			_entities.set_place(relation.subject.id, place, _entities.get_entity(holder.id).point)
		change_set.add(SemanticChange.relation_change(relation.subject, relation.relation_type, holder))
		released.append(relation.subject)
	return MutationResult.success(RELEASED_CODE, {"holder": holder, "released": released})


## Removes every outgoing relation of one type; having none is not an error.
func _detach(subject, relation_type, change_set):
	_leave_whole(subject, relation_type)
	for relation in _relations.get_outgoing(subject, relation_type):
		var removed = _relations.remove_relation(relation)
		if not removed.ok:
			return removed
		change_set.add(SemanticChange.relation_change(subject, relation_type, relation.object))
	return MutationResult.success(&"relations_detached")


## A part that comes loose lies where the whole is.
func _leave_whole(part, relation_type) -> void:
	if not RelationTypes.has_trait(relation_type.value, RelationType.BINDS_PART):
		return
	for held in _slots_held(part):
		_assemblies.put_at(part, _assemblies.whereabouts(held.host))


func _touches_any(effect, bindings, subjects: Dictionary) -> bool:
	for role in [effect.subject_role, effect.object_role]:
		if bindings.has(role) and subjects.has(bindings.get_subject(role).key()):
			return true
	return false


func _apply_effect(effect, outcome, change_set):
	var bindings = outcome.bindings
	var subject = bindings.get_subject(effect.subject_role)
	match effect.kind:
		ActionEffect.Kind.SET_PROPERTY:
			return _entities.set_property_override(subject.id, effect.semantic_id, effect.value)
		ActionEffect.Kind.RECORD_EXECUTION_RECEIPT:
			return _relations.add_relation(_receipt_for_effect(effect, outcome))
		ActionEffect.Kind.CREATE_RELATION:
			var made = _relation_for_effect(effect, bindings)
			if _attaches(effect) and _assemblies != null and _assemblies.assembly_of(made.object) != null:
				_assemblies.release(subject, change_set)
				# A part lies where its whole is, whatever carried it in.
				_assemblies.put_at(subject, _assemblies.whereabouts(made.object))
			return _relations.add_relation(made)
		ActionEffect.Kind.REMOVE_RELATION:
			_leave_whole(subject, effect.semantic_id)
			var relation = _relation_for_effect(effect, bindings)
			var stored = _relations.get_relation(relation.key())
			_lay_down(stored)
			return _relations.remove_relation(stored)
		ActionEffect.Kind.CHANGE_QUANTITY:
			return _entities.change_quantity(subject.id, effect.value)
		ActionEffect.Kind.CHANGE_PROPERTY:
			var current: float = float(_property_schema_query.get_instance_property(subject, effect.semantic_id))
			return _entities.set_property_override(subject.id, effect.semantic_id, current + float(effect.value))
	assert(false, "Unsupported ActionEffect kind")
	return null


## What he lets go of stays beside where he stands.
func _lay_down(relation) -> void:
	if relation == null or relation.object.kind != RuntimeWorldRef.Kind.WILSON or relation.subject.kind != RuntimeWorldRef.Kind.ENTITY \
			or not RelationTypes.has_trait(relation.relation_type.value, RelationType.IN_HAND) \
			or _property_schema_query == null or not _property_schema_query.has_method("get_runtime_place"):
		return
	var place = _property_schema_query.get_runtime_place(relation.object)
	if place == null:
		return
	var point = _property_schema_query.get_runtime_point(relation.object)
	if point != null:
		point += Vector2.from_angle(float(hash(relation.subject.sort_key()) % 360) * TAU / 360.0) * BESIDE
	_entities.set_place(relation.subject.id, place, point)


## He has no hand left for it.
func _hands_full(subject, holder, relation_shadow: Dictionary, relation_pending: Dictionary) -> bool:
	if holder.kind != RuntimeWorldRef.Kind.WILSON or _property_schema_query == null \
			or not _property_schema_query.has_method("hand_count") or _property_schema_query.hand_count() <= 0:
		return false
	var held: Array = []
	for name in HandRoom.names():
		for relation in _relations.find_relations(DomainId.relation_type(name), null, holder):
			if relation_shadow.get(relation.key(), true):
				held.append(relation.subject)
	for relation in relation_pending.values():
		if relation.object.equals(holder):
			held.append(relation.subject)
	return HandRoom.taken_by(_property_schema_query, held + [subject]) > _property_schema_query.hand_count()


func _relation_for_effect(effect, bindings):
	var subject = bindings.get_subject(effect.subject_role)
	var object = bindings.get_subject(effect.object_role)
	return WorldRelation.new(effect.semantic_id, subject, object, effect.value)


func _receipt_for_effect(effect, outcome):
	var subject = outcome.bindings.get_subject(effect.subject_role)
	return WorldRelation.new(effect.semantic_id, subject, subject, outcome.execution_id)


func _record_change(effect, outcome, change_set) -> void:
	var bindings = outcome.bindings
	var subject = bindings.get_subject(effect.subject_role)
	match effect.kind:
		ActionEffect.Kind.DESTROY:
			change_set.add(SemanticChange.lifecycle_change(subject))
		ActionEffect.Kind.SET_PROPERTY, ActionEffect.Kind.CHANGE_PROPERTY:
			change_set.add(SemanticChange.property_change(subject, effect.semantic_id))
		ActionEffect.Kind.RECORD_EXECUTION_RECEIPT:
			change_set.add(SemanticChange.relation_change(subject, effect.semantic_id, subject))
		ActionEffect.Kind.CREATE_RELATION, ActionEffect.Kind.REMOVE_RELATION:
			var object = bindings.get_subject(effect.object_role)
			change_set.add(SemanticChange.relation_change(subject, effect.semantic_id, object))
		ActionEffect.Kind.CHANGE_QUANTITY:
			change_set.add(SemanticChange.quantity_change(subject))


func _is_exclusive_inventory_relation(relation_type) -> bool:
	return relation_type != null and RelationTypes.has_trait(relation_type.value, RelationType.EXCLUSIVE_INVENTORY)
