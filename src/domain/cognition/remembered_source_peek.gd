class_name RememberedSourcePeek
extends RefCounted

## The lazy peek (#111): a remembered-empty source that is clearly nearer than any
## stocked one is sometimes checked first, more often when tired. Distances come from
## remembered locations only. One keyed roll per observation of the source, so it is
## never re-rolled step by step.

const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")

const CLEARLY_NEARER_RATIO := 0.5
const RESTED_CHANCE := 0.15
const TIRED_CHANCE := 0.5

var _memory
var _run_random
var _drives
var _distance_to: Callable


func _init(location_memory, run_random, drive_state, distance_to: Callable) -> void:
	assert(location_memory != null and run_random != null and drive_state != null, "RememberedSourcePeek requires memory, randomness and drives")
	_memory = location_memory
	_run_random = run_random
	_drives = drive_state
	_distance_to = distance_to


## The stale source to check first, or null.
func choose(stale: Array, stocked: Array):
	var limit := INF
	for subject in stocked:
		limit = minf(limit, _believed_distance(subject))
	if not is_finite(limit):
		return null
	limit *= CLEARLY_NEARER_RATIO
	var chance := lerpf(RESTED_CHANCE, TIRED_CHANCE, clampf(_drives.urgency(DriveState.ENERGY), 0.0, 1.0))
	for subject in stale:
		var distance := _believed_distance(subject)
		if not is_finite(distance) or distance > limit:
			continue
		var age_key: int = _memory.observation_count(subject)
		if RunRandomState.keyed_unit(_run_random.run_seed, 0, "peek|%s|%d" % [subject.sort_key(), age_key]) < chance:
			return subject
	return null


func _believed_distance(subject) -> float:
	var seen: Dictionary = _memory.query_last_seen(subject)
	if seen["status"] != LocationMemory.Status.KNOWN:
		return INF
	var place = _memory.believed_place(seen["location"])
	return INF if place == null else float(_distance_to.call(place))
