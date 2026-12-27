class_name CoverKnowledge
extends RefCounted

## Shelter from the weather as Wilson knows it, told by traits and never by name:
## things he believes give cover (a number content names on them), constructions with
## the shielding capability, places that keep things off, and a covering thing in his
## hand. NeedExposureService judges the same traits in the world.

const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

const SOURCE: StringName = &"cover"
## Believed harm of leaving cover in the thick of it.
const WET_HARM := 0.5

var _beliefs
var _drives
var _content
var _environment
var _self_state
var _risk_tolerance: float


func _init(beliefs, drives, content, environment, self_state, risk_tolerance: float) -> void:
	assert(beliefs != null and drives != null and content != null and environment != null and self_state != null,
			"CoverKnowledge requires Wilson's own state and the weather")
	_beliefs = beliefs
	_drives = drives
	_content = content
	_environment = environment
	_self_state = self_state
	_risk_tolerance = risk_tolerance


## {definition, strength} of the hardest weather now that cover answers, or empty.
func exposure() -> Dictionary:
	var weather = _content.get_weather_definition(_environment.weather)
	var result := {}
	for definition in _content.need_exposure_definitions():
		if weather == null or definition.cover.is_empty():
			continue
		var strength := clampf(float(weather.conditions.get(definition.condition_id, 0.0)), 0.0, 1.0)
		if strength > float(result.get("strength", 0.0)):
			result = {"definition": definition, "strength": strength}
	return result


## The cover he remembers, {subject, point, share}, in stable order.
func spots(definition) -> Array:
	var result: Array = []
	var believed = BelievedWorld.of(_beliefs)
	for subject in believed.known_subjects():
		var entry = _beliefs.location_entry(subject)
		if entry == null or entry.point == null or entry.missing:
			continue
		var share := 0.0
		var given = believed.property_value(subject, definition.cover.property)
		if given != null:
			share = float(given)
		if believed.property_value(subject, &"graspable") != true \
				and believed.property_value(subject, definition.unless_capability) == true:
			share = 1.0
		if share > 0.0:
			result.append({"subject": subject, "point": entry.point, "share": share})
	for place in _content.place_definitions():
		var share := float(place.shelters.get(definition.condition_id, 0.0))
		var ref = RuntimeWorldRef.place(place.id)
		if share > 0.0 and place.point != null and _beliefs.get_entry(BeliefProposition.new(
				EpistemicClaim.property_claim(ref, DomainId.property(BeliefStore.VISITED_PROPERTY), true))) != null:
			result.append({"subject": ref, "point": place.point, "share": share})
	return result


static func share_at(point, spots_known: Array, metres: float) -> float:
	var result := 0.0
	for spot in spots_known:
		if point != null and point.distance_to(spot.point) <= metres:
			result = maxf(result, spot.share)
	return result


## Whether a covering thing is in his hand.
func holding(definition) -> bool:
	var believed = BelievedWorld.of(_beliefs)
	return believed.known_subjects().any(func(subject):
		return believed.property_value(subject, definition.cover.held_capability) == true \
				and RelationTypes.with_trait(RelationType.IN_HAND).any(func(name): return _self_state.holds(subject, name)))


## What the weather makes cover worth: the urge content gives, or the discomfort if stronger.
func urge(found: Dictionary) -> float:
	var definition = found.definition
	var pressed: float = _drives.pressure(definition.need_id) if _drives.has_need(definition.need_id) else 0.0
	return maxf(definition.cover.urge * found.strength, pressed)


## Weather weighed on the offers of others: stepping out of cover is a danger, and
## covering himself with what is at hand answers the discomfort.
func offers(candidates: Array) -> Array:
	var found := exposure()
	var from = _self_state.point() if _self_state.has_method("point") else null
	if found.is_empty() or from == null:
		return []
	var definition = found.definition
	var known := spots(definition)
	var here := share_at(from, known, definition.cover.metres)
	var held := holding(definition)
	var result: Array = []
	for candidate in candidates:
		if candidate.is_idle():
			continue
		var reasons: Array = []
		if not held and candidate.intention_id.value == definition.cover.held_action:
			reasons.append(WorthReason.new(Rules.Term.BODILY_NEED, definition.cover.held_share * urge(found), SOURCE, definition.need_id, {}))
		var target = _destination(candidate)
		if here > 0.0 and target != null:
			var lost: float = here - share_at(target, known, definition.cover.metres)
			var danger := Rules.danger_value(WET_HARM * found.strength * maxf(0.0, lost), _risk_tolerance, 0.0)
			if danger > 0.0:
				reasons.append(WorthReason.new(Rules.Term.DANGER, danger, SOURCE, Rules.OUTING_DANGER, {"bad": found.strength}))
		if reasons.is_empty():
			continue
		var offer = WorthCandidate.new(candidate.intention_id, candidate.bindings, candidate.rung, reasons)
		offer.steps = candidate.steps
		result.append(offer)
	return result


## Where its first walk takes him, or null when it keeps him here.
func _destination(candidate):
	for step in candidate.steps:
		if step.role_name == &"" or not candidate.bindings.has(step.role_name):
			continue
		var subject = candidate.bindings.get_subject(step.role_name)
		if subject.kind == RuntimeWorldRef.Kind.PLACE:
			var place = _content.get_place_definition(subject.id)
			return null if place == null else place.point
		var entry = _beliefs.location_entry(subject)
		return null if entry == null else entry.point
	return null
