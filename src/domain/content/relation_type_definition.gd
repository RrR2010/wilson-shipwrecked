class_name RelationTypeDefinition
extends "res://src/domain/content/content_definition.gd"

## One relation type and the traits systems read from it. A trait, never the id,
## says how a relation behaves. `priority` orders relation types that share a trait
## (lower first), where a system takes the first that applies.

## Says where its subject is; a subject has one current belief among these.
const LOCATION: StringName = &"location"
## Kept as a World relation; a thing's location is read through these.
const STORED: StringName = &"stored"
## The object is the thing's own place, read from the entity and not from a relation.
const PLACE: StringName = &"place"
## The object has the subject: it is someone's.
const POSSESSION: StringName = &"possession"
## The subject is in the object's hand: it can be handled and goes where the hand goes.
const IN_HAND: StringName = &"in_hand"
## A subject has at most one inventory parent among these.
const EXCLUSIVE_INVENTORY: StringName = &"exclusive_inventory"
## The subject is not loose to be taken.
const BOUND: StringName = &"bound"
## The subject is seen whenever the object is.
const SEEN_WITH_OTHER_END: StringName = &"seen_with_other_end"
## The subject is out of view inside the object.
const CONCEALS: StringName = &"conceals"
## Fills a slot of an assembly: the subject is a part of the object.
const BINDS_PART: StringName = &"binds_part"
## The two are in contact: water and blows pass between them.
const TOUCHES: StringName = &"touches"
## The subject lies over the object: one that can cover keeps off it what falls.
const SHELTERS: StringName = &"shelters"
## The subject comes down when the object is shaken or knocked: it only lies on it or
## hangs from it.
const LOOSE: StringName = &"loose"
## The subject is too high to be touched where it is.
const OUT_OF_REACH: StringName = &"out_of_reach"
const TRAITS: Array[StringName] = [
	LOCATION, STORED, PLACE, POSSESSION, IN_HAND, EXCLUSIVE_INVENTORY, BOUND, SEEN_WITH_OTHER_END, CONCEALS, BINDS_PART, TOUCHES, SHELTERS,
	LOOSE, OUT_OF_REACH,
]

var id: StringName
var priority: int
var traits: Array[StringName] = []


func _init(p_id: StringName, p_priority: int, p_traits: Array[StringName]) -> void:
	assert(p_id != &"", "RelationTypeDefinition requires id")
	for trait_name in p_traits:
		assert(TRAITS.has(trait_name), "Unknown relation trait: %s" % String(trait_name))
	id = p_id
	priority = p_priority
	traits = p_traits.duplicate()


func has_trait(trait_name: StringName) -> bool:
	return traits.has(trait_name)


func stable_key() -> String:
	return String(id)
