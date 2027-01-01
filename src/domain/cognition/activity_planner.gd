class_name ActivityPlanner
extends RefCounted

## The steps of an act as Wilson believes it (DOMAIN_OPERATIONS.md §13), shared by
## the candidate sources. The only chaining is gathering: when the only thing missing
## is that he holds a participant, up to three fetches precede the act. It reads his
## beliefs, his own hands, his needs and body, and the authored actions.

const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const HandRoom = preload("res://src/domain/world/hand_room.gd")
const Possession = preload("res://src/domain/world/possession.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const RefusalMemory = preload("res://src/domain/cognition/refusal_memory.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const MAX_FETCHES := 3

var _full_distance := 0.0
var _content
var _beliefs
var _self_state
var _actor_role: StringName
var _locations
## relation -> [resolution, action, role] of the authored acts that would make him
## hold one participant by it, from the sealed content, derived on first use.
var _fetches: Dictionary = {}


func _init(content, beliefs, self_state, actor_role: StringName = &"actor") -> void:
	assert(content != null and beliefs != null and self_state != null, "ActivityPlanner requires content, beliefs and self state")
	_content = content
	_beliefs = beliefs
	_self_state = self_state
	_actor_role = actor_role
	_locations = LocationMemory.new(beliefs)


## Steps of the activity, or null when the act is not attemptable as he believes.
func steps_for(action, resolution, bindings, evaluator):
	WorkMeter.add(&"plans")
	if _already_done(resolution, bindings) or _believed_taken(bindings) \
			or _believed_in_place(resolution, bindings, evaluator.believed()):
		return null
	var fetched: Array = []
	var steps: Array = []
	if evaluator.evaluate(action.requirements, bindings) != Evaluator.Truth.TRUE:
		var assumed := {}
		for held in evaluator.actor_relations(action.requirements):
			var role: StringName = held[0]
			var relation: StringName = held[1]
			if fetched.has(role) or not bindings.has(role) or _self_state.holds(bindings.get_subject(role), relation):
				continue
			var fetch = _fetch_for(relation, bindings.get_subject(role), evaluator)
			if fetch == null:
				continue
			assumed["%s|%s" % [role, relation]] = true
			fetched.append(role)
			steps.append(ActivityStep.fetch(role, fetch.definition_id))
		if steps.size() > MAX_FETCHES or evaluator.evaluate(action.requirements, bindings, assumed) != Evaluator.Truth.TRUE:
			return null
		if not _fits_in_hand(evaluator.actor_relations(action.requirements), bindings, evaluator.believed()):
			return null
	# What was refused as things stand is let be; a plan that first takes something
	# up changes how they stand.
	if fetched.is_empty() and RefusalMemory.holds(_beliefs, action.id.value, bindings, _actor_role):
		return null
	var destination: StringName = &""
	for role in bindings.role_names():
		if not fetched.has(role) and (destination == &"" or role == &"target" or _in_hand(bindings.get_subject(destination))):
			destination = role
	if not action.at_range and _believed_apart(bindings, fetched):
		return null
	steps.append(ActivityStep.act(resolution.definition_id, destination))
	return steps


## All the act needs in hand can be in hand at once.
func _fits_in_hand(held: Array, bindings, believed) -> bool:
	if _content.hands <= 0:
		return true
	var needed := {}
	for pair in held:
		if bindings.has(pair[0]) and RelationTypes.has_trait(pair[1], RelationType.IN_HAND):
			needed[pair[0]] = HandRoom.BULKY_HANDS if believed.property_value(bindings.get_subject(pair[0]), HandRoom.BULKY) == true else 1
	return needed.values().reduce(func(total, count): return total + count, 0) <= _content.hands


## The distance that counts as a full walk: the island's span, so effort does not
## stop growing halfway across it.
func full_distance() -> float:
	if _full_distance <= 0.0:
		_full_distance = Rules.EFFORT_FULL_DISTANCE
		var places: Array = _content.place_definitions()
		for first in places:
			for second in places:
				_full_distance = maxf(_full_distance, first.point.distance_to(second.point))
	return _full_distance


## Where his own body is; null where content gives no points.
func own_point():
	return _self_state.point() if _self_state.has_method("point") else null


## Metres the steps walk him, over where he remembers each thing; 0 without points
## and INF when he remembers no point for one.
func walk_distance(bindings, steps: Array) -> float:
	return legs(bindings, steps).reduce(func(total, leg): return total + leg, 0.0)


## The longest he walks without stopping for anything.
func longest_leg(bindings, steps: Array) -> float:
	return legs(bindings, steps).reduce(func(most, leg): return maxf(most, leg), 0.0)


## Metres of each walk between the steps, INF to where he remembers no point for.
func legs(bindings, steps: Array) -> Array:
	var from = own_point()
	var result: Array = []
	if from == null:
		return result
	for step in steps:
		if step.role_name == &"" or (step.kind == ActivityStep.Kind.ACT and _from_afar(step.resolution_id)):
			continue
		var subject = bindings.get_subject(step.role_name)
		if _in_hand(subject):
			continue
		var entry = _beliefs.location_entry(subject)
		if entry == null or entry.point == null:
			return [INF]
		result.append(from.distance_to(entry.point))
		from = entry.point
	return result


func _from_afar(resolution_id: StringName) -> bool:
	var resolution = _content.get_action_resolution_definition(resolution_id)
	return resolution != null and _content.get_action_definition(resolution.action_id).at_range


func _in_hand(subject) -> bool:
	return RelationTypes.with_trait(RelationType.IN_HAND).any(func(name): return _self_state.holds(subject, name))


## One act needs its things in one place; what he holds or fetches comes with him.
func _believed_apart(bindings, fetched: Array) -> bool:
	if own_point() == null:
		return false
	var together = null
	for role in bindings.role_names():
		var subject = bindings.get_subject(role)
		if fetched.has(role) or _in_hand(subject):
			continue
		var entry = _beliefs.location_entry(subject)
		var place = null if entry == null else _locations.believed_place(entry.proposition.claim.object)
		if place == null:
			continue
		if together != null and not together.equals(place):
			return true
		together = place
	return false


## The things he knows of, without those he saw were not where he remembered them:
## no act can be done to a thing he has lost until he sees it again. Nor to one he
## last saw hanging too high to touch.
func at_hand(believed) -> Array:
	return believed.known_subjects().filter(func(subject):
		var last = _beliefs.location_entry(subject)
		return last == null or not last.missing and not _hangs(last))


## What he last saw hanging too high to touch: subject key of what it hangs from ->
## {kind -> what such a thing can do}.
func hanging(believed) -> Dictionary:
	return hanging_in(_beliefs, believed, _content)


static func hanging_in(beliefs, believed, content) -> Dictionary:
	var result := {}
	for subject in believed.known_subjects():
		var last = beliefs.location_entry(subject)
		if last == null or last.missing or not _hangs(last) or believed.kind_of(subject) == &"":
			continue
		var features: Dictionary = believed.features_of(subject)
		result.get_or_add(last.proposition.claim.object.key(), {})[believed.kind_of(subject)] = \
			features.keys().filter(func(name): return content.knows_capability(name) and features[name] == true)
	return result


## [thing, subject key of what it hangs from] of each, in stable order.
func hung(believed) -> Array:
	var result: Array = []
	for subject in believed.known_subjects():
		var last = _beliefs.location_entry(subject)
		if last != null and not last.missing and _hangs(last):
			result.append([subject, last.proposition.claim.object.key()])
	return result


static func _hangs(last) -> bool:
	return RelationTypes.has_trait(last.proposition.claim.semantic_id.value, RelationType.OUT_OF_REACH)


## At most `count` items, starting further along with every decision so that a
## subject skipped by a cap is considered later.
static func rotate(items: Array, count: int, decision_number: int) -> Array:
	if items.size() <= count:
		return items
	var start: int = (maxi(0, decision_number) * count) % items.size()
	var result: Array = []
	for index in range(count):
		result.append(items[(start + index) % items.size()])
	return result


## How tired acting finds him; a weakened body finds everything more tiring.
static func tiredness(drives, body) -> float:
	var result: float = drives.pressure(DriveState.ENERGY) if drives.has_need(DriveState.ENERGY) else 0.0
	if body != null:
		result = maxf(result, 1.0 - body.vitality)
	return result


## An authored resolution whose effect makes him hold its single participant.
func _fetch_for(relation: StringName, subject, evaluator):
	# A part stays in its whole.
	if RelationTypes.has_trait(relation, RelationType.EXCLUSIVE_INVENTORY) and evaluator.believed().is_bound(subject):
		return null
	for offered in _fetching(relation):
		var bindings = RoleBinding.new()
		bindings.bind(offered[2], subject)
		if evaluator.evaluate(offered[1].requirements, bindings) == Evaluator.Truth.TRUE \
				and not RefusalMemory.holds(_beliefs, offered[1].id.value, bindings, _actor_role):
			return offered[0]
	return null


func _fetching(relation: StringName) -> Array:
	if not _fetches.has(relation):
		var found: Array = []
		for resolution in _content.action_resolution_definitions():
			var action = _content.get_action_definition(resolution.action_id)
			var roles: Array = action.roles.filter(func(role): return role != _actor_role)
			if roles.size() != 1:
				continue
			var creates: bool = resolution.effects.any(func(effect):
				return effect.kind == ActionEffect.Kind.CREATE_RELATION and effect.subject_role == roles[0] \
					and effect.object_role == _actor_role and effect.semantic_id.value == relation
			)
			if creates:
				found.append([resolution, action, roles[0]])
		_fetches[relation] = found
	return _fetches[relation]


## He believes someone else has a participant in hand.
func _believed_taken(bindings) -> bool:
	return bindings.role_names().any(func(role):
		var seen = _beliefs.location_entry(bindings.get_subject(role))
		return seen != null and Possession.RELATIONS.has(seen.proposition.claim.semantic_id.value) \
				and not seen.proposition.claim.object.equals(RuntimeWorldRef.wilson()))


## The act would take up a thing he believes is a part of a site, which the World
## refuses: he does not tug at what stands.
func _believed_in_place(resolution, bindings, believed) -> bool:
	for effect in resolution.effects:
		if effect.kind == ActionEffect.Kind.CREATE_RELATION and bindings.has(effect.subject_role) \
				and RelationTypes.has_trait(effect.semantic_id.value, RelationType.EXCLUSIVE_INVENTORY) \
				and believed.is_bound(bindings.get_subject(effect.subject_role)):
			return true
	return false


## He holds already what the act would make him hold.
func _already_done(resolution, bindings) -> bool:
	for effect in resolution.effects:
		if effect.kind == ActionEffect.Kind.CREATE_RELATION and effect.object_role == _actor_role \
				and bindings.has(effect.subject_role) \
				and _self_state.holds(bindings.get_subject(effect.subject_role), effect.semantic_id.value):
			return true
	return false
