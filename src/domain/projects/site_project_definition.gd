class_name SiteProjectDefinition
extends "res://src/domain/content/content_definition.gd"

## Authored project (docs/design-reviews/2026-12-24-project-system.md §2): a site to
## build, stage by stage, and what Wilson must know before he can think of it. The
## older ProjectDefinition serves the calibration scene only.

const DomainId = preload("res://src/domain/core/domain_id.gd")

const OUTCOME_UTILITY: StringName = &"utility"
const OUTCOME_COMFORT: StringName = &"comfort"
const OUTCOME_BELIEF: StringName = &"belief"
const OUTCOMES: Array[StringName] = [OUTCOME_UTILITY, OUTCOME_COMFORT, OUTCOME_BELIEF]

var id
var outcome: StringName
## Need it answers, or &"": such a project never unlocks by need.
var serves: StringName
## AssemblyDefinitionId of the site.
var assembly_id
## {action, event}: the interaction is known once that action raised that event.
var requires_known: Array
## Arrays of AssemblySlotId, in build order.
var stages: Array


func _init(p_id, p_outcome: StringName, p_serves: StringName, p_assembly_id, p_requires_known: Array, p_stages: Array) -> void:
	assert(p_id != null and p_assembly_id != null, "SiteProjectDefinition requires id and assembly")
	p_id.assert_kind(DomainId.Kind.PROJECT_DEFINITION)
	p_assembly_id.assert_kind(DomainId.Kind.ASSEMBLY_DEFINITION)
	assert(OUTCOMES.has(p_outcome), "SiteProjectDefinition requires a known outcome")
	assert(not p_requires_known.is_empty() and not p_stages.is_empty(), "SiteProjectDefinition requires interactions and stages")
	id = p_id
	outcome = p_outcome
	serves = p_serves
	assembly_id = p_assembly_id
	requires_known = p_requires_known.duplicate(true)
	stages = p_stages.duplicate(true)


func stable_key() -> String:
	return id.sort_key()
