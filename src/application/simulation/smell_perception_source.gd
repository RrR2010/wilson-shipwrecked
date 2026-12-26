class_name SmellPerceptionSource
extends RefCounted

## Passive perception of what things around Wilson smell of. A smell tells him about a
## thing he already knows of; of one he never noticed he learns nothing yet, since he
## could not say where it comes from.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")

const SMELL: StringName = &"smell"

var _sense
var _beliefs
var _qualities: Array


func _init(area_sense, beliefs, content) -> void:
	assert(area_sense != null and beliefs != null, "SmellPerceptionSource requires AreaSense and BeliefStore")
	_sense = area_sense
	_beliefs = beliefs
	_qualities = content.composition.qualities().filter(func(quality): return quality.sense == SMELL)


func collect(step) -> PerceptionResult:
	var evidence: Array = []
	var believed = null
	for found in _sense.reaching(RuntimeWorldRef.wilson(), SMELL):
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		if believed.kind_of(found.subject) == &"":
			continue
		for quality in _qualities:
			var smells: bool = found.qualities.has(quality.id)
			if smells != (believed.property_value(found.subject, quality.property_id.value) == true):
				evidence.append(PerceptualEvidence.new(
					EpistemicClaim.property_claim(found.subject, quality.property_id, smells), 1.0,
					StringName("smell_%s" % step.step_id), SMELL))
	return PerceptionResult.new([], evidence, [])
