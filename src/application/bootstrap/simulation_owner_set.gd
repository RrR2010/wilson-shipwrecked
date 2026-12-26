class_name SimulationOwnerSet
extends RefCounted

## Non-authoritative carrier for the normal owner instances produced by bootstrap.
## It owns no gameplay truth; each contained store remains its own authority.

var entities
var relations
var wilson_world_state
var beliefs
var current_intention
var wilson_body_state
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
var run_random
## Null when no profile was chosen.
var traits
var experience
var emotions
## SuspicionStore.
var suspicions
## ProjectIdeaStore.
var project_ideas
## StimulusStore.
var stimuli
## HappeningStore.
var happenings
## AttentionStore.
var attention

func _init(
	p_entities,
	p_relations,
	p_wilson_world_state,
	p_beliefs,
	p_current_intention,
	p_wilson_body_state,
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
	p_run_random = null,
	p_traits = null,
	p_experience = null,
	p_emotions = null
) -> void:
	entities = p_entities
	relations = p_relations
	wilson_world_state = p_wilson_world_state
	beliefs = p_beliefs
	current_intention = p_current_intention
	wilson_body_state = p_wilson_body_state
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
	run_random = p_run_random
	traits = p_traits
	experience = p_experience
	emotions = p_emotions
