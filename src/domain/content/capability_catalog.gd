class_name CapabilityCatalog
extends RefCounted

## Closed authored vocabulary of capabilities (DOMAIN_CATALOGS.md §17).
## Content may tag an admitted capability, or a reserved one that no consumer uses yet.
## Content loading rejects anything else, so a typo cannot silently create a new tag.

const ADMITTED: Array[StringName] = [
	&"graspable",
	&"container",
	&"drinkable",
	&"edible",
	&"impact_surface",
	&"receives_impact",
	&"absorbent",
	&"growth_substrate",
	&"covering",
	&"structural_member",
	&"binding_component",
]

const RESERVED: Array[StringName] = [
	&"cutting_edge",
	&"fuel",
	&"tinder",
	&"cookable",
	&"sittable",
	&"sleepable",
	&"work_surface",
	&"climbable",
	&"perchable",
	&"habitat",
	&"harvestable",
]


static func is_known(capability_name: StringName) -> bool:
	return ADMITTED.has(capability_name) or RESERVED.has(capability_name)
