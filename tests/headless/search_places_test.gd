extends SceneTree

## Searching for a missing thing, from Wilson's memory only (#133, scene 41).

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const ObservationCoverage = preload("res://src/domain/cognition/observation_coverage.gd")
const SearchCandidateSource = preload("res://src/domain/cognition/search_candidate_source.gd")
const DecisionCore = preload("res://src/domain/cognition/decision_core.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

var failures: Array[String] = []
var completed := false


func _init() -> void:
	_places_from_memory()
	_one_place_per_step_and_terminates()
	_dispositions()
	completed = true
	if not completed:
		failures.append("Test body did not complete")
	if failures.is_empty():
		print("PASS search_places_test")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	print("FAIL search_places_test")
	quit(1)


func _places_from_memory() -> void:
	var expected: Array = [
		_place(&"beach").sort_key(),        # around the container it was in
		_thing(&"basket_1").sort_key(),     # containers there
		_thing(&"boulder_1").sort_key(),    # other spots there
		_place(&"grotto").sort_key(),       # where that kind was seen
		_place(&"cliff").sort_key(),         # where a suspected taker was last seen
	]
	for reversed in [false, true]:
		var memory = _scenario(reversed)
		var places: Array = memory.derive_search_places(_thing(&"spoon_1"), [_thing(&"other_actor")])
		_check(places.map(func(place): return place.sort_key()) == expected, "places and order: %s" % str(places))
		_check(not memory.derive_search_places(_thing(&"spoon_1")).any(func(place): return place.equals(_place(&"cliff"))), "no suspect without suspicion")
	var crowded = _scenario(false)
	for index in range(20):
		_see(crowded_store, _thing(StringName("pebble_%02d" % index)), &"at_place", _place(&"beach"))
	_check(crowded.derive_search_places(_thing(&"spoon_1")).size() == LocationMemory.MAX_SEARCH_PLACES, "derived places are bounded")


var crowded_store


## A spoon last seen inside a box on the beach, now missing.
func _scenario(reversed: bool):
	var beliefs = BeliefStore.new()
	crowded_store = beliefs
	var facts: Array = [
		[_thing(&"spoon_1"), &"inside", _thing(&"box_1")],
		[_thing(&"box_1"), &"at_place", _place(&"beach")],
		[_thing(&"basket_1"), &"at_place", _place(&"beach")],
		[_thing(&"boulder_1"), &"at_place", _place(&"beach")],
		[_thing(&"spoon_2"), &"at_place", _place(&"grotto")],
		[_thing(&"other_actor"), &"at_place", _place(&"cliff")],
	]
	if reversed:
		facts.reverse()
	for fact in facts:
		_see(beliefs, fact[0], fact[1], fact[2])
	_tag(beliefs, _thing(&"spoon_1"), &"scoop")
	_tag(beliefs, _thing(&"spoon_2"), &"scoop")
	_tag(beliefs, _thing(&"basket_1"), &"container")
	var memory = LocationMemory.new(beliefs)
	memory.mark_not_there(_thing(&"spoon_1"), ObservationCoverage.new(
		_thing(&"box_1"), EpistemicClaim.LOCATION_RELATIONS, &"vision", ObservationCoverage.CoverageClass.EXHAUSTIVE_FOR_QUERY
	))
	return memory


func _one_place_per_step_and_terminates() -> void:
	var memory = _scenario(false)
	var source = SearchCandidateSource.new(memory)
	var wants: Array = [{"subject": _thing(&"spoon_1"), "reasons": []}]
	var visited: Array = []
	var last_curiosity := INF
	for step in range(10):
		var candidates: Array = source.generate(wants, 0.9, _distance)
		if candidates.is_empty():
			break
		_check(candidates.size() == 1, "one place per step")
		var place = candidates[0].bindings.get_subject(&"place")
		_check(not visited.has(place.sort_key()), "a searched place is not offered again")
		visited.append(place.sort_key())
		var curiosity_worth := _term(candidates[0], DecisionRules.Term.CURIOSITY)
		_check(curiosity_worth < last_curiosity, "worth falls as places are searched")
		last_curiosity = curiosity_worth
		_check(_term(candidates[0], DecisionRules.Term.EFFORT) > 0.0, "effort comes from believed distance")
		source.record_outcome(candidates[0].intention_id, candidates[0].bindings)
		_check(memory.query_last_seen(_thing(&"spoon_1")).searched.has(place.sort_key()), "the ended step counts as searched")
	_check(visited.size() == LocationMemory.MAX_SEARCHED, "at most four places per search: %s" % str(visited))
	_check(source.generate([{"subject": _thing(&"spoon_2"), "reasons": []}], 0.9, _distance).is_empty(), "nothing to search for a thing that is where he left it")


func _dispositions() -> void:
	var curious_total := 0
	var incurious_total := 0
	var hungry_total := 0
	for run_seed in range(30):
		var curious := _search(run_seed, 0.9, 0.0)
		var incurious := _search(run_seed, 0.3, 0.0)
		var hungry := _search(run_seed, 0.9, 1.0)
		curious_total += curious
		incurious_total += incurious
		hungry_total += hungry
		_check(curious == _search(run_seed, 0.9, 0.0), "same seed gives the same search")
		_check(curious >= incurious, "seed %d: curious searches at least as many places" % run_seed)
	_check(curious_total > incurious_total, "curious searches more: %d vs %d" % [curious_total, incurious_total])
	_check(curious_total > hungry_total, "need pressure shortens the search: %d vs %d" % [curious_total, hungry_total])


## Places searched before Wilson chooses to do something else.
func _search(run_seed: int, curiosity: float, hunger_urgency: float) -> int:
	var memory = _scenario(false)
	var source = SearchCandidateSource.new(memory)
	var random = RunRandomState.new(run_seed)
	var mind = DecisionMind.derive({&"hunger": hunger_urgency}, curiosity, 0.0, [])
	var liking = WorthReason.new(DecisionRules.Term.LIKING, 0.15, &"attachment", &"thing")
	var searched := 0
	for step in range(10):
		var candidates: Array = source.generate([{"subject": _thing(&"spoon_1"), "reasons": [liking]}], curiosity, _distance)
		if candidates.is_empty():
			break
		var record = DecisionCore.new().what_now(candidates, mind, random)
		if record.winner.is_idle():
			break
		searched += 1
		source.record_outcome(record.winner.intention_id, record.winner.bindings)
	return searched


func _distance(_place_ref) -> float:
	return 6.0


func _term(candidate, term: int) -> float:
	for reason in candidate.reasons:
		if reason.term == term:
			return reason.value
	return 0.0


func _see(beliefs, subject, relation: StringName, location) -> void:
	var proposition = BeliefProposition.new(EpistemicClaim.relation_claim(subject, DomainId.relation_type(relation), location))
	beliefs.apply_evidence(BeliefEvidence.new(proposition, true, 0.9, &"seen", &"vision"))


func _tag(beliefs, subject, tag: StringName) -> void:
	var proposition = BeliefProposition.new(EpistemicClaim.property_claim(subject, DomainId.property(tag), true))
	beliefs.apply_evidence(BeliefEvidence.new(proposition, true, 0.9, &"seen", &"vision"))


func _thing(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _place(id: StringName):
	return RuntimeWorldRef.place(DomainId.place(id))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
