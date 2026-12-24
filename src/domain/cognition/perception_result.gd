class_name PerceptionResult
extends RefCounted

var observed_events: Array
var evidence: Array
var diagnostics: Array[String]
## ObservationCoverage records: what was looked at closely enough to notice absence.
var coverage: Array


func _init(p_observed_events: Array = [], p_evidence: Array = [], p_diagnostics: Array[String] = [], p_coverage: Array = []) -> void:
	observed_events = p_observed_events.duplicate()
	evidence = p_evidence.duplicate()
	diagnostics = p_diagnostics.duplicate()
	coverage = p_coverage.duplicate()
