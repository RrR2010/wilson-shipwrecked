class_name WilsonProfileDefinition
extends RefCounted

## Authored profile the player chooses when a run starts: three trait values and
## the pros and cons shown instead of numbers. It grants no rule of its own.

const TraitProfile = preload("res://src/domain/cognition/trait_profile.gd")

var id: StringName
var curiosity: float
var risk_tolerance: float
var independence: float
var pros: Array[String]
var cons: Array[String]


func _init(
	p_id: StringName,
	p_curiosity: float,
	p_risk_tolerance: float,
	p_independence: float,
	p_pros: Array[String],
	p_cons: Array[String]
) -> void:
	assert(p_id != &"", "WilsonProfileDefinition requires id")
	id = p_id
	curiosity = p_curiosity
	risk_tolerance = p_risk_tolerance
	independence = p_independence
	pros = p_pros.duplicate()
	cons = p_cons.duplicate()


func create_traits():
	return TraitProfile.new(id, curiosity, risk_tolerance, independence)
