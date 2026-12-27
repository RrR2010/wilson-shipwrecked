class_name ExploreCandidateSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

## "Go look", one more kind of option in the same draw (DOMAIN_OPERATIONS.md §13):
## walking to a place for a need he knows no answer to, for something tall he saw
## from afar, for a way he never followed while bored, or searching for a wanted
## thing that is gone. It reads his beliefs, needs, hands and ledger, and the
## weather he stands in; places are only those he has been to, their neighbours
## and where he remembers something.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const SearchCandidateSource = preload("res://src/domain/cognition/search_candidate_source.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")

const INTENTION: StringName = &"go_look"
const PLACE_ROLE: StringName = &"place"
## The named constants of GUARDS_AND_CALIBRATION.md §11.14.
## Chance a place he has not looked at holds what a need asks for.
const HOPE := 0.5
## What a way never followed does for a fully pressing boredom.
const NOVELTY := 0.35
## A place left this long is half unknown again.
const REVISIT_SECONDS := 600.0
## Believed harm of a whole outing in rain or night with no shelter near.
const EXPOSED_HARM := 0.5
## This close to a place's point he has been there.
const VISIT_RADIUS := 8.0
## How much a thing merely wanted draws him to search, as a liking.
const WANTED_LIKING := 0.15

var _beliefs
var _ledger
var _drives
var _content
var _self_state
var _environment
## The source that says what relieves what, over the same beliefs.
var _answers
var _curiosity: float
var _risk_tolerance: float
var _body
var _agenda
var _associations
var _projects
var _planner
var _memory
var _search


func _init(beliefs, ledger, drives, content, self_state, environment, answers, curiosity: float, risk_tolerance: float, body = null, agenda = null, associations = null, projects = null) -> void:
	assert(beliefs != null and ledger != null and drives != null and content != null, "ExploreCandidateSource requires Wilson's own state")
	assert(self_state != null and answers != null, "ExploreCandidateSource requires self state and the experience source")
	_beliefs = beliefs
	_ledger = ledger
	_drives = drives
	_content = content
	_self_state = self_state
	_environment = environment
	_answers = answers
	_curiosity = clampf(curiosity, 0.0, 1.0)
	_risk_tolerance = clampf(risk_tolerance, 0.0, 1.0)
	_body = body
	_agenda = agenda
	_associations = associations
	_projects = projects
	_planner = Planner.new(content, beliefs, self_state)
	_memory = LocationMemory.new(beliefs)
	_search = SearchCandidateSource.new(_memory)


## Content without places that have points has nowhere to walk to.
func generate(_perception_result = null) -> Array:
	if _planner.own_point() == null:
		return []
	var result: Array = _destinations()
	result.append_array(_searches())
	return result


func full_distance() -> float:
	return _planner.full_distance()


func been(place_id: StringName) -> bool:
	return _visit(RuntimeWorldRef.place(DomainId.place(place_id))) != null


## A walk that ended: a search counts its place as searched, found or not.
func record_outcome(intention_id, bindings) -> void:
	_search.record_outcome(intention_id, bindings)


func _visit(place):
	return _beliefs.get_entry(BeliefProposition.new(
		EpistemicClaim.property_claim(place, DomainId.property(BeliefStore.VISITED_PROPERTY), true)
	))


## 1 for a place never looked at, growing again with the time since he was there.
func _unknown(place) -> float:
	var held = _visit(place)
	return 1.0 if held == null else held.observed_age / (held.observed_age + REVISIT_SECONDS)


## At most one destination per motive, the best of each.
func _destinations() -> Array:
	var from: Vector2 = _planner.own_point()
	var definitions: Array = _content.place_definitions().filter(func(definition): return definition.point != null)
	definitions.sort_custom(func(a, b): return String(a.id.value) < String(b.id.value))
	var landmarks := _seen_from_afar()
	var ways := _ways(definitions)
	var needs := _unanswered_needs()
	var boredom := _boredom()
	var running = _running()
	var tiredness := Planner.tiredness(_drives, _body)
	var best := {}  # motive -> [score, place key, candidate]
	var offered: Array = []
	for definition in definitions:
		var place = RuntimeWorldRef.place(definition.id)
		if from.distance_to(definition.point) <= VISIT_RADIUS:
			continue
		var is_running: bool = running != null and running.equals(place)
		if not (ways.has(place.key()) or landmarks.has(place.key()) or is_running):
			continue
		var unknown := _unknown(place)
		var motives: Array = []
		var need_reason = null
		for need in needs:
			var value: float = need[1] * HOPE * unknown
			if value > 0.0 and (need_reason == null or value > need_reason.value):
				need_reason = WorthReason.new(Rules.Term.BODILY_NEED, value, &"explore", need[0], {"unknown": unknown})
		if need_reason != null:
			motives.append([&"need", need_reason])
		var never: bool = _visit(place) == null
		if never and landmarks.has(place.key()) and _curiosity > 0.0:
			motives.append([&"landmark", WorthReason.new(
				Rules.Term.CURIOSITY, Rules.curiosity_value(_curiosity, 1.0), &"explore", &"landmark", {"seen": landmarks[place.key()]}
			)])
		# Where content says how boredom behaves, it says what a place he never looked
		# at is worth to him, and a place not seen lately calls him too.
		var hoped: float = NOVELTY if _content.boredom == null else _content.boredom.unvisited
		if never and ways.has(place.key()) and boredom > 0.0:
			motives.append([&"way", WorthReason.new(
				Rules.Term.BOREDOM_RELIEF, boredom * hoped, &"explore", &"way", {}
			)])
		elif not never and ways.has(place.key()) and boredom > 0.0 and _content.boredom != null:
			motives.append([&"revisit", WorthReason.new(
				Rules.Term.BOREDOM_RELIEF, boredom * _content.boredom.new_place * unknown, &"explore", &"way", {}
			)])
		var cost: Array = _cost(definition.point, from.distance_to(definition.point), tiredness)
		var spent := 0.0
		for reason in cost:
			spent += reason.value
		var candidate = _candidate(place, motives.map(func(motive): return motive[1]) + cost)
		if is_running:
			offered.append(candidate)
		for motive in motives:
			var score: float = motive[1].value - spent
			if not best.has(motive[0]) or score > best[motive[0]][0]:
				best[motive[0]] = [score, candidate]
	for motive in [&"need", &"landmark", &"way", &"revisit"]:
		if best.has(motive) and not offered.any(func(held): return held.stable_key() == best[motive][1].stable_key()):
			offered.append(best[motive][1])
	return offered


func _candidate(place, reasons: Array):
	var bindings = RoleBinding.new()
	bindings.bind(PLACE_ROLE, place)
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, INTENTION), bindings, Rules.Rung.ROUTINE, reasons
	)
	candidate.steps = [ActivityStep.move(PLACE_ROLE)]
	return candidate


## What a walk to this point costs: the distance on this island, tiredness, and
## being out in rain or night far from any shelter he knows.
func _cost(point: Vector2, distance: float, tiredness: float) -> Array:
	var result: Array = []
	var effort := Rules.effort_value(distance, 0, tiredness, full_distance())
	if effort > 0.0:
		result.append(WorthReason.new(Rules.Term.EFFORT, effort, &"distance", &"effort", {"distance": distance}))
	var bad := _bad_outside()
	if bad > 0.0:
		var harm := EXPOSED_HARM * bad * _from_cover(point)
		var danger := Rules.danger_value(harm, _risk_tolerance, 0.0)
		if danger > 0.0:
			result.append(WorthReason.new(Rules.Term.DANGER, danger, &"explore", Rules.OUTING_DANGER, {"bad": bad}))
	return result


## The strongest condition content says exposes him, or the dark.
func _bad_outside() -> float:
	if _environment == null:
		return 0.0
	var result: float = _content.day.darkness(_environment.daylight_phase) if _content.day != null \
			else (0.0 if _environment.daylight_phase == &"day" else 1.0)
	var weather = _content.get_weather_definition(_environment.weather)
	if weather != null:
		for definition in _content.need_exposure_definitions():
			result = maxf(result, clampf(float(weather.conditions.get(definition.condition_id, 0.0)), 0.0, 1.0))
	return result


## 0 beside a shelter he knows, 1 a whole island away or knowing none.
func _from_cover(point: Vector2) -> float:
	var shields: Array = _content.need_exposure_definitions().map(func(definition): return definition.unless_capability)
	if shields.is_empty():
		return 1.0
	var believed = BelievedWorld.of(_beliefs)
	var nearest := 1.0
	for subject in believed.known_subjects():
		if believed.property_value(subject, &"graspable") == true \
				or not shields.any(func(capability): return believed.property_value(subject, capability) == true):
			continue
		var entry = _beliefs.location_entry(subject)
		if entry != null and entry.point != null and not entry.missing:
			nearest = minf(nearest, point.distance_to(entry.point) / full_distance())
	for subject in believed.known_subjects():
		for definition in _content.need_exposure_definitions():
			if definition.cover.is_empty() or believed.property_value(subject, definition.cover.property) == null:
				continue
			var entry = _beliefs.location_entry(subject)
			if entry != null and entry.point != null and not entry.missing:
				nearest = minf(nearest, point.distance_to(entry.point) / full_distance())
	return nearest


## place key -> a thing he remembers there, of a place he has not been to: he can
## only have seen it from afar.
func _seen_from_afar() -> Dictionary:
	var result := {}
	for entry in _beliefs.location_entries():
		var where = entry.proposition.claim.object
		if where.kind == RuntimeWorldRef.Kind.PLACE and not entry.missing and _visit(where) == null:
			result[where.key()] = String(entry.proposition.claim.subject.sort_key())
	return result


## place key -> true for the places he has been to and the ones next to them.
func _ways(definitions: Array) -> Dictionary:
	var result := {}
	var been_to := {}
	for definition in definitions:
		var place = RuntimeWorldRef.place(definition.id)
		if _visit(place) != null:
			been_to[definition.id.value] = true
			result[place.key()] = true
	for definition in definitions:
		for neighbour in definition.neighbours:
			# A way runs both ways, whichever end content wrote it at.
			if been_to.has(definition.id.value):
				result[RuntimeWorldRef.place(DomainId.place(neighbour)).key()] = true
			if been_to.has(neighbour):
				result[RuntimeWorldRef.place(definition.id).key()] = true
	return result


## [need id, pressure x how little he knows where to answer it] for each bodily need
## an act on something relieves and none that needs nothing does.
func _unanswered_needs() -> Array:
	var boredom: Array = _content.need_set().boredom_ids()
	var pressing: Array = _drives.need_ids().filter(func(need_id):
		return not boredom.has(need_id) and _drives.pressure(need_id) > 0.0)
	if pressing.is_empty():
		return []
	var known: Dictionary = _answers.known_answers(HOPE)
	var result: Array = []
	for need_id in pressing:
		if not _answers.answered_by_an_act_on_something(need_id):
			continue
		# What he is seeing to has its answer at hand for as long as that lasts.
		if need_id == _drives.relief_need() and known.get(need_id, 0.0) > 0.0:
			continue
		var doubt := 1.0 - float(known.get(need_id, 0.0))
		if doubt > 0.0:
			result.append([need_id, _drives.pressure(need_id) * doubt])
	return result


func _boredom() -> float:
	var result := 0.0
	for need_id in _content.need_set().boredom_ids():
		result = maxf(result, _drives.pressure(need_id))
	return result


## The place of the walk he is on, so it can be weighed while he walks.
func _running():
	var current = null if _agenda == null else _agenda.current()
	if current == null or current.intention_id.value != INTENTION or not current.bindings.has(PLACE_ROLE):
		return null
	return current.bindings.get_subject(PLACE_ROLE)


func _searches() -> Array:
	var wants: Array = []
	var from: Vector2 = _planner.own_point()
	for entry in _beliefs.location_entries():
		if not entry.missing:
			continue
		var subject = entry.proposition.claim.subject
		var reasons: Array = _wanted(subject)
		if not reasons.is_empty():
			wants.append({"subject": subject, "reasons": reasons})
	if wants.is_empty():
		return []
	wants.sort_custom(func(a, b): return a.subject.sort_key() < b.subject.sort_key())
	var point_of := func(place):
		var definition = _content.get_place_definition(place.id)
		return INF if definition == null or definition.point == null else from.distance_to(definition.point)
	var found: Array = _search.generate(wants, _curiosity, point_of, Planner.tiredness(_drives, _body), full_distance())
	for candidate in found:
		var place = candidate.bindings.get_subject(PLACE_ROLE)
		var definition = null if place.kind != RuntimeWorldRef.Kind.PLACE else _content.get_place_definition(place.id)
		if definition != null and definition.point != null:
			candidate.reasons.append_array(_cost(definition.point, 0.0, 0.0).filter(func(reason): return reason.term == Rules.Term.DANGER))
	return found


## Why he wants a missing thing: it answers a need, or it is on his mind or liked.
func _wanted(subject) -> Array:
	var result: Array = []
	for found in _answers.wanted_for(subject):
		result.append(WorthReason.new(Rules.Term.BODILY_NEED, found[1], &"search", found[0], {}))
	if not result.is_empty():
		return result
	var held = null if _associations == null else _associations.get_association(subject)
	if _on_his_mind(subject) or held != null and held["valence"] > 0.0:
		result.append(WorthReason.new(Rules.Term.LIKING, WANTED_LIKING, &"search", &"wanted", {}))
	return result


func _on_his_mind(subject) -> bool:
	var bound: Array = [] if _agenda == null else _agenda.wants().map(func(want): return want.bindings)
	if _projects != null:
		bound.append_array(_projects.instances().map(func(instance): return instance.subject_bindings))
	return bound.any(func(bindings): return bindings.role_names().any(
		func(role): return bindings.get_subject(role).equals(subject)))
