class_name ReliefKnowledgeRevision
extends RefCounted

## How a try of his own bears on what Wilson knew in general: felt relief supports
## it, and feeling nothing counts against it, more sharply (GUARDS_AND_CALIBRATION.md
## §11.4). A try made while the need did not press says nothing either way. Reads
## only his beliefs and his own needs.

const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")

const SUPPORT_STRENGTH := 0.25
const CONTRADICTION_STRENGTH := 0.5


## `relief` maps need id to the drop felt from this act; `observed` is his own act
## as perceived, and `believed` what he perceives about its participants.
func derive(beliefs, believed, action_name: StringName, observed, relief: Dictionary, drives) -> Array:
	var result: Array = []
	for entry in beliefs.entries():
		var claim = entry.proposition.claim
		if claim.kind != EpistemicClaim.Kind.RELIEF or claim.subject.value != action_name:
			continue
		if claim.object != null:
			var subject = observed.perceived_bindings.get(claim.role_name)
			if subject == null or believed.property_value(subject, claim.object.value) != true:
				continue
		var need_id: StringName = claim.semantic_id.value
		if not drives.has_need(need_id):
			continue
		var felt: bool = relief.has(need_id)
		# How strong the need was when he tried, before any relief.
		if drives.value(need_id) + float(relief.get(need_id, 0.0)) <= DriveState.PRESSING_EXIT:
			continue
		result.append(BeliefEvidence.new(
			entry.proposition, felt, SUPPORT_STRENGTH if felt else CONTRADICTION_STRENGTH,
			observed.execution_id, &"felt"
		))
	return result
