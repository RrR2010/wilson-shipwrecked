class_name SimulationBootstrapDefinition
extends RefCounted

var wilson_place_id
## Vector2, or null where content gives no points.
var wilson_point = null
var entity_seeds: Array
var relation_seeds: Array
var belief_seeds: Array
var intention_seed
## AgendaWant list, oldest first; only a restored run has any.
var want_seeds: Array = []
## Pursuit, or null; only a restored run has one.
var pursuit = null
## EmotionState list; only a restored run has any.
## [goal id, the thing he saw that may bring it to mind]
var dream_seeds: Array = []
var emotion_seeds: Array = []
var wilson_body_vitality: float
var drive_values: Dictionary
## Needs that have pressed Wilson before; current values above the threshold add to them.
var felt_needs: Array = []
## Restored sitting for one need: {need, acts}; empty for a new run.
var relief_under_way: Dictionary = {}
var project_seeds: Array
var association_seeds: Array
var habit_seeds: Array
var episode_seeds: Array
var presence_seed
var environment_weather: StringName
var environment_daylight_phase: StringName
## Restored seconds lived.
var environment_day_elapsed := 0.0
var dynamic_process_seeds: Array
var actor_state_seeds: Array
var actor_relationship_seeds: Array
var environment_weather_elapsed: float
var environment_weather_planned_duration: float
var environment_weather_transition_index: int
## TraitProfile of the chosen Wilson profile; null when none was chosen.
var traits
## ExperienceLedger record; empty for a run that has attempted nothing.
var experience: Dictionary
## What Wilson believes a new run begins with: {action, need, confidence,
## expected_relief, role, capability}. A restored run has it in `experience`.
var knowledge: Array = []
## What the chosen profile is born believing, beside the scenario's.
var profile_knowledge: Array = []
## What the chosen profile is born remembering; only a new run has any.
var profile_memories: Array = []
## Restored EpisodeStore.saved_mind(); empty for a new run.
var episode_mind: Dictionary = {}
## Restored project ideas: {wait, ideas: ProjectIdeaStore.Idea}.
var project_ideas: Dictionary = {}
## Restored waits of works: {site, wait}.
var site_waits: Array = []
## Restored hunches: {formed, entries: SuspicionStore.Entry, actors: {actor, takes}}.
var suspicions: Dictionary = {}
## Restored StimulusStore.snapshot_entries(); empty for a new run.
var stimuli: Dictionary = {}
## Restored HappeningStore and AttentionStore entries; empty for a new run.
var happenings: Array = []
var attention: Dictionary = {}

func _init(
	p_wilson_place_id,
	p_entity_seeds: Array = [],
	p_relation_seeds: Array = [],
	p_belief_seeds: Array = [],
	p_intention_seed = null,
	p_wilson_body_vitality: float = 1.0,
	p_drive_values: Dictionary = {},
	p_project_seeds: Array = [],
	p_association_seeds: Array = [],
	p_habit_seeds: Array = [],
	p_episode_seeds: Array = [],
	p_presence_seed = null,
	p_environment_weather: StringName = &"clear",
	p_environment_daylight_phase: StringName = &"day",
	p_dynamic_process_seeds: Array = [],
	p_actor_state_seeds: Array = [],
	p_actor_relationship_seeds: Array = [],
	p_environment_weather_elapsed: float = 0.0,
	p_environment_weather_planned_duration: float = 0.0,
	p_environment_weather_transition_index: int = 0,
	p_traits = null,
	p_experience: Dictionary = {}
) -> void:
	wilson_place_id = p_wilson_place_id
	entity_seeds = p_entity_seeds.duplicate()
	relation_seeds = p_relation_seeds.duplicate()
	belief_seeds = p_belief_seeds.duplicate()
	intention_seed = p_intention_seed
	wilson_body_vitality = p_wilson_body_vitality
	drive_values = p_drive_values.duplicate(true)
	project_seeds = p_project_seeds.duplicate()
	association_seeds = p_association_seeds.duplicate()
	habit_seeds = p_habit_seeds.duplicate()
	episode_seeds = p_episode_seeds.duplicate()
	presence_seed = p_presence_seed
	environment_weather = p_environment_weather
	environment_daylight_phase = p_environment_daylight_phase
	dynamic_process_seeds = p_dynamic_process_seeds.duplicate()
	actor_state_seeds = p_actor_state_seeds.duplicate()
	actor_relationship_seeds = p_actor_relationship_seeds.duplicate()
	environment_weather_elapsed = p_environment_weather_elapsed
	environment_weather_planned_duration = p_environment_weather_planned_duration
	environment_weather_transition_index = p_environment_weather_transition_index
	traits = p_traits
	experience = p_experience.duplicate(true)
	validate()


## The bounds a definition filled field by field must still meet.
func validate() -> void:
	assert(wilson_place_id != null, "SimulationBootstrapDefinition requires Wilson place id")
	assert(is_finite(wilson_body_vitality) and wilson_body_vitality >= 0.0 and wilson_body_vitality <= 1.0, "Wilson body vitality must be within [0,1]")
	assert(environment_weather != &"", "SimulationBootstrapDefinition requires environment weather")
	assert(environment_daylight_phase != &"", "SimulationBootstrapDefinition requires daylight phase")
	assert(is_finite(environment_weather_elapsed) and environment_weather_elapsed >= 0.0, "Environment weather elapsed must be finite and non-negative")
	assert(is_finite(environment_weather_planned_duration) and environment_weather_planned_duration >= 0.0, "Environment weather planned duration must be finite and non-negative")
	assert(environment_weather_planned_duration <= 0.0 or environment_weather_elapsed <= environment_weather_planned_duration, "Environment weather elapsed cannot exceed planned duration")
	assert(environment_weather_transition_index >= 0, "Environment weather transition index must be non-negative")
