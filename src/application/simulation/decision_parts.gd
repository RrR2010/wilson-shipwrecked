class_name DecisionParts
extends RefCounted

## The deciding side of the composition: the candidate sources over what one
## Wilson holds, and the router that weighs what they offer. The headless hosts
## and the decision map build them here, so both ask the same sources.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")
const ProjectIdeaService = preload("res://src/domain/projects/project_idea_service.gd")
const SiteProjectCandidateSource = preload("res://src/domain/projects/site_project_candidate_source.gd")
const DecisionCoreRouter = preload("res://src/application/simulation/decision_core_router.gd")
const LeisureCandidateSource = preload("res://src/domain/cognition/leisure_candidate_source.gd")
const ExploreCandidateSource = preload("res://src/domain/cognition/explore_candidate_source.gd")
const CoverKnowledge = preload("res://src/domain/cognition/cover_knowledge.gd")
const CoverCandidateSource = preload("res://src/domain/cognition/cover_candidate_source.gd")


## What Wilson holds is his own state, not a remembered fact.
class Hands:
	extends RefCounted
	var _query

	func _init(query) -> void:
		_query = query

	func point():
		return _query.get_runtime_point(RuntimeWorldRef.wilson())

	func holds(subject, relation_name: StringName) -> bool:
		return not _query.find_relations(
			DomainId.relation_type(relation_name), subject, RuntimeWorldRef.wilson()
		).is_empty()


## The parts of him that a decision reads.
class Mind:
	extends RefCounted
	var beliefs
	var experience
	var drives
	var projects
	var project_ideas
	## CurrentIntentionStore; only its wants are read.
	var agenda
	var associations
	var habits
	var emotions
	var body
	var traits
	var run_random
	## EnvironmentState, read only: whether it is bad to be out.
	var environment
	## AttentionStore, read only: what he has lately been busy with.
	var attention

	## `owners` is a fresh or a restored owner set; they name the body differently.
	static func of(owners) -> Mind:
		var mind := Mind.new()
		mind.beliefs = owners.beliefs
		mind.experience = owners.experience
		mind.drives = owners.drives
		mind.projects = owners.projects
		mind.agenda = owners.current_intention
		mind.project_ideas = owners.project_ideas
		mind.associations = owners.associations
		mind.habits = owners.habits
		mind.emotions = owners.emotions
		mind.body = owners.wilson_body_state if "wilson_body_state" in owners else owners.wilson_body
		mind.traits = owners.traits
		mind.run_random = owners.run_random
		mind.environment = owners.environment
		mind.attention = owners.attention
		return mind


var hands: Hands
var source
var ideas
var project_source
var explore
## Shelter as he knows it, and the walk to it; null in content that says nothing of cover.
var cover = null
var cover_source = null
## Strolling and looking at the world; null for a mind without attention.
var leisure = null


func _init(content, mind: Mind, world_query) -> void:
	hands = Hands.new(world_query)
	source = ExperienceCandidateSource.new(
		mind.beliefs, mind.experience, mind.drives, content, hands,
		mind.run_random, mind.traits.curiosity, mind.traits.risk_tolerance, &"actor",
		mind.emotions, mind.body, mind.associations, mind.habits, mind.agenda, mind.projects,
		mind.attention if content.attention != null else null
	)
	source.environment = mind.environment
	ideas = ProjectIdeaService.new(
		mind.project_ideas, mind.projects, mind.beliefs, mind.experience, mind.drives, content,
		hands, mind.run_random, mind.traits.curiosity
	)
	project_source = SiteProjectCandidateSource.new(
		mind.projects, mind.beliefs, mind.experience, mind.drives, content, hands,
		mind.run_random, ideas, mind.body, &"actor", mind.attention if content.attention != null else null
	)
	explore = ExploreCandidateSource.new(
		mind.beliefs, mind.experience, mind.drives, content, hands, mind.environment, source,
		mind.traits.curiosity, mind.traits.risk_tolerance, mind.body, mind.agenda, mind.associations, mind.projects
	)
	if content.need_exposure_definitions().any(func(definition): return not definition.cover.is_empty()) and mind.environment != null:
		cover = CoverKnowledge.new(mind.beliefs, mind.drives, content, mind.environment, hands, mind.traits.risk_tolerance)
		cover_source = CoverCandidateSource.new(cover, mind.beliefs, mind.drives, content, hands, mind.body)
	if mind.attention != null:
		leisure = LeisureCandidateSource.new(
			mind.beliefs, mind.drives, content, hands, mind.run_random, mind.attention, mind.traits.dreaminess
		)


## `agenda` is the CurrentIntentionStore, or null when no wants are carried.
## `run_random` is the counter the draws come from.
static func router(content, mind: Mind, action_execution, agenda, run_random, self_state = null, cover = null) -> DecisionCoreRouter:
	var result = DecisionCoreRouter.new(
		mind.drives, mind.experience, run_random, action_execution,
		mind.traits.curiosity, content.need_set(), agenda, mind.emotions, content
	)
	if content.attention != null and mind.attention != null:
		result.follow_thoughts(mind.attention, mind.beliefs, self_state, mind.traits.steadiness)
	result.cover = cover
	return result
