class_name WilsonProfileDefinition
extends "res://src/domain/content/content_definition.gd"

## Authored profile the player chooses when a run starts: three trait values and
## the pros and cons shown instead of numbers. It grants no rule of its own.

const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")

var id: StringName
var curiosity: float
var risk_tolerance: float
var independence: float
var pros: Array[String]
var cons: Array[String]
## Fervour: how much he believes in an unseen presence at the start, and how fast
## that grows.
var presence_belief: float
var presence_growth: float
## Records of what this Wilson is born believing, beside the scenario's
## (KnowledgeRecordLoader shape).
var knowledge: Array
## need id -> pressure exponent over the need's own.
var need_curves: Dictionary
## What he is born remembering: [{like, emotion, strength}].
var memories: Array
## Optional pace of mind, by the names of TraitProfile.PACE.
var pace: Dictionary = {}


func _init(
	p_id: StringName,
	p_curiosity: float,
	p_risk_tolerance: float,
	p_independence: float,
	p_pros: Array[String],
	p_cons: Array[String],
	p_presence_belief: float = 0.0,
	p_presence_growth: float = 1.0,
	p_knowledge: Array = [],
	p_need_curves: Dictionary = {},
	p_memories: Array = []
) -> void:
	assert(p_id != &"", "WilsonProfileDefinition requires id")
	id = p_id
	curiosity = p_curiosity
	risk_tolerance = p_risk_tolerance
	independence = p_independence
	pros = p_pros.duplicate()
	cons = p_cons.duplicate()
	presence_belief = p_presence_belief
	presence_growth = p_presence_growth
	knowledge = p_knowledge.duplicate(true)
	need_curves = p_need_curves.duplicate()
	memories = p_memories.duplicate(true)


func create_traits():
	return TraitProfile.new(id, curiosity, risk_tolerance, independence, presence_belief, presence_growth, need_curves, pace)


func stable_key() -> String:
	return String(id)
