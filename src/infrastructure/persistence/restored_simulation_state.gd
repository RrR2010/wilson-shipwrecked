class_name RestoredSimulationState
extends RefCounted

## Explicit result of persistence restoration. Reconstructible projections are
## included for immediate query use but remain non-authoritative.

var entities
var relations
var wilson_world_state
var wilson_body
var beliefs
var current_intention
var drives
var projects
var associations
var habits
var episodes
var presence
var environment
var dynamic_processes
var actors
var actor_relationships
var epistemic_projection
var run_random
## Null when no profile was chosen.
var traits
var experience
var emotions
var suspicions
var project_ideas


func _init(
	p_entities,
	p_relations,
	p_wilson_world_state,
	p_wilson_body,
	p_beliefs,
	p_current_intention,
	p_drives,
	p_projects,
	p_associations,
	p_habits,
	p_episodes,
	p_presence,
	p_environment,
	p_dynamic_processes,
	p_actors,
	p_actor_relationships,
	p_epistemic_projection,
	p_run_random = null,
	p_traits = null,
	p_experience = null,
	p_emotions = null
) -> void:
	entities = p_entities
	relations = p_relations
	wilson_world_state = p_wilson_world_state
	wilson_body = p_wilson_body
	beliefs = p_beliefs
	current_intention = p_current_intention
	drives = p_drives
	projects = p_projects
	associations = p_associations
	habits = p_habits
	episodes = p_episodes
	presence = p_presence
	environment = p_environment
	dynamic_processes = p_dynamic_processes
	actors = p_actors
	actor_relationships = p_actor_relationships
	epistemic_projection = p_epistemic_projection
	run_random = p_run_random
	traits = p_traits
	experience = p_experience
	emotions = p_emotions
