class_name BeliefBootstrapSeed
extends RefCounted

var proposition
## Where a remembered location was seen (Vector2), or null.
var point = null
var confidence: float
var evidence_count: int
var last_source_execution_id: StringName
var last_modality: StringName
var observed_age: float
var missing: bool
var searched: Array


func _init(
	p_proposition,
	p_confidence: float,
	p_evidence_count: int,
	p_last_source_execution_id: StringName = &"",
	p_last_modality: StringName = &"",
	p_observed_age: float = 0.0,
	p_missing: bool = false,
	p_searched: Array = []
) -> void:
	assert(p_proposition != null, "BeliefBootstrapSeed requires proposition")
	assert(p_confidence >= 0.0 and p_confidence <= 1.0, "BeliefBootstrapSeed confidence must be within [0,1]")
	assert(p_evidence_count >= 0, "BeliefBootstrapSeed evidence_count must be >= 0")
	proposition = p_proposition
	confidence = p_confidence
	evidence_count = p_evidence_count
	last_source_execution_id = p_last_source_execution_id
	last_modality = p_last_modality
	assert(is_finite(p_observed_age) and p_observed_age >= 0.0, "BeliefBootstrapSeed observed_age must be finite and >= 0")
	observed_age = p_observed_age
	missing = p_missing
	searched = p_searched.duplicate()
