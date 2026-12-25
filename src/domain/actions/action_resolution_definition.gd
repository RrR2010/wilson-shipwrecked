class_name ActionResolutionDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")
const ActionOutcomeDefinition = preload("res://src/domain/actions/action_outcome_definition.gd")

## Deterministic authored resolution envelope for one action form.
## `definition_id` is stable content identity used by reconstruction; it is not
## runtime execution identity. `commit_fraction` marks the irreversible physical
## checkpoint. `outcomes` is the ordered list chosen at commit; the last one always
## applies. `effects` and `event_type` are that fallback's.

var definition_id: StringName
var action_id
var duration: float
var commit_fraction: float
var effects: Array
var event_type
var outcomes: Array
## AssemblySlotId when the loader generated this from an assembly's install act, else
## null. A generated act is offered for its site, never as a free experiment.
var installs_slot = null


func _init(
	p_action_id,
	p_duration: float,
	p_commit_fraction: float,
	p_effects: Array,
	p_event_type,
	p_definition_id: StringName = &""
) -> void:
	assert(p_action_id != null, "ActionResolutionDefinition requires ActionId")
	assert(p_duration > 0.0, "ActionResolutionDefinition duration must be > 0")
	assert(p_commit_fraction >= 0.0 and p_commit_fraction <= 1.0, "commit_fraction must be within [0,1]")
	assert(p_event_type != null, "ActionResolutionDefinition requires EventDefinitionId")
	assert(p_event_type is Object and p_event_type.has_method("assert_kind"), "event_type must be EventDefinitionId")
	p_event_type.assert_kind(DomainId.Kind.EVENT_DEFINITION)
	action_id = p_action_id
	duration = p_duration
	commit_fraction = p_commit_fraction
	effects = p_effects.duplicate()
	event_type = p_event_type
	definition_id = p_definition_id
	if definition_id == &"":
		definition_id = StringName("%s_default" % String(action_id.value))
	outcomes = [ActionOutcomeDefinition.new(&"default", effects, event_type)]


## A resolution with several possible results, decided at commit.
static func with_outcomes(
	p_action_id,
	p_duration: float,
	p_commit_fraction: float,
	p_outcomes: Array,
	p_definition_id: StringName = &""
):
	assert(not p_outcomes.is_empty(), "Outcome list cannot be empty")
	for index in range(p_outcomes.size()):
		assert(p_outcomes[index].is_fallback() == (index == p_outcomes.size() - 1), "Exactly the last outcome is the fallback")
	var fallback = p_outcomes.back()
	var definition = new(p_action_id, p_duration, p_commit_fraction, fallback.effects, fallback.event_type, p_definition_id)
	definition.outcomes = p_outcomes.duplicate()
	return definition


func stable_key() -> String:
	return String(definition_id)
