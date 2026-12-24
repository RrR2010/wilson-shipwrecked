extends SceneTree

## Domain regression for checking remembered food. Wilson may return to a patch he
## believes empty only after he has not perceived it for EMPTY_STALE_SECONDS, and
## only when no stocked-or-unknown food source is available. No hidden World reads.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const BeliefLearningCoordinator = preload("res://src/application/simulation/belief_learning_coordinator.gd")
const BeliefLearningService = preload("res://src/domain/cognition/belief_learning_service.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const DriveCandidateDefinition = preload("res://src/domain/cognition/drive_candidate_definition.gd")
const PerceivedOpportunityDefinition = preload("res://src/domain/cognition/perceived_opportunity_definition.gd")
const DriveBackedBelievedOpportunityCandidateSource = preload("res://src/domain/cognition/drive_backed_believed_opportunity_candidate_source.gd")
const NeedDrivenInvestigationCandidateSource = preload("res://src/domain/cognition/need_driven_investigation_candidate_source.gd")
const DecisionCandidate = preload("res://src/domain/cognition/decision_candidate.gd")
const BeliefBootstrapSeed = preload("res://src/application/bootstrap/belief_bootstrap_seed.gd")

var failures: Array[String] = []

class DriveStub:
	extends RefCounted
	var band_value := 2
	func band(_id) -> int:
		return band_value
	func urgency(_id) -> float:
		return 1.0
	func value(_id) -> float:
		return 1.0

var _food_a
var _food_b
var _edible
var _seek
var _investigate
var _investigation_property


func _init() -> void:
	_food_a = RuntimeWorldRef.entity(DomainId.entity(&"near_berries"))
	_food_b = RuntimeWorldRef.entity(DomainId.entity(&"far_berries"))
	_edible = DomainId.property(&"edible")
	_seek = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"seek_food")
	_investigate = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"investigate_food_lead")
	_investigation_property = DomainId.property(&"investigation_lead")
	_test_aging_threshold()
	_test_small_steps_equal_large_step()
	_test_in_view_never_stales()
	_test_new_evidence_resets_age()
	_test_crossing_reported_once()
	_test_restored_age_round_trips()
	_test_drive_source_checks_stale_only_as_fallback()
	_test_drive_source_ignores_fresh_empty()
	_test_investigation_treats_stale_as_known_food()
	_test_coordinator_advance_uses_accessible_keys()
	if failures.is_empty():
		print("PASS remembered_food_check_test")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		print("FAIL remembered_food_check_test")
		quit(1)


func _empty_store(food) -> BeliefStore:
	var store := BeliefStore.new()
	store.apply_evidence(BeliefEvidence.new(BeliefProposition.new(EpistemicClaim.property_claim(food, _edible, true)), true, 0.9, &"seed", &"memory"))
	store.apply_evidence(BeliefEvidence.new(BeliefProposition.new(EpistemicClaim.quantity_claim(food, 0)), true, 0.9, &"seen_empty", &"vision"))
	return store


func _test_aging_threshold() -> void:
	var store := _empty_store(_food_a)
	store.advance(179.0, {})
	_check(store.quantity_expectation(_food_a) == BeliefStore.Expectation.EMPTY, "remembered empty is still EMPTY at 179 s")
	store.advance(1.0, {})
	_check(store.quantity_expectation(_food_a) == BeliefStore.Expectation.STALE_EMPTY, "remembered empty is STALE_EMPTY at 180 s")


func _test_small_steps_equal_large_step() -> void:
	var store := _empty_store(_food_a)
	for _i in range(360):
		store.advance(0.5, {})
	_check(store.quantity_expectation(_food_a) == BeliefStore.Expectation.STALE_EMPTY, "360 half-second steps reach stale like one 180 s step")
	var age: float = store.get_entry(BeliefProposition.new(EpistemicClaim.quantity_claim(_food_a, 0))).observed_age
	_check(is_equal_approx(age, BeliefStore.EMPTY_STALE_SECONDS), "observed age is capped at the stale threshold")


func _test_in_view_never_stales() -> void:
	var store := _empty_store(_food_a)
	store.advance(1000.0, {_food_a.key(): true})
	_check(store.quantity_expectation(_food_a) == BeliefStore.Expectation.EMPTY, "a bush in view never goes stale")


func _test_new_evidence_resets_age() -> void:
	var store := _empty_store(_food_a)
	store.advance(170.0, {})
	store.apply_evidence(BeliefEvidence.new(BeliefProposition.new(EpistemicClaim.quantity_claim(_food_a, 0)), true, 0.9, &"seen_again", &"vision"))
	store.advance(10.0, {})
	_check(store.quantity_expectation(_food_a) == BeliefStore.Expectation.EMPTY, "new observation resets the empty age")


func _test_crossing_reported_once() -> void:
	var store := _empty_store(_food_a)
	_check(store.advance(179.0, {}) == false, "no crossing before the threshold")
	_check(store.advance(1.0, {}) == true, "crossing reported when a remembered empty becomes stale")
	_check(store.advance(5.0, {}) == false, "an already stale subject does not report a crossing again")


func _test_restored_age_round_trips() -> void:
	var store := BeliefStore.new()
	var proposition := BeliefProposition.new(EpistemicClaim.quantity_claim(_food_a, 0))
	_check(store.restore_entry(proposition, 0.9, 1, &"seed", &"vision", 170.0).ok, "quantity belief with observed age restores")
	_check(store.quantity_expectation(_food_a) == BeliefStore.Expectation.EMPTY, "restored age 170 s is still EMPTY")
	_check(store.advance(10.0, {}) == true, "restored age continues toward stale")
	var seed = BeliefBootstrapSeed.new(proposition, 0.9, 1, &"seed", &"vision", 42.0)
	_check(is_equal_approx(seed.observed_age, 42.0), "bootstrap seed carries observed age")


func _test_drive_source_checks_stale_only_as_fallback() -> void:
	var store := _empty_store(_food_a)
	store.apply_evidence(BeliefEvidence.new(BeliefProposition.new(EpistemicClaim.property_claim(_food_b, _edible, true)), true, 0.7, &"seed_far", &"memory"))
	store.apply_evidence(BeliefEvidence.new(BeliefProposition.new(EpistemicClaim.quantity_claim(_food_b, 3)), true, 0.9, &"seen_full", &"vision"))
	var source = _drive_source(store)
	store.advance(EMPTY_AGE_FOR_TEST(), {})
	var candidates: Array = source.generate()
	_check(candidates.size() == 1, "only the stocked patch is offered while a stale-empty patch exists")
	if candidates.size() == 1:
		_check(candidates[0].bindings.get_subject(&"target").equals(_food_b), "stocked patch is preferred over stale-empty")
		_check(String(candidates[0].provenance.get("expectation", "")) == "stocked_or_unknown", "stocked candidate provenance")
	# Only stale-empty food remains: Wilson checks it, and the provenance says so.
	var lone_store := _empty_store(_food_a)
	lone_store.advance(EMPTY_AGE_FOR_TEST(), {})
	var lone_candidates: Array = _drive_source(lone_store).generate()
	_check(lone_candidates.size() == 1, "stale-empty patch is offered when nothing else is stocked")
	if lone_candidates.size() == 1:
		_check(String(lone_candidates[0].provenance.get("expectation", "")) == "stale_empty", "stale candidate provenance says stale_empty")


func _test_drive_source_ignores_fresh_empty() -> void:
	var store := _empty_store(_food_a)
	_check(_drive_source(store).generate().is_empty(), "fresh remembered-empty patch is not offered")


func _test_investigation_treats_stale_as_known_food() -> void:
	var store := _empty_store(_food_a)
	store.apply_evidence(BeliefEvidence.new(BeliefProposition.new(EpistemicClaim.property_claim(_food_a, _investigation_property, true)), true, 0.9, &"lead", &"vision"))
	var drives := DriveStub.new()
	drives.band_value = DriveState.UrgencyBand.URGENT
	var source := NeedDrivenInvestigationCandidateSource.new(drives, store, _edible, _investigation_property, _investigate)
	_check(source.generate().size() == 1, "fresh empty patch with a lead yields the investigation fallback")
	store.advance(EMPTY_AGE_FOR_TEST(), {})
	_check(source.generate().is_empty(), "stale-empty patch counts as known food and suppresses the investigation wreck")


func _test_coordinator_advance_uses_accessible_keys() -> void:
	var store := _empty_store(_food_a)
	var accessible := _FakeAccessible.new({_food_a.key(): true})
	var learner := BeliefLearningService.new()
	var coordinator := BeliefLearningCoordinator.new(learner, store, null, accessible)
	_check(coordinator.advance(1000.0) == false, "in-view subject does not cross while accessible")
	accessible.keys = {}
	_check(coordinator.advance(EMPTY_AGE_FOR_TEST()) == true, "coordinator reports crossing once the subject leaves view")
	_check(coordinator.process(PerceptionResult.new()).get("derived_evidence", []).is_empty(), "empty perception is a no-op")


func EMPTY_AGE_FOR_TEST() -> float:
	return BeliefStore.EMPTY_STALE_SECONDS


func _drive_source(store: BeliefStore):
	return DriveBackedBelievedOpportunityCandidateSource.new(
		DriveStub.new(), store,
		[DriveCandidateDefinition.new(DriveState.HUNGER, _seek, 0.1)],
		[PerceivedOpportunityDefinition.new(EpistemicClaim.Kind.PROPERTY, _edible, _seek, DecisionCandidate.Scope.INTENTIONAL, 0.1)]
	)


class _FakeAccessible:
	extends RefCounted
	var keys: Dictionary
	func _init(p_keys: Dictionary) -> void:
		keys = p_keys
	func accessible_keys() -> Dictionary:
		return keys.duplicate()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
