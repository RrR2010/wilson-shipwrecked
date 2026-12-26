class_name LocationMemory
extends RefCounted

## Where Wilson last saw things, and where he would look for them. A derivation over
## BeliefStore location claims: it owns no state and reads no World truth.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")

enum Status { UNKNOWN, KNOWN, MISSING }

## Places searched for one missing thing before the search is over.
const MAX_SEARCHED := 4
const MAX_SEARCH_PLACES := 8
## Containment steps followed from a remembered location to a place.
const MAX_PLACE_DEPTH := 8
## A believed capability that makes a thing worth looking into.
const CONTAINER_TAG := &"container"
const BELIEVED := 0.5
## GUARDS_AND_CALIBRATION.md §11.15: how sure he stays of where he saw a thing.
const HALF_AGE_SECONDS := 600.0
const FIRMNESS_FLOOR := 0.4

var _beliefs


func _init(belief_store) -> void:
	assert(belief_store != null, "LocationMemory requires BeliefStore")
	_beliefs = belief_store


func query_last_seen(subject) -> Dictionary:
	var entry = _beliefs.location_entry(subject)
	if entry == null:
		return {"status": Status.UNKNOWN, "location": null, "age": 0.0, "searched": []}
	return {
		"status": Status.MISSING if entry.missing else Status.KNOWN,
		"location": entry.proposition.claim.object,
		"age": entry.observed_age,
		"searched": entry.searched.duplicate(),
	}


## 1 for a thing in view, falling with the time since he saw it toward
## FIRMNESS_FLOOR: it weighs less, it is never forgotten by time.
func firmness(subject) -> float:
	var entry = _beliefs.location_entry(subject)
	if entry == null:
		return 1.0
	return FIRMNESS_FLOOR + (1.0 - FIRMNESS_FLOOR) * HALF_AGE_SECONDS / (HALF_AGE_SECONDS + entry.observed_age)


## KNOWN -> MISSING when the remembered location was covered and the subject was not
## perceived. Returns true only on that transition.
func mark_not_there(subject, coverage) -> bool:
	var entry = _beliefs.location_entry(subject)
	if entry == null or entry.missing or not coverage.contradicts(entry.proposition.claim, entry.point):
		return false
	entry.missing = true
	return true


## Applies what was looked at. Returns the subjects that became MISSING, in stable
## order. Looking around is not searching: only record_searched uses up a search.
func apply_coverages(coverages: Array) -> Array:
	var newly_missing: Array = []
	if coverages.is_empty():
		return newly_missing
	# Only a look at the remembered location can contradict it.
	var looks := {}
	for coverage in coverages:
		looks.get_or_add(coverage.scope.key(), []).append(coverage)
	for entry in _beliefs.location_entries():
		var claim = entry.proposition.claim
		if not entry.missing and looks.get(claim.object.key(), []).any(func(coverage): return coverage.contradicts(claim, entry.point)):
			entry.missing = true
			newly_missing.append(claim.subject)
	newly_missing.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	return newly_missing


## A searched place is no longer unknown. To be called when a search step ends, also
## when it could not look inside or could not arrive, so that every search ends.
func record_searched(subject, location) -> void:
	var entry = _beliefs.location_entry(subject)
	if entry == null or not entry.missing or entry.searched.size() >= MAX_SEARCHED:
		return
	if not entry.searched.has(location.sort_key()):
		entry.searched.append(location.sort_key())


## How many observations his quantity memory of the subject rests on.
func observation_count(subject) -> int:
	var count := 0
	for entry in _beliefs.entries():
		var claim = entry.proposition.claim
		if claim.kind == EpistemicClaim.Kind.QUANTITY and claim.subject.equals(subject):
			count += entry.evidence_count
	return count


## The place a remembered location is at, following remembered locations of
## containers and holders. Null when he does not know.
func believed_place(location):
	var current = location
	for _depth in range(MAX_PLACE_DEPTH):
		if current == null or current.kind == RuntimeWorldRef.Kind.PLACE:
			return current
		var entry = _beliefs.location_entry(current)
		current = null if entry == null else entry.proposition.claim.object
	return null


## Where to look, best first, without the last-seen location itself: around it,
## containers and then other things there, places where that kind was seen, and
## places tied to a suspected taker. Wilson's memory only.
func derive_search_places(subject, suspected_takers: Array = []) -> Array:
	var seen: Dictionary = query_last_seen(subject)
	var origin = seen["location"]
	var places: Array = []
	var taken := {subject.sort_key(): true}
	if origin != null:
		taken[origin.sort_key()] = true
		var around = believed_place(origin)
		if around != null:
			_add_places(places, taken, [around])
			var containers: Array = []
			var others: Array = []
			for entry in _beliefs.entries():
				var claim = entry.proposition.claim
				if claim.is_location() and not entry.missing and claim.object.equals(around):
					(containers if _has_tag(claim.subject, CONTAINER_TAG) else others).append(claim.subject)
			_add_places(places, taken, containers)
			_add_places(places, taken, others)
	_add_places(places, taken, _places_of_kind(subject))
	for taker in suspected_takers:
		var taker_location = query_last_seen(taker)["location"]
		_add_places(places, taken, [taker if taker_location == null else taker_location])
	return places.slice(0, MAX_SEARCH_PLACES)


## The next unsearched place for a missing thing, or null when the search is over.
func next_search_place(subject, suspected_takers: Array = []):
	var seen: Dictionary = query_last_seen(subject)
	if seen["status"] != Status.MISSING or seen["searched"].size() >= MAX_SEARCHED:
		return null
	for place in derive_search_places(subject, suspected_takers):
		if not seen["searched"].has(place.sort_key()):
			return place
	return null


func _add_places(places: Array, taken: Dictionary, found: Array) -> void:
	var ordered := found.duplicate()
	ordered.sort_custom(func(a, b): return a.sort_key() < b.sort_key())
	for place in ordered:
		# Wilson himself is not a place to search.
		if place.kind != RuntimeWorldRef.Kind.WILSON and not taken.has(place.sort_key()):
			taken[place.sort_key()] = true
			places.append(place)


## Same kind: he believes it has every tag he believes the subject has.
func _places_of_kind(subject) -> Array:
	var tags := {}
	for entry in _beliefs.entries():
		var claim = entry.proposition.claim
		if _is_tag(entry) and claim.subject.equals(subject):
			tags[claim.semantic_id.value] = true
	if tags.is_empty():
		return []
	var result: Array = []
	for entry in _beliefs.entries():
		var claim = entry.proposition.claim
		if claim.is_location() and not claim.subject.equals(subject) and not entry.missing:
			if tags.keys().all(func(tag): return _has_tag(claim.subject, tag)):
				result.append(claim.object)
	return result


func _has_tag(subject, tag: StringName) -> bool:
	var entry = _beliefs.get_entry(BeliefProposition.new(EpistemicClaim.property_claim(subject, DomainId.property(tag), true)))
	return entry != null and entry.confidence >= BELIEVED


func _is_tag(entry) -> bool:
	var claim = entry.proposition.claim
	return claim.kind == EpistemicClaim.Kind.PROPERTY and claim.value is bool and claim.value and entry.confidence >= BELIEVED
