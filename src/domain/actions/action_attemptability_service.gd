class_name ActionAttemptabilityService
extends RefCounted

const ActionAttemptabilityResult = preload("res://src/domain/actions/action_attemptability_result.gd")

var _predicate_evaluator


func _init(predicate_evaluator) -> void:
	assert(predicate_evaluator != null, "ActionAttemptabilityService requires predicate evaluator")
	_predicate_evaluator = predicate_evaluator


func query(action_definition, bindings):
	assert(action_definition != null, "query requires ActionDefinition")
	assert(bindings != null, "query requires RoleBinding")

	for role_name in action_definition.roles:
		if not bindings.has(role_name):
			return ActionAttemptabilityResult.rejected(
				&"missing_role",
				["Missing required role: %s" % String(role_name)]
			)

	if _predicate_evaluator.has_method("has_ended"):
		for role_name in bindings.role_names():
			if _predicate_evaluator.has_ended(bindings.get_subject(role_name)):
				return ActionAttemptabilityResult.rejected(&"participant_gone", ["Participant no longer exists: %s" % String(role_name)])

	# Nothing another actor holds can be used.
	if bindings.has(&"actor") and _predicate_evaluator.has_method("held_by_other"):
		for role_name in bindings.role_names():
			if role_name != &"actor" and _predicate_evaluator.held_by_other(bindings.get_subject(role_name), bindings.get_subject(&"actor")):
				return ActionAttemptabilityResult.rejected(&"held_by_another", ["Another actor holds: %s" % String(role_name)])

	# Only an act at range reaches into another region.
	if not action_definition.at_range and bindings.has(&"actor") and _predicate_evaluator.has_method("elsewhere"):
		for role_name in bindings.role_names():
			if role_name != &"actor" and _predicate_evaluator.elsewhere(bindings.get_subject(role_name), bindings.get_subject(&"actor")):
				return ActionAttemptabilityResult.rejected(&"not_here", ["Not in the actor's place: %s" % String(role_name)])

	if not action_definition.at_range and _predicate_evaluator.has_method("out_of_reach"):
		for role_name in bindings.role_names():
			if _predicate_evaluator.out_of_reach(bindings.get_subject(role_name)):
				return ActionAttemptabilityResult.rejected(&"out_of_reach", ["Too high to touch: %s" % String(role_name)])

	var evaluation = _predicate_evaluator.evaluate(action_definition.requirements, bindings)
	if not evaluation.passed:
		return ActionAttemptabilityResult.rejected(&"requirements_failed", evaluation.diagnostics)
	return ActionAttemptabilityResult.allowed(evaluation.diagnostics)
