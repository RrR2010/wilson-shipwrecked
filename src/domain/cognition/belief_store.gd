class_name BeliefStore
extends "res://src/domain/core/state_owner.gd"

const BeliefEntry = preload("res://src/domain/cognition/belief_entry.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Wilson cognition authority for proposition confidence.
## Secondary indexes/projections must be reconstructible from this store.

## Seconds without perceiving a subject after which a remembered "empty" quantity
## is no longer current: Wilson may go back to check it, once.
const EMPTY_STALE_SECONDS := 180.0

## Bound on subjects with a remembered location (GUARDS_AND_CALIBRATION.md §11.1).
const MAX_REMEMBERED_LOCATIONS := 64

## Wilson's expectation for a subject's quantity, derived only from his own beliefs.
enum Expectation { STOCKED_OR_UNKNOWN, EMPTY, STALE_EMPTY }

var _entries: Dictionary = {}

## A location claim replaces the subject's previous one. `protected_keys` (subject
## keys he is attached to) are the last to be forgotten when locations are full.
func apply_evidence(evidence, protected_keys: Dictionary = {}):
	assert(evidence != null, "apply_evidence requires BeliefEvidence")
	var key = evidence.proposition.key()
	var entry = _entries.get(key)
	var new_location: bool = evidence.supports and evidence.proposition.claim.is_location()
	if new_location:
		var previous = location_entry(evidence.proposition.claim.subject)
		if previous != null and previous != entry:
			_entries.erase(previous.proposition.key())
	if entry == null:
		entry = BeliefEntry.new(evidence.proposition)
		_entries[key] = entry
	entry.apply_evidence(evidence)
	if new_location:
		_trim_locations(protected_keys)
	return MutationResult.success(&"belief_evidence_applied", entry)

func restore_entry(
	proposition,
	confidence: float,
	evidence_count: int,
	last_source_execution_id: StringName = &"",
	last_modality: StringName = &"",
	observed_age: float = 0.0,
	missing: bool = false,
	searched: Array = []
):
	assert(proposition != null, "restore_entry requires proposition")
	assert(confidence >= 0.0 and confidence <= 1.0, "confidence must be within [0,1]")
	assert(evidence_count >= 0, "evidence_count must be >= 0")
	assert(is_finite(observed_age) and observed_age >= 0.0, "observed_age must be finite and >= 0")
	# A bare claim has the same identity; hold it as the proposition it stands for.
	if proposition.get_script() == EpistemicClaim:
		proposition = BeliefProposition.new(proposition)
	var key = proposition.key()
	if _entries.has(key):
		return MutationResult.failure(&"duplicate_belief_restore", [String(key)])
	var is_location: bool = proposition.claim.is_location()
	if is_location and location_entry(proposition.claim.subject) != null:
		return MutationResult.failure(&"conflicting_location_restore", [String(key)])
	assert(is_location or (not missing and searched.is_empty()), "only a location claim can be missing or searched")
	var entry = BeliefEntry.new(proposition, confidence)
	entry.evidence_count = evidence_count
	entry.last_source_execution_id = last_source_execution_id
	entry.last_modality = last_modality
	entry.observed_age = observed_age if is_location else minf(observed_age, EMPTY_STALE_SECONDS)
	entry.missing = missing
	entry.searched.assign(searched)
	_entries[key] = entry
	return MutationResult.success(&"belief_entry_restored", entry)

## Ages remembered quantities and locations by elapsed time. Subjects in view (keys of the
## currently accessible perception set) are refreshed to age zero, because
## perception is edge-driven and an unchanged bush in front of Wilson emits nothing.
## Returns true when some subject's expectation becomes STALE_EMPTY on this call.
func advance(elapsed: float, in_view_keys: Dictionary) -> bool:
	assert(is_finite(elapsed) and elapsed >= 0.0, "elapsed must be finite and >= 0")
	var stale_before := _stale_subject_keys()
	for entry in _entries.values():
		var claim = entry.proposition.claim
		if claim == null or not (claim.kind == EpistemicClaim.Kind.QUANTITY or claim.is_location()):
			continue
		if in_view_keys.has(claim.subject.key()):
			entry.observed_age = 0.0
		elif claim.is_location():
			entry.observed_age += elapsed
		else:
			entry.observed_age = minf(entry.observed_age + elapsed, EMPTY_STALE_SECONDS)
	for key in _stale_subject_keys():
		if not stale_before.has(key):
			return true
	return false

## Strongest (highest-confidence) quantity belief decides the expectation.
## A newer contradictory observation lowers prior quantity confidence.
func quantity_expectation(subject) -> int:
	assert(subject != null, "quantity_expectation requires subject")
	var entry = _strongest_quantity_entries().get(subject.key())
	if entry == null:
		return Expectation.STOCKED_OR_UNKNOWN
	return _expectation_of(entry)

## The subject's current location claim entry, or null.
func location_entry(subject):
	assert(subject != null, "location_entry requires subject")
	for entry in _entries.values():
		var claim = entry.proposition.claim
		if claim.is_location() and claim.subject.equals(subject):
			return entry
	return null

## Every current location claim entry, unordered.
func location_entries() -> Array:
	return _entries.values().filter(func(entry): return entry.proposition.claim.is_location())

func get_entry(proposition):
	assert(proposition != null, "get_entry requires proposition")
	return _entries.get(proposition.key())

func entries() -> Array:
	# The dictionary keys are the sort keys; deriving them again per comparison is slow.
	var keys: Array = _entries.keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	return keys.map(func(key): return _entries[key])

func entry_count() -> int:
	return _entries.size()


## Oldest unprotected first; protected ones only when nothing else is left.
func _trim_locations(protected_keys: Dictionary) -> void:
	var locations: Array = _entries.values().filter(func(entry): return entry.proposition.claim.is_location())
	if locations.size() <= MAX_REMEMBERED_LOCATIONS:
		return
	locations.sort_custom(func(a, b):
		var a_kept: bool = protected_keys.has(a.proposition.claim.subject.key())
		var b_kept: bool = protected_keys.has(b.proposition.claim.subject.key())
		if a_kept != b_kept:
			return b_kept
		if a.observed_age != b.observed_age:
			return a.observed_age > b.observed_age
		return a.proposition.sort_key() < b.proposition.sort_key()
	)
	for entry in locations.slice(0, locations.size() - MAX_REMEMBERED_LOCATIONS):
		_entries.erase(entry.proposition.key())


func _expectation_of(entry) -> int:
	var expected: Variant = entry.proposition.claim.value
	if expected == null or float(expected) > 0.0:
		return Expectation.STOCKED_OR_UNKNOWN
	return Expectation.STALE_EMPTY if entry.observed_age >= EMPTY_STALE_SECONDS else Expectation.EMPTY


## One unsorted pass, so per-step aging does not sort the whole store. Ties on
## confidence resolve to the smallest sort_key, matching the first sorted entry.
func _strongest_quantity_entries() -> Dictionary:
	var best := {}
	for entry in _entries.values():
		var claim = entry.proposition.claim
		if claim.kind != EpistemicClaim.Kind.QUANTITY:
			continue
		var key = claim.subject.key()
		var current = best.get(key)
		if current == null or entry.confidence > current.confidence \
				or (entry.confidence == current.confidence and entry.proposition.sort_key() < current.proposition.sort_key()):
			best[key] = entry
	return best


func _stale_subject_keys() -> Dictionary:
	var result := {}
	var best := _strongest_quantity_entries()
	for key in best:
		if _expectation_of(best[key]) == Expectation.STALE_EMPTY:
			result[key] = true
	return result


func snapshot_entries() -> Array:
	return entries()
