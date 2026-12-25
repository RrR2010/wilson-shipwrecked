class_name ObservationCoverage
extends RefCounted

## How well one location was looked at (DOMAIN_EPISTEMIC_INVESTIGATION.md §3).
## Derived from what Wilson can access right now; never persisted. Only HIGH or
## better coverage may contradict a remembered location.

enum CoverageClass { LOW, MEDIUM, HIGH, EXHAUSTIVE_FOR_QUERY }

## The looked-at location: a place, a container, a holder or a host.
var scope
## Location relation types the look covers, e.g. only `inside` for an open container.
var relation_types: Array[StringName] = []
var modality: StringName
var coverage_class: int
## `subject.key()` of everything perceived while looking.
var perceived: Dictionary
## Where the look was from and how far it reached; null when place is all there is.
var from = null
var reach := 0.0


func _init(p_scope, p_relation_types: Array, p_modality: StringName, p_coverage_class: int, p_perceived: Dictionary = {}) -> void:
	assert(p_scope != null, "ObservationCoverage requires a scope")
	assert(p_coverage_class >= 0 and p_coverage_class < CoverageClass.size(), "Unknown coverage class")
	assert(p_modality != &"", "ObservationCoverage requires a modality")
	scope = p_scope
	relation_types.assign(p_relation_types)
	modality = p_modality
	coverage_class = p_coverage_class
	perceived = p_perceived.duplicate()


## True when this look was good enough to say the claim's subject is not there.
func contradicts(claim, point = null) -> bool:
	return (
		coverage_class >= CoverageClass.HIGH
		and claim.object.equals(scope)
		and relation_types.has(claim.semantic_id.value)
		and not perceived.has(claim.subject.key())
		and (from == null or point == null or from.distance_to(point) <= reach)
	)
