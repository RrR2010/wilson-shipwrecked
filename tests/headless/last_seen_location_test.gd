extends SceneTree

## Last-seen location as an ordinary RELATION belief (DOMAIN_EPISTEMIC_INVESTIGATION.md, #133).

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const ObservationCoverage = preload("res://src/domain/cognition/observation_coverage.gd")
const CurrentIntentionStore = preload("res://src/domain/cognition/current_intention_store.gd")
const EntityStore = preload("res://src/domain/world/entity_store.gd")
const WorldRelationStore = preload("res://src/domain/world/world_relation_store.gd")
const WilsonWorldState = preload("res://src/domain/world/wilson_world_state.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

var failures: Array[String] = []
var completed := false


func _init() -> void:
	_newest_location_replaces()
	_age_and_view()
	_not_there_needs_coverage()
	_sighting_restores()
	_bounded()
	_survives_snapshot()
	completed = true
	if not completed:
		failures.append("Test body did not complete")
	if failures.is_empty():
		print("PASS last_seen_location_test")
		quit(0)
		return
	for failure in failures:
		push_error(failure)
	print("FAIL last_seen_location_test")
	quit(1)


func _newest_location_replaces() -> void:
	var beliefs = BeliefStore.new()
	var memory = LocationMemory.new(beliefs)
	var thing = _thing(&"thing_1")
	_check(memory.query_last_seen(thing).status == LocationMemory.Status.UNKNOWN, "never seen is UNKNOWN")
	_see(beliefs, thing, &"at_place", _place(&"beach"))
	_see(beliefs, thing, &"inside", _thing(&"box_1"))
	var seen: Dictionary = memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.KNOWN, "seen is KNOWN")
	_check(seen.location.equals(_thing(&"box_1")), "the newer location replaces the older one")
	_check(beliefs.entry_count() == 1, "one current location claim per subject")
	# A relation that is not a location is left alone.
	var near = BeliefProposition.new(EpistemicClaim.relation_claim(RuntimeWorldRef.wilson(), DomainId.relation_type(&"perceptibly_near"), thing))
	beliefs.apply_evidence(BeliefEvidence.new(near, true, 0.9, &"near", &"vision"))
	_see(beliefs, thing, &"held_by", RuntimeWorldRef.wilson())
	_check(beliefs.get_entry(near) != null, "a non-location relation is not replaced")


func _age_and_view() -> void:
	var beliefs = BeliefStore.new()
	var memory = LocationMemory.new(beliefs)
	var thing = _thing(&"thing_1")
	_see(beliefs, thing, &"at_place", _place(&"beach"))
	beliefs.advance(500.0, {})
	_check(is_equal_approx(memory.query_last_seen(thing).age, 500.0), "location age advances while out of view")
	beliefs.advance(1.0, {thing.key(): true})
	_check(memory.query_last_seen(thing).age == 0.0, "a subject in view has age zero")


func _not_there_needs_coverage() -> void:
	var beliefs = BeliefStore.new()
	var memory = LocationMemory.new(beliefs)
	var thing = _thing(&"thing_1")
	var beach = _place(&"beach")
	_see(beliefs, thing, &"at_place", beach)
	_check(not memory.mark_not_there(thing, _coverage(beach, ObservationCoverage.CoverageClass.LOW)), "a glance does not contradict")
	_check(not memory.mark_not_there(thing, _coverage(_place(&"cliff"), ObservationCoverage.CoverageClass.HIGH)), "coverage of another place says nothing")
	_check(not memory.mark_not_there(thing, _coverage(beach, ObservationCoverage.CoverageClass.HIGH, {thing.key(): true})), "perceived there is not missing")
	_check(memory.query_last_seen(thing).status == LocationMemory.Status.KNOWN, "no MISSING without coverage")
	_check(memory.mark_not_there(thing, _coverage(beach, ObservationCoverage.CoverageClass.HIGH)), "covered and absent is MISSING")
	var seen: Dictionary = memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.MISSING, "status is MISSING")
	_check(seen.location.equals(beach), "the old place is kept as search origin")
	_check(not memory.mark_not_there(thing, _coverage(beach, ObservationCoverage.CoverageClass.HIGH)), "the mismatch is reported once")


func _sighting_restores() -> void:
	var beliefs = BeliefStore.new()
	var memory = LocationMemory.new(beliefs)
	var thing = _thing(&"thing_1")
	var beach = _place(&"beach")
	_see(beliefs, thing, &"at_place", beach)
	memory.mark_not_there(thing, _coverage(beach, ObservationCoverage.CoverageClass.HIGH))
	memory.record_searched(thing, _place(&"cliff"))
	_see(beliefs, thing, &"at_place", beach)
	var seen: Dictionary = memory.query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.KNOWN and seen.searched.is_empty(), "seeing it again restores KNOWN and clears the search")


func _bounded() -> void:
	var beliefs = BeliefStore.new()
	var memory = LocationMemory.new(beliefs)
	var attached = _thing(&"thing_00")
	var protected := {attached.key(): true}
	for index in range(BeliefStore.MAX_REMEMBERED_LOCATIONS + 1):
		_see(beliefs, _thing(StringName("thing_%02d" % index)), &"at_place", _place(&"beach"), protected)
		beliefs.advance(1.0, {})
	_check(beliefs.entry_count() == BeliefStore.MAX_REMEMBERED_LOCATIONS, "remembered locations are bounded")
	_check(memory.query_last_seen(attached).status == LocationMemory.Status.KNOWN, "an attached thing is kept")
	_check(memory.query_last_seen(_thing(&"thing_01")).status == LocationMemory.Status.UNKNOWN, "the oldest unattached is removed first")


func _survives_snapshot() -> void:
	var beliefs = BeliefStore.new()
	var memory = LocationMemory.new(beliefs)
	var thing = _thing(&"thing_1")
	var beach = _place(&"beach")
	_see(beliefs, thing, &"at_place", beach)
	beliefs.advance(400.0, {})
	memory.mark_not_there(thing, _coverage(beach, ObservationCoverage.CoverageClass.HIGH))
	memory.record_searched(thing, _place(&"cliff"))
	var service = SimulationSnapshotService.new()
	var snapshot: Dictionary = service.capture(
		EntityStore.new(), WorldRelationStore.new(), WilsonWorldState.new(DomainId.place(&"beach")), beliefs, CurrentIntentionStore.new()
	)
	var restored = service.restore(JSON.parse_string(JSON.stringify(snapshot)))
	var seen: Dictionary = LocationMemory.new(restored.beliefs).query_last_seen(thing)
	_check(seen.status == LocationMemory.Status.MISSING, "restore keeps MISSING")
	_check(seen.location.equals(beach), "restore keeps the old place")
	_check(is_equal_approx(seen.age, 400.0), "restore keeps the age")
	_check(seen.searched.size() == 1 and seen.searched[0] == _place(&"cliff").sort_key(), "restore keeps the searched places")


func _see(beliefs, subject, relation: StringName, location, protected: Dictionary = {}) -> void:
	var proposition = BeliefProposition.new(EpistemicClaim.relation_claim(subject, DomainId.relation_type(relation), location))
	beliefs.apply_evidence(BeliefEvidence.new(proposition, true, 0.9, &"seen", &"vision"), protected)


func _coverage(scope, coverage_class: int, perceived: Dictionary = {}):
	return ObservationCoverage.new(scope, EpistemicClaim.LOCATION_RELATIONS, &"vision", coverage_class, perceived)


func _thing(id: StringName):
	return RuntimeWorldRef.entity(DomainId.entity(id))


func _place(id: StringName):
	return RuntimeWorldRef.place(DomainId.place(id))


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
