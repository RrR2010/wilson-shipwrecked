extends SceneTree

## The lazy peek of #111: a nearer remembered-empty source may be checked first.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const RememberedSourcePeek = preload("res://src/domain/cognition/remembered_source_peek.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DriveCandidateDefinition = preload("res://src/domain/cognition/drive_candidate_definition.gd")
const PerceivedOpportunityDefinition = preload("res://src/domain/cognition/perceived_opportunity_definition.gd")
const DriveBackedBelievedOpportunityCandidateSource = preload("res://src/domain/cognition/drive_backed_believed_opportunity_candidate_source.gd")
const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

var failures: Array[String] = []
var completed := false


class DriveStub:
	extends RefCounted
	var tired := 0.0
	func band(_id) -> int:
		return 2
	func urgency(id) -> float:
		return tired if id == DriveState.ENERGY else 1.0
	func value(_id) -> float:
		return 1.0


func _init() -> void:
	_nearer_only_and_seeded()
	completed = true
	if not completed:
		failures.append("Test body did not complete")
	if failures.is_empty():
		print("PASS remembered_source_peek_test")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	print("FAIL remembered_source_peek_test")
	quit(1)


func _nearer_only_and_seeded() -> void:
	var rested := 0
	var tired := 0
	for run_seed in range(200):
		var first: StringName = _choice(run_seed, 0.0, 2.0, 10.0)
		_check(first == _choice(run_seed, 0.0, 2.0, 10.0), "deterministic for a seed")
		if first == &"empty_one":
			rested += 1
		if _choice(run_seed, 1.0, 2.0, 10.0) == &"empty_one":
			tired += 1
		_check(_choice(run_seed, 1.0, 10.0, 2.0) == &"stocked_one", "never when the empty one is farther")
		_check(_choice(run_seed, 1.0, 8.0, 10.0) == &"stocked_one", "never when not clearly nearer")
	_check(rested > 0 and tired > rested and tired < 200, "occasional, more often when tired: %d, %d" % [rested, tired])


func _choice(run_seed: int, tiredness: float, empty_distance: float, stocked_distance: float) -> StringName:
	var beliefs = BeliefStore.new()
	var edible = DomainId.property(&"edible")
	var seek = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_food")
	var distances := {}
	for entry in [[&"empty_one", &"near", 0.0, empty_distance], [&"stocked_one", &"far", 3.0, stocked_distance]]:
		var thing = RuntimeWorldRef.entity(DomainId.entity(entry[0]))
		var place = RuntimeWorldRef.place(DomainId.place(entry[1]))
		distances[place.sort_key()] = entry[3]
		for claim in [
			EpistemicClaim.property_claim(thing, edible, true),
			EpistemicClaim.quantity_claim(thing, entry[2]),
			EpistemicClaim.relation_claim(thing, DomainId.relation_type(&"at_place"), place),
		]:
			beliefs.apply_evidence(BeliefEvidence.new(BeliefProposition.new(claim), true, 0.9, &"seen", &"vision"))
	beliefs.advance(BeliefStore.EMPTY_STALE_SECONDS, {})
	var drives = DriveStub.new()
	drives.tired = tiredness
	var peek = RememberedSourcePeek.new(
		LocationMemory.new(beliefs), RunRandomState.new(run_seed), drives, func(place): return distances[place.sort_key()]
	)
	var candidates: Array = DriveBackedBelievedOpportunityCandidateSource.new(
		drives, beliefs,
		[DriveCandidateDefinition.new(DriveState.HUNGER, seek, 0.1)],
		[PerceivedOpportunityDefinition.new(EpistemicClaim.Kind.PROPERTY, edible, seek, DecisionCandidate.Scope.INTENTIONAL, 0.1)],
		peek
	).generate()
	_check(candidates.size() == 1, "one source offered")
	if candidates.is_empty():
		return &""
	var target: StringName = candidates[0].bindings.get_subject(&"target").id.value
	_check((candidates[0].provenance["expectation"] == "peek") == (target == &"empty_one"), "a peek is explained")
	return target


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
