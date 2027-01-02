class_name ActionDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

## Immutable authored semantics for a reusable action verb.

const GROUPS: Array[StringName] = [&"senses", &"hit", &"handle", &"posture", &"voice", &"making", &"none"]

enum InterruptionClass {
	PRE_COMMIT_ONLY,
	NEVER,
	ANYTIME,
}

var id
var roles: Array[StringName] = []
var requirements
var interruption_class: int
## Done for its own sake: a whim until he has tried it with that kind of thing.
var expressive: bool
## Readable pose presentation shows; required when expressive.
var pose: StringName
## Emotion responses this act can answer.
var responses: Array[StringName] = []
## Done from where he is: no walking to the participants first.
var at_range: bool
## Causes with no body this act is aimed at. It takes no target and exists only
## while an emotion about one of them calls for it.
var bodiless_causes: Array[StringName] = []
## Done to make room for something else, never chosen for itself nor learned from.
var aside := false
## Just looking at the world: offered by LeisureCandidateSource alone.
var leisure := false
## An act done at range is done from this near, in metres; 0 from wherever he is.
var reads_from := 0.0
## What a place must overlook for it to be done there; empty for anywhere.
var overlooks: StringName = &""
## He first puts down whatever the act has no use for.
var empty_handed := false
## What it takes to look made for this act, on top of being possible; null when whatever
## it can be done to is. Done to anything else it is an odd act, for the fun of it.
var looks_fit = null
## What it must be done to for it to answer a wrong, beside `responses`; null for nothing.
## Only the backward planner reads it.
var confronts = null
## What it is wasted on as an answer to a wrong, like words on a thing; null for nothing.
## Only the backward planner reads it.
var wasted_on = null
## Rough enough to open what is shut. Only the backward planner reads it.
var forces := false
## Its branch in the tree of acts, for whoever lists them.
var group: StringName = &""
## It rightly does nothing to anyone.
var quiet := false
## He is asleep while he does it.
var asleep := false
## Daylight phase -> how much more or less it answers a need then; 1 where unsaid.
var daylight: Dictionary = {}


func _init(
	p_id,
	p_roles: Array[StringName],
	p_requirements,
	p_interruption_class: int = InterruptionClass.PRE_COMMIT_ONLY,
	p_expressive: bool = false,
	p_pose: StringName = &"",
	p_responses: Array[StringName] = [],
	p_at_range: bool = false,
	p_bodiless_causes: Array[StringName] = []
) -> void:
	assert(p_id != null, "ActionDefinition requires ActionId")
	p_id.assert_kind(DomainId.Kind.ACTION)
	assert(p_requirements != null, "ActionDefinition requires RequirementPredicate")
	assert(p_interruption_class >= 0 and p_interruption_class < InterruptionClass.size(), "Invalid action interruption class")
	assert(not p_expressive or p_pose != &"", "An expressive action requires a pose")
	var seen: Dictionary = {}
	for role_name in p_roles:
		assert(role_name != &"", "ActionDefinition role cannot be empty")
		assert(not seen.has(role_name), "ActionDefinition roles must be unique")
		seen[role_name] = true
		roles.append(role_name)
	roles.sort_custom(func(a, b): return String(a) < String(b))
	id = p_id
	requirements = p_requirements
	interruption_class = p_interruption_class
	expressive = p_expressive
	pose = p_pose
	responses = p_responses.duplicate()
	at_range = p_at_range
	bodiless_causes = p_bodiless_causes.duplicate()


func stable_key() -> String:
	return id.sort_key()
