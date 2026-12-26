class_name TransformationService
extends RefCounted

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const SemanticChange = preload("res://src/domain/world/semantic_change.gd")
const StateAxisDefinition = preload("res://src/domain/composition/state_axis_definition.gd")
const TransformationDefinition = preload("res://src/domain/content/transformation_definition.gd")

## Finds and applies authored transformations. It reads World truth only and names no
## actor or cause, so any World owner may ask for one.

var _entities
var _relations
var _content
var _evaluator
var _profiles


func _init(entities, relations, content, predicate_evaluator, physical_profiles) -> void:
	assert(entities != null and relations != null and content != null, "TransformationService requires World stores and content")
	assert(predicate_evaluator != null and physical_profiles != null, "TransformationService requires predicate evaluation")
	_entities = entities
	_relations = relations
	_content = content
	_evaluator = predicate_evaluator
	_profiles = physical_profiles


## The definition that would apply to the subject now, or null.
func find(subject, trigger: StringName):
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return null
	var entity = _entities.get_entity(subject.id)
	if entity == null or entity.lifecycle != EntityInstance.Lifecycle.ACTIVE:
		return null
	for definition in _content.transformations_for(entity.type_id, trigger):
		if definition.requirement == null or _passes(definition.requirement, &"subject", subject):
			return definition
	return null


## Changes the subject's definition in place. `definition` must come from find().
func apply(subject, definition, change_set):
	var entity = _entities.get_entity(subject.id)
	var held: Dictionary = entity.state_overrides()
	var shares := shares_of(entity, [definition.result_type] + definition.by_products.map(func(by_product): return by_product["result_type"]))
	var stock: Variant = entity.quantity
	var kept: Variant = _quantity(stock, definition.quantity_policy)
	var result = _entities.transform(subject.id, definition.result_type, state_for(held, definition.property_policies, definition.result_type, shares), kept)
	if not result.ok:
		return result
	change_set.add(SemanticChange.type_change(subject))
	_transfer_relations(subject, definition, change_set)
	for by_product in definition.by_products:
		var born = EntityInstance.new(
			_entities.next_derived_id(subject.id, definition.id), by_product["result_type"], entity.place_id,
			state_for(held, by_product["property_policies"], by_product["result_type"], shares), _quantity(stock, by_product["quantity_policy"], kept)
		)
		born.point = entity.point
		var added = _entities.add_entity(born)
		if not added.ok:
			return added
		change_set.add(SemanticChange.lifecycle_change(RuntimeWorldRef.entity(born.id)))
	return result


func content():
	return _content


## Axis -> {number, band} of every piece: what the whole held, shared by what each
## can hold, so that all are equally full. What they cannot hold is lost.
func shares_of(entity, result_types: Array) -> Dictionary:
	var result := {}
	var whole = _content.get_entity_definition(entity.type_id).composition
	for axis in [] if whole == null else whole.axes:
		if axis.on_split != StateAxisDefinition.SHARE:
			continue
		var room := 0.0
		for type_id in result_types:
			var piece = _content.get_entity_definition(type_id).composition
			if piece != null and piece.has_axis(axis):
				room += piece.capacity_of(axis)
		if room <= 0.0:
			continue
		var number: float = axis.kept(axis.min_value + (axis.number_in(entity) - axis.min_value) * whole.capacity_of(axis) / room)
		result[axis] = {"number": number, "band": axis.band_after(axis.band_in(entity), number)}
	return result


## State with no declared policy is not carried over. A state axis declares its own.
func state_for(held: Dictionary, policies: Dictionary, result_type, shares: Dictionary) -> Dictionary:
	var overrides: Dictionary = {}
	var composition = _content.get_entity_definition(result_type).composition
	for axis in [] if composition == null else composition.axes:
		if shares.has(axis):
			if shares[axis].number != axis.initial:
				overrides[axis.property_id.key()] = shares[axis].number
			if shares[axis].band != axis.resting_band():
				overrides[axis.band_property_id.key()] = String(shares[axis].band)
			continue
		for property_id in [axis.property_id, axis.band_property_id]:
			if axis.on_split == StateAxisDefinition.COPY and held.has(property_id.key()):
				overrides[property_id.key()] = held[property_id.key()]
	for key in held:
		var policy = policies.get(key)
		if policy == null or not _carries(policy):
			continue
		var value: Variant = held[key]
		if policy["policy"] == TransformationDefinition.Policy.SCALE:
			value = _clamped(key, float(value) * policy["factor"])
		overrides[key] = value
	return overrides


func _carries(policy: Dictionary) -> bool:
	return policy["policy"] == TransformationDefinition.Policy.COPY or policy["policy"] == TransformationDefinition.Policy.SCALE


func _clamped(property_key: StringName, value: float) -> float:
	var property_definition = _content.property_definition_by_key(property_key)
	if property_definition.min_value != null:
		value = maxf(value, float(property_definition.min_value))
	if property_definition.max_value != null:
		value = minf(value, float(property_definition.max_value))
	return value


## Reset leaves a tracked stock empty; drop stops tracking it.
func _quantity(quantity: Variant, policy: Dictionary, kept: Variant = null) -> Variant:
	if quantity == null:
		return null
	match policy["policy"]:
		TransformationDefinition.Policy.COPY:
			return quantity
		TransformationDefinition.Policy.SCALE:
			var scaled: float = float(quantity) * policy["factor"]
			# A stock of whole units stays whole, whichever way the number was read.
			if quantity is int:
				return int(floorf(scaled))
			return floorf(scaled) if float(quantity) == floorf(float(quantity)) else scaled
		TransformationDefinition.Policy.RESET:
			return 0
		TransformationDefinition.Policy.REMAINDER:
			return quantity - (0 if kept == null else kept)
	return null


## Relations without a declared policy stay: they are facts about the same entity.
func _transfer_relations(subject, definition, change_set) -> void:
	_profiles.invalidate(subject)
	var touching: Array = _relations.get_outgoing(subject)
	for relation in _relations.get_incoming(subject):
		if not relation.subject.equals(subject):
			touching.append(relation)
	for relation in touching:
		var removed: bool = definition.relation_policies.get(relation.relation_type.key(), TransformationDefinition.RelationPolicy.KEEP) == TransformationDefinition.RelationPolicy.REMOVE
		if not removed and relation.subject.equals(subject):
			removed = not _slot_still_accepts(subject, relation.object, relation.qualifier)
		if removed and _relations.remove_relation(relation).ok:
			change_set.add(SemanticChange.relation_change(relation.subject, relation.relation_type, relation.object))


## A relation that fills an assembly slot needs the new form to fit some slot of that id.
func _slot_still_accepts(component, host, qualifier: Variant) -> bool:
	if not (qualifier is DomainId) or qualifier.kind != DomainId.Kind.ASSEMBLY_SLOT:
		return true
	var holder = _entities.get_entity(host.id) if host.kind == RuntimeWorldRef.Kind.ENTITY else null
	var own = null if holder == null else _content.hosted_assembly(holder.type_id)
	if own != null and own.get_slot(qualifier) != null:
		return _passes(own.get_slot(qualifier).accepted_component_predicate, &"component", component)
	var found := false
	for assembly in _content.assembly_definitions():
		var slot = assembly.get_slot(qualifier)
		if slot == null:
			continue
		found = true
		if _passes(slot.accepted_component_predicate, &"component", component):
			return true
	return not found


func _passes(predicate, role: StringName, subject) -> bool:
	var bindings = RoleBinding.new()
	bindings.bind(role, subject)
	return _evaluator.evaluate(predicate, bindings).passed
