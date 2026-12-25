class_name SearchCandidateSource
extends RefCounted

## "Search this place for X": one candidate per missing thing he wants, for the next
## unsearched place from his memory. Its worth is what he wants the thing for plus
## curiosity about what is still unsearched, minus effort; both fall with every place
## searched, so a search ends by itself.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")

const INTENTION: StringName = &"search_place"

var _memory


func _init(location_memory) -> void:
	assert(location_memory != null, "SearchCandidateSource requires LocationMemory")
	_memory = location_memory


## Called when a committed search step ends, arrived or not. Other intentions are
## ignored.
func record_outcome(intention_id, bindings) -> void:
	if intention_id.value == INTENTION:
		_memory.record_searched(bindings.get_subject(&"target"), bindings.get_subject(&"place"))


## `wants`: {"subject": ref, "reasons": Array[WorthReason], "suspects": Array} where
## the reasons say why he wants it (a need or liking) and suspects are whoever he
## already thinks may have taken it. `distance_to` maps a place ref to its believed
## distance.
func generate(wants: Array, curiosity: float, distance_to: Callable, tiredness: float = 0.0, full_distance: float = Rules.EFFORT_FULL_DISTANCE) -> Array:
	var result: Array = []
	for want in wants:
		var subject = want["subject"]
		var place = _memory.next_search_place(subject, want.get("suspects", []))
		if place == null:
			continue
		var searched: int = _memory.query_last_seen(subject)["searched"].size()
		var unsearched := 1.0 - float(searched) / LocationMemory.MAX_SEARCHED
		var reasons: Array = []
		for reason in want["reasons"]:
			reasons.append(WorthReason.new(reason.term, reason.value * unsearched, reason.source, reason.key, reason.detail))
		reasons.append(WorthReason.new(
			Rules.Term.CURIOSITY, Rules.curiosity_value(curiosity, unsearched), &"search", subject.key(), {"searched": searched}
		))
		var where = _memory.believed_place(place)
		var distance: float = INF if where == null else float(distance_to.call(where))
		reasons.append(WorthReason.new(Rules.Term.EFFORT, Rules.effort_value(distance, 0, tiredness, full_distance), &"distance", &"search"))
		var bindings = RoleBinding.new()
		bindings.bind(&"target", subject)
		bindings.bind(&"place", place)
		var candidate = WorthCandidate.new(
			DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, INTENTION), bindings, Rules.Rung.ROUTINE, reasons,
			StringName("find:%s" % subject.sort_key())
		)
		candidate.steps = [ActivityStep.move(&"place")]
		result.append(candidate)
	result.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	return result
