class_name BirthMemories
extends RefCounted

## What a profile is born remembering (WilsonProfileDefinition.memories): as vague as
## a memory gets, about the one thing its data names, and there is nothing more of it
## to come back.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const EpisodeCandidate = preload("res://src/domain/cognition/episode_candidate.gd")
const EpisodeMemory = preload("res://src/domain/cognition/episode_memory.gd")
const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")

const LONG_AGO: StringName = &"long_ago"


static func seed(records: Array, episodes) -> void:
	for index in records.size():
		var record: Dictionary = records[index]
		var name: String = record["like"].keys()[0]
		var value: String = record["like"][name]
		var trait_name := StringName(ThingLikeness.LOOK + value if name == "look" else ThingLikeness.FEATURE + name)
		var memory = EpisodeMemory.of(record["emotion"], LONG_AGO, record["strength"], 0.0,
			{trait_name: ThingLikeness.PRESENT if name == "look" else value}, 0.0)
		memory.first_level = EpisodeMemory.VAGUEST
		memory.level = EpisodeMemory.VAGUEST
		memory.kept = trait_name
		memory.lasting = true
		episodes.remember(EpisodeCandidate.new(
			EpistemicClaim.event_claim(RuntimeWorldRef.wilson(), DomainId.event_definition(LONG_AGO), &"self"),
			record["strength"], StringName("%s_%d" % [LONG_AGO, index]), &"memory"), memory)
