class_name ProjectUnlock
extends RefCounted

## Which projects Wilson can think of from need (DOMAIN_OPERATIONS.md §14). Derived
## from his ledger and his needs each time; nothing is stored and the World is not
## read.

const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")


## The definitions that serve a need he has felt and whose every required
## interaction he knows, in the given order.
static func unlocked(definitions: Array, ledger, drives) -> Array:
	return definitions.filter(func(definition):
		return definition.serves != &"" and drives.has_felt(definition.serves) \
			and definition.requires_known.all(func(required): return knows(ledger, required["action"], required["event"])))


## He did it and saw it work, or he counts on the act from what he started with.
static func knows(ledger, action: StringName, event: StringName) -> bool:
	if ledger.entries().any(func(entry): return entry.action == action and entry.outcomes.has(event)):
		return true
	return ledger.hunches().any(func(line):
		return line.action == action and line.effect != ExperienceLedger.HURTS \
			and line.weights.values().any(func(weight): return weight >= DecisionRules.FAMILIAR_HUNCH))
