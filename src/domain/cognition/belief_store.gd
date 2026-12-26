class_name BeliefStore
extends "res://src/domain/core/state_owner.gd"

const BeliefEntry = preload("res://src/domain/cognition/belief_entry.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const RefusalMemory = preload("res://src/domain/cognition/refusal_memory.gd")
const MutationResult = preload("res://src/domain/core/mutation_result.gd")

## Wilson cognition authority for proposition confidence.
## Secondary indexes/projections must be reconstructible from this store.

## Seconds without perceiving a subject after which a remembered "empty" quantity
## is no longer current: Wilson may go back to check it, once.
const EMPTY_STALE_SECONDS := 180.0

## Seconds after which a refused attempt no longer keeps him from trying again
## (GUARDS_AND_CALIBRATION.md §11.1).
const REFUSAL_STALE_SECONDS := 180.0

## Bound on subjects with a remembered location (GUARDS_AND_CALIBRATION.md §11.1).
const MAX_REMEMBERED_LOCATIONS := 64

## The property a place he has been to holds; it ages like a remembered location.
const VISITED_PROPERTY: StringName = &"visited"

## Wilson's expectation for a subject's quantity, derived only from his own beliefs.
enum Expectation { STOCKED_OR_UNKNOWN, EMPTY, STALE_EMPTY }

var _entries: Dictionary = {}
## Reconstructible from _entries, never authority. Only _admit() and _forget()
## change the set of propositions, and they keep these in step.
## Every entry in key order.
var _ordered := Ordered.new()
## subject key -> Ordered, of the entries whose claim has that subject
var _by_subject: Dictionary = {}
## subject key -> its location entries in the order they were admitted
var _locations: Dictionary = {}
## key -> every location entry, in the order they were admitted
var _all_locations: Dictionary = {}
## subject key -> changes to the propositions and confidence held about it. Not
## saved: it only tells a cache of this run that it is stale.
var _revisions: Dictionary = {}
var _revision := 0
## [revision, value] of the last projection() built; reconstructible.
var _projected: Array = []
## Keys of the refused attempts held.
var _refusals: Dictionary = {}
## property name -> true: states that no look shows. What he found out about one is
## let go like a refusal, for nothing but trying would ever tell him otherwise.
## From the content, given by whoever composes the run.
var unseen_states: Dictionary = {}


class Ordered:
	extends RefCounted
	var keys: Array[String] = []
	var entries: Array = []

	func add(key: String, entry) -> void:
		var index := keys.bsearch(key)
		keys.insert(index, key)
		entries.insert(index, entry)

	func remove(key: String) -> void:
		var index := keys.bsearch(key)
		keys.remove_at(index)
		entries.remove_at(index)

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
			_forget(previous.proposition.key())
	var claim = evidence.proposition.claim
	if evidence.supports and claim.exclusive:
		for other in entries_about(claim.subject):
			var held = other.proposition.claim
			if other != entry and held.kind == claim.kind and held.semantic_id.equals(claim.semantic_id):
				_forget(other.proposition.key())
				_reconsider_refusals(claim)
	if entry == null:
		entry = BeliefEntry.new(evidence.proposition)
		_admit(key, entry)
	entry.apply_evidence(evidence)
	_changed(evidence.proposition.claim.subject.key())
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
	searched: Array = [],
	point = null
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
	entry.observed_age = observed_age if is_location or _is_visit(proposition.claim) or _is_refusal(proposition.claim) else minf(observed_age, EMPTY_STALE_SECONDS)
	entry.missing = missing
	entry.searched.assign(searched)
	entry.point = point
	_admit(key, entry)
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
		if claim != null and (_is_refusal(claim) or _is_unseen_state(claim)):
			entry.observed_age += elapsed
			if entry.observed_age >= REFUSAL_STALE_SECONDS:
				_forget(entry.proposition.key())
			continue
		if claim == null or not (claim.kind == EpistemicClaim.Kind.QUANTITY or claim.is_location() or _is_visit(claim)):
			continue
		if in_view_keys.has(claim.subject.key()):
			entry.observed_age = 0.0
		elif claim.is_location() or _is_visit(claim):
			entry.observed_age += elapsed
		else:
			entry.observed_age = minf(entry.observed_age + elapsed, EMPTY_STALE_SECONDS)
	for key in _stale_subject_keys():
		if not stale_before.has(key):
			return true
	return false

## Whether the claim says he has been somewhere.
static func _is_visit(claim) -> bool:
	return claim.kind == EpistemicClaim.Kind.PROPERTY and claim.semantic_id.value == VISITED_PROPERTY


func _is_unseen_state(claim) -> bool:
	return claim.kind == EpistemicClaim.Kind.PROPERTY and unseen_states.has(claim.semantic_id.value)


## A thing is no longer as it was when an act was refused on it.
func _reconsider_refusals(changed) -> void:
	if _is_refusal(changed):
		return
	for key in _refusals.keys():
		if RefusalMemory.is_about(_entries[key].proposition.claim, changed.subject):
			_forget(key)


static func _is_refusal(claim) -> bool:
	return claim.kind == EpistemicClaim.Kind.PROPERTY and String(claim.semantic_id.value).begins_with(BelievedWorld.REFUSAL_PREFIX)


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
	var held: Array = _locations.get(subject.key(), [])
	return null if held.is_empty() else held[0]

## Every current location claim entry, unordered.
func location_entries() -> Array:
	return _all_locations.values()

func get_entry(proposition):
	assert(proposition != null, "get_entry requires proposition")
	return _entries.get(proposition.key())

func entries() -> Array:
	return _ordered.entries.duplicate()

## The entries whose claim has this subject, in the order of entries().
func entries_about(subject) -> Array:
	assert(subject != null, "entries_about requires subject")
	var held: Ordered = _by_subject.get(subject.key())
	return [] if held == null else held.entries.duplicate()

func entry_count() -> int:
	return _entries.size()


## What `build` (given this store) makes of the propositions and their confidence,
## built again only after one of them changes. It must read nothing else that can
## change, and the result must not be modified.
func projection(build: Callable):
	if _projected.is_empty() or _projected[0] != _revision:
		_projected = [_revision, build.call(self)]
	return _projected[1]


## Changes to what is held about this subject; 0 for none.
func revision_of(subject_key: StringName) -> int:
	return _revisions.get(subject_key, 0)


func _changed(subject_key: StringName) -> void:
	_revision += 1
	_revisions[subject_key] = int(_revisions.get(subject_key, 0)) + 1


## Oldest unprotected first; protected ones only when nothing else is left.
func _trim_locations(protected_keys: Dictionary) -> void:
	var locations: Array = location_entries()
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
		_forget(entry.proposition.key())


func _admit(key: StringName, entry) -> void:
	_entries[key] = entry
	var subject_key: StringName = entry.proposition.claim.subject.key()
	_changed(subject_key)
	_ordered.add(String(key), entry)
	if _is_refusal(entry.proposition.claim):
		_refusals[key] = true
	if not _by_subject.has(subject_key):
		_by_subject[subject_key] = Ordered.new()
	_by_subject[subject_key].add(String(key), entry)
	if entry.proposition.claim.is_location():
		_locations.get_or_add(subject_key, []).append(entry)
		_all_locations[key] = entry


func _forget(key: StringName) -> void:
	var entry = _entries[key]
	var subject_key: StringName = entry.proposition.claim.subject.key()
	_entries.erase(key)
	_refusals.erase(key)
	_changed(subject_key)
	_ordered.remove(String(key))
	_by_subject[subject_key].remove(String(key))
	if entry.proposition.claim.is_location():
		_locations[subject_key].erase(entry)
		_all_locations.erase(key)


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
