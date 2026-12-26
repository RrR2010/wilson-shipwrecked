class_name BeliefLearningCoordinator
extends RefCounted

const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const RefusalMemory = preload("res://src/domain/cognition/refusal_memory.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

## Application-layer bridge from perceptual evidence proposals to Wilson's
## authoritative BeliefStore. The domain learner derives evidence; this
## coordinator is the named owner boundary that applies it.

var _learner
var _belief_store
var _reconciliation


var _accessible_source
var _locations
var _protected_keys: Callable


## `protected_keys` returns the subject keys whose location is forgotten last
## (things Wilson is attached to).
func _init(learner, belief_store, reconciliation = null, accessible_source = null, protected_keys: Callable = Callable()) -> void:
	assert(learner != null, "BeliefLearningCoordinator requires learner")
	assert(belief_store != null, "BeliefLearningCoordinator requires BeliefStore")
	if reconciliation != null:
		assert(reconciliation.has_method("derive"), "Belief reconciliation must implement derive(perceptual_evidence, existing_entries)")
	assert(accessible_source == null or accessible_source.has_method("accessible_keys"), "Accessible source must implement accessible_keys()")
	_learner = learner
	_belief_store = belief_store
	_reconciliation = reconciliation
	_accessible_source = accessible_source
	_locations = LocationMemory.new(belief_store)
	_protected_keys = protected_keys


## Ages remembered quantities. Returns true when a remembered-empty expectation
## becomes stale on this call (a reconsideration opportunity, reported once).
func advance(elapsed: float) -> bool:
	var in_view: Dictionary = {} if _accessible_source == null else _accessible_source.accessible_keys()
	return _belief_store.advance(elapsed, in_view)


func process(perception_result) -> Dictionary:
	assert(perception_result != null, "process requires PerceptionResult")
	var derived_evidence: Array = []
	var mutation_results: Array = []
	for perceptual_evidence in perception_result.evidence:
		var derived: Array
		if _reconciliation != null:
			# Only beliefs about the same subject can be the same mutable fact.
			var claim = perceptual_evidence.claim
			derived = _reconciliation.derive(
				perceptual_evidence, [] if claim == null else _belief_store.entries_about(claim.subject)
			)
		else:
			derived = _learner.derive(perceptual_evidence)
		for belief_evidence in derived:
			derived_evidence.append(belief_evidence)
			mutation_results.append(_belief_store.apply_evidence(
				belief_evidence, _protected_keys.call() if _protected_keys.is_valid() else {}
			))
	# Sightings first, so a thing seen elsewhere in the same step is not "missing".
	var mismatches: Array = _locations.apply_coverages(perception_result.coverage)
	# Last, so what a refusal is remembered against is what he now believes.
	for event in perception_result.observed_events:
		var refused = _refusal_evidence(event)
		if refused != null:
			derived_evidence.append(refused)
			mutation_results.append(_belief_store.apply_evidence(refused))
	return {
		"derived_evidence": derived_evidence,
		"mutation_results": mutation_results,
		"expectation_mismatches": mismatches,
	}


## His own refused attempt, as far as he perceived it; null for any other event.
func _refusal_evidence(event):
	if event.event_type.value != ContentRegistry.ATTEMPT_REJECTED_EVENT or event.action_id == null:
		return null
	var bindings = RoleBinding.new()
	var own := false
	for role in event.perceived_bindings:
		bindings.bind(role, event.perceived_bindings[role])
		own = own or (role == &"actor" and event.perceived_bindings[role].equals(RuntimeWorldRef.wilson()))
	if not own:
		return null
	var claim = RefusalMemory.claim(_belief_store, event.action_id.value, bindings, &"actor")
	if claim == null:
		return null
	return BeliefEvidence.new(BeliefProposition.new(claim), true, 1.0, event.execution_id, &"own_act")
