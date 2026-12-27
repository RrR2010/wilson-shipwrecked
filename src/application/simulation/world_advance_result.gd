class_name WorldAdvanceResult
extends RefCounted

const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")

## Explicit result from authoritative world/process progression.
## Events here are already committed facts and may enter perception immediately.
## change_set carries committed World changes requiring derived-state invalidation.

var events: Array
var diagnostics: Array[String]
var change_set
## Whole units regrown this advance; observation-only, not gameplay state.
var regrown_units: int = 0
## occurrence id -> vitality that event took from Wilson (PhysicalConsequenceResolution).
var felt_harm: Dictionary = {}
## What his own act did to his body by the rules: {effect, amount, need, rule, source}.
var body_effects: Array = []


func _init(
	p_events: Array = [],
	p_diagnostics: Array[String] = [],
	p_change_set = null
) -> void:
	events = p_events.duplicate()
	diagnostics = p_diagnostics.duplicate()
	change_set = p_change_set if p_change_set != null else SemanticChangeSet.new()
