class_name MaterialAdjustment
extends RefCounted

## An object's own declaration against its single material (#152), read once at content
## load. Tag lists add to the inherited set unless a matching replace flag is set, in
## which case the list is the whole set. Numeric properties are replaced by
## base_properties, or adjusted by add_properties / subtract_properties (clamped to the
## property bounds). Property names are plain names; keys are derived in MaterialComposition.

var categories: Array = []
var remove_categories: Array = []
var replace_categories := false
var capabilities: Array = []
var remove_capabilities: Array = []
var replace_capabilities := false
var perceivable: Array = []
var remove_perceivable: Array = []
var replace_perceivable := false
var base_properties: Dictionary = {}
var add_properties: Dictionary = {}
var subtract_properties: Dictionary = {}


## True when the declaration changes inherited values and so needs a material to inherit from.
## Plain own lists and own base values are ordinary authoring and need no material.
func has_inheritance_modifiers() -> bool:
	return not (
		remove_categories.is_empty() and not replace_categories
		and remove_capabilities.is_empty() and not replace_capabilities
		and remove_perceivable.is_empty() and not replace_perceivable
		and add_properties.is_empty() and subtract_properties.is_empty()
	)
