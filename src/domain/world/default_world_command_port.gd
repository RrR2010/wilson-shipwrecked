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

## Owner-local mutation boundary for committed ActionOutcome effects.
## Prevalidation simulates relation presence and quantity values in effect order so
## the supported mutation set is logically transactional without generic rollback.

var _entities
var _relations
var _property_schema_query
var _transformations


func _init(entities, relations, property_schema_query = null, transformations = null) -> void:
	assert(entities != null, "DefaultWorldCommandPort requires EntityStore")
	assert(relations != null, "DefaultWorldCommandPort requires WorldRelationStore")
	_entities = entities
	_relations = relations
	_property_schema_query = property_schema_query
	_transformations = transformations


func apply_outcome(outcome):
	assert(outcome != null, "apply_outcome requires ActionOutcome")
	var validation_errors: Array[String] = []
	var relation_shadow: Dictionary = {}
	var relation_pending: Dictionary = {}
	var quantity_shadow: Dictionary = {}
	## subject key -> the transformation found for it before the batch mutates anything.
	var forms: Dictionary = {}
	## subject key -> true once the batch transforms or destroys it.
	var ended: Dictionary = {}
	var property_shadow: Dictionary = {}
	for effect in outcome.effects:
		if _touches_any(effect, outcome.bindings, ended):
			validation_errors.append("No effect may follow a transformation or destruction of its subject")
			continue
		var gone := _gone_participant(effect, outcome.bindings)
		if gone != "":
			validation_errors.append("Effect on a destroyed thing: %s" % gone)
			continue
		match effect.kind:
			ActionEffect.Kind.TRANSFORM:
				_validate_transformation(effect, outcome.bindings, validation_errors, forms)
				_end(effect, outcome.bindings, ended)
			ActionEffect.Kind.DESTROY, ActionEffect.Kind.DETACH:
				if not outcome.bindings.has(effect.subject_role) \
						or outcome.bindings.get_subject(effect.subject_role).kind != RuntimeWorldRef.Kind.ENTITY \
						or not _entities.has_entity(outcome.bindings.get_subject(effect.subject_role).id):
					validation_errors.append("Effect subject must be an existing entity: %s" % String(effect.subject_role))
				elif effect.kind == ActionEffect.Kind.DESTROY:
					_end(effect, outcome.bindings, ended)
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
			ActionEffect.Kind.TRANSFORM:
				var subject = outcome.bindings.get_subject(effect.subject_role)
				result = _transformations.apply(subject, forms[subject.key()], change_set)
			ActionEffect.Kind.DESTROY:
				result = _destroy(outcome.bindings.get_subject(effect.subject_role), change_set)
			ActionEffect.Kind.DETACH:
				result = _detach(outcome.bindings.get_subject(effect.subject_role), effect.semantic_id, change_set)
			_:
				result = _apply_effect(effect, outcome)
		mutation_results.append(result)
		if result.ok:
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
		outcome.event_type,
		outcome.action_id,
		outcome.bindings,
		outcome.execution_id
	)
	return WorldCommitResult.new(true, mutation_results, [event], [], change_set)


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


## Removes every outgoing relation of one type; having none is not an error.
func _detach(subject, relation_type, change_set):
	for relation in _relations.get_outgoing(subject, relation_type):
		var removed = _relations.remove_relation(relation)
		if not removed.ok:
			return removed
		change_set.add(SemanticChange.relation_change(subject, relation_type, relation.object))
	return MutationResult.success(&"relations_detached")


func _touches_any(effect, bindings, subjects: Dictionary) -> bool:
	for role in [effect.subject_role, effect.object_role]:
		if bindings.has(role) and subjects.has(bindings.get_subject(role).key()):
			return true
	return false


func _apply_effect(effect, outcome):
	var bindings = outcome.bindings
	var subject = bindings.get_subject(effect.subject_role)
	match effect.kind:
		ActionEffect.Kind.SET_PROPERTY:
			return _entities.set_property_override(subject.id, effect.semantic_id, effect.value)
		ActionEffect.Kind.RECORD_EXECUTION_RECEIPT:
			return _relations.add_relation(_receipt_for_effect(effect, outcome))
		ActionEffect.Kind.CREATE_RELATION:
			return _relations.add_relation(_relation_for_effect(effect, bindings))
		ActionEffect.Kind.REMOVE_RELATION:
			var relation = _relation_for_effect(effect, bindings)
			var stored = _relations.get_relation(relation.key())
			return _relations.remove_relation(stored)
		ActionEffect.Kind.CHANGE_QUANTITY:
			return _entities.change_quantity(subject.id, effect.value)
		ActionEffect.Kind.CHANGE_PROPERTY:
			var current: float = float(_property_schema_query.get_instance_property(subject, effect.semantic_id))
			return _entities.set_property_override(subject.id, effect.semantic_id, current + float(effect.value))
	assert(false, "Unsupported ActionEffect kind")
	return null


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
	return relation_type != null and (relation_type.value == &"inside" or relation_type.value == &"held_by" or relation_type.value == &"carried_by")
