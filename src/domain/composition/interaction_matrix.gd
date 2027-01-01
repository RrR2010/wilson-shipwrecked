class_name InteractionMatrix
extends RefCounted

## What every act does to every thing and why, worked out from loaded content with the
## same rules the World uses (DOMAIN_PROCEDURAL_COMPOSITION.md): for a page to consult,
## an inspector to reuse, and flags that say what is missing. It reads content only; what
## hangs on a place, a relation or an amount is told as "may".

const Predicate = preload("res://src/domain/actions/requirement_predicate.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const TraitSchema = preload("res://src/domain/composition/trait_schema.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")
const FeltEquation = preload("res://src/domain/cognition/felt_equation.gd")

const ACTOR: StringName = &"actor"
enum Can { NO, MAY, YES }
const CAN_NAMES: Array[String] = ["no", "may", "yes"]

const SILENT_ACT := "silent_act"
const FLAT_ACT := "flat_act"
const POOR_THING := "poor_thing"
const DEAD_RULE := "dead_rule"
const HIDDEN_CAUSE := "hidden_cause"
const UNTOUCHED_TRAIT := "untouched_trait"
const NO_WORDS := "no_words"
const UNFELT_EFFECT := "unfelt_effect"
const EMPTY_FOOD := "empty_food"
const FLAGS: Array[String] = [SILENT_ACT, FLAT_ACT, POOR_THING, DEAD_RULE, HIDDEN_CAUSE, UNTOUCHED_TRAIT, NO_WORDS, UNFELT_EFFECT, EMPTY_FOOD]
## A thing with fewer answers of its own is poor.
const FEW_ANSWERS := 3

var _content
## action name -> [{role, stimulus, strength, event}]
var _sent: Dictionary = {}
## action name -> [event names its outcomes may end in]
var _ends: Dictionary = {}


## {acts, traits, things, flags: {flag: [what]}}; `words` is event name -> text, or empty
## when texts are not to be checked.
static func of(content, words: Dictionary = {}) -> Dictionary:
	assert(content.composition != null, "InteractionMatrix requires composition content")
	var matrix = new()
	matrix._content = content
	matrix._read_acts()
	var things: Array = matrix._things()
	var acts: Array = matrix._acts()
	return {"acts": acts, "traits": matrix._traits(acts), "things": things, "flags": matrix._flags(acts, things, words)}


func _read_acts() -> void:
	for resolution in _content.action_resolution_definitions():
		var name: StringName = resolution.action_id.value
		for outcome in resolution.outcomes:
			var ends: Array = _ends.get_or_add(name, [])
			if ends.has(outcome.event_type.value):
				continue
			ends.append(outcome.event_type.value)
			var event = _content.get_event_definition(outcome.event_type)
			for emission in event.emissions:
				_sent.get_or_add(name, []).append({"role": emission.to, "stimulus": emission.stimulus, "strength": emission.strength, "event": outcome.event_type.value})


## One row per act: {id, group, quiet, holds: {role: mode}, by: {trait: [{rule, does}]}}.
func _acts() -> Array:
	var result: Array = []
	for action in _content.action_definitions():
		var by := {}
		for sent in _sent.get(action.id.value, []):
			for rule in _content.composition.rules():
				if rule.stimulus != sent.stimulus:
					continue
				for asked in _asked(rule):
					var cell: Array = by.get_or_add(asked, [])
					if not cell.any(func(one): return one.rule == String(rule.id)):
						cell.append({"rule": String(rule.id), "does": _does(rule), "role": String(sent.role)})
		result.append({"id": String(action.id.value), "group": String(action.group), "quiet": action.quiet, "holds": _holds(action.requirements, {}), "by": by})
	result.sort_custom(func(a, b): return a.group + "|" + a.id < b.group + "|" + b.id)
	return result


static func _traits(acts: Array) -> Array:
	var seen := {}
	for act in acts:
		for asked in act.by:
			seen[asked] = true
	var result: Array = seen.keys()
	result.sort()
	return result


## What a rule asks about, its states and stock too.
static func _asked(rule) -> Array:
	var result: Array = [] if rule.condition() == null else rule.condition().reads()
	for axis_id in rule.state:
		result.append("state.%s" % axis_id)
	if rule.stock != null:
		result.append("stock")
	return result


## In few words, what a rule does: to him first, then to the thing.
static func _does(rule) -> Array:
	return rule.wilson.map(func(one): return "%s%s" % ["+" if one.amount > 0.0 else "-", one.effect]) \
			+ rule.effects.map(func(use): return String(use.effect))


## [{id, parts, answers: [{act, role, rule, does, can, fits, rare}]}], pieces that only
## come of breaking left out.
func _things() -> Array:
	var result: Array = []
	for definition in _content.entity_definitions():
		if definition.composition == null or definition.generated:
			continue
		var answers: Array = []
		for action in _content.action_definitions():
			for sent in _sent.get(action.id.value, []):
				var can := _could(action.requirements, definition, sent.role)
				if can == Can.NO:
					continue
				for reaction in definition.composition.reactions.get(sent.stimulus, []):
					if not _told(sent.strength, reaction) or answers.any(func(one): return one.act == String(action.id.value) and one.rule == String(reaction.rule.id)):
						continue
					answers.append({
						"act": String(action.id.value), "role": String(sent.role), "rule": String(reaction.rule.id), "does": _does(reaction.rule),
						"can": CAN_NAMES[can], "odd": action.looks_fit != null and _could(action.looks_fit, definition, sent.role) == Can.NO, "rare": reaction.rule.rare != null,
					})
		result.append({
			"id": String(definition.id.value), "answers": answers,
			"parts": definition.composition.parts.map(func(part): return "%s/%s/%s" % [part.form.id, part.material.id.value, part.size]),
			"is": definition.composition.capability_names().map(func(name): return String(name)),
		})
	result.sort_custom(func(a, b): return a.id < b.id)
	return result


## Whether so strong a blow could tell on it at all.
static func _told(strength: float, reaction: Dictionary) -> bool:
	return reaction.rule.against == &"" or strength - reaction.against > -0.1


## What the act asks to have in his hand: role -> "always", or "if_carried" when what
## cannot be carried is acted on where it is. Empty when nothing has to be held.
static func _holds(predicate, result: Dictionary = {}) -> Dictionary:
	if predicate.kind == Predicate.Kind.HELD_IF:
		result[String(predicate.role_name)] = "if_carried"
		return result
	if predicate.kind == Predicate.Kind.HAS_RELATION and predicate.other_role_name == ACTOR and RelationTypes.has_trait(predicate.semantic_id.value, RelationType.IN_HAND):
		result[String(predicate.role_name)] = "always"
	if predicate.kind != Predicate.Kind.NOT:
		for child in predicate.children:
			_holds(child, result)
	return result


## Whether the thing could stand in this role; what is not about the thing alone is MAY.
func _could(predicate, definition, role: StringName) -> int:
	match predicate.kind:
		Predicate.Kind.ALL_OF:
			return predicate.children.reduce(func(least, child): return mini(least, _could(child, definition, role)), Can.YES)
		Predicate.Kind.ANY_OF:
			return predicate.children.reduce(func(most, child): return maxi(most, _could(child, definition, role)), Can.NO)
		Predicate.Kind.NOT:
			return Can.YES - _could(predicate.children[0], definition, role)
		Predicate.Kind.HELD_IF:
			return Can.YES
	if predicate.role_name != role:
		return Can.MAY
	match predicate.kind:
		Predicate.Kind.HAS_CAPABILITY:
			return Can.YES if definition.has_capability(predicate.semantic_id) else Can.NO
		Predicate.Kind.HAS_CATEGORY:
			return Can.YES if definition.has_category(predicate.semantic_id) else Can.NO
	return Can.MAY


func _flags(acts: Array, things: Array, words: Dictionary) -> Dictionary:
	var result := {}
	for flag in FLAGS:
		result[flag] = []
	var used := {}
	for thing in things:
		var own := {}
		for answer in thing.answers:
			used[answer.rule] = true
			own[answer.rule.get_slice("@", 0)] = true
		if own.size() < FEW_ANSWERS:
			result[POOR_THING].append(thing.id)
	for act in acts:
		if act.quiet:
			continue
		var kinds := {}
		var able := 0
		for thing in things:
			var here: Array = thing.answers.filter(func(answer): return answer.act == act.id).map(func(answer): return answer.rule)
			able += int(not here.is_empty())
			kinds[str(here)] = true
		if able == 0 and not _changes_anything(StringName(act.id)):
			result[SILENT_ACT].append(act.id)
		elif able > 0 and kinds.size() < 2:
			result[FLAT_ACT].append(act.id)
	_flag_rules(result)
	_flag_traits(result)
	if not words.is_empty():
		var told := {}
		for name in _ends:
			for event in _ends[name]:
				told[String(event)] = true
		for name in told:
			if not words.has(name):
				result[NO_WORDS].append(name)
	for definition in _content.entity_definitions():
		if definition.composition != null and not definition.generated and _promises_nothing(definition):
			result[EMPTY_FOOD].append(String(definition.id.value))
	for flag in result:
		result[flag].sort()
	return result


## The act itself changes the World or eases his body, whatever the rules say.
func _changes_anything(action: StringName) -> bool:
	var needs: Array = _content.need_set().boredom_ids()
	return _content.action_resolution_definitions().any(func(resolution):
		return resolution.action_id.value == action and resolution.outcomes.any(func(outcome): return not outcome.effects.is_empty())) \
			or _content.need_relief_definitions().any(func(relief): return relief.action_id.value == action and not needs.has(relief.drive_id))


func _flag_rules(result: Dictionary) -> void:
	for rule in _content.composition.rules():
		var name := String(rule.id)
		# A state it comes to be in counts: what matters is that a thing fits its parts.
		if not _content.entity_definitions().any(func(definition): return definition.composition != null and \
				definition.composition.reactions.get(rule.stimulus, []).any(func(reaction): return reaction.rule == rule)):
			result[DEAD_RULE].append(name)
		for axis_id in rule.state:
			if _content.composition.axis(axis_id).perceived_by.is_empty() and not (rule.wilson.is_empty() and rule.effects.is_empty()):
				result[HIDDEN_CAUSE].append(name)
		if _content.feelings != null and not rule.wilson.is_empty() and rule.wilson.any(func(one): return one.effect != BodyEffect.NEED) \
				and FeltEquation.emotions(_content.feelings, rule.wilson.map(func(one): return one.merged({"surprise": 1.0})), {}, &"self").is_empty():
			result[UNFELT_EFFECT].append(name)


func _flag_traits(result: Dictionary) -> void:
	var catalogue = _content.composition
	var read := {}
	var asked: Array = []
	for rule in catalogue.rules():
		asked.append_array(_asked(rule))
		if rule.against != &"":
			asked.append("material.%s" % rule.against)
		for use in rule.effects:
			if use.scaled_by != &"":
				asked.append("material.%s" % use.scaled_by)
	for definition in catalogue.affordances() + catalogue.looks():
		for way in definition.when:
			asked.append_array(way.reads())
	for axis in catalogue.axes():
		asked.append_array(axis.applies_when().reads())
	for form in catalogue.forms():
		for need in form.requires_material:
			asked.append_array(need.reads())
	for name in asked:
		read[name] = true
	var all := {"form": TraitSchema.FORM.keys(), "material": TraitSchema.MATERIAL.keys() + TraitSchema.MATERIAL_MARKS}
	for section in all:
		for name in all[section]:
			if not read.has("%s.%s" % [section, name]):
				result[UNTOUCHED_TRAIT].append("%s.%s" % [section, name])


## An act that eases his body by what the thing has in it, offered on a thing that has
## none and does him no harm either.
func _promises_nothing(definition) -> bool:
	var needs: Array = _content.need_set().boredom_ids()
	for action in _content.action_definitions():
		var reliefs: Array = _content.need_relief_definitions().filter(func(relief):
			return relief.action_id.equals(action.id) and relief.relief_property_id != null and not relief.where_present and not needs.has(relief.drive_id))
		if reliefs.is_empty() or _could(action.requirements, definition, reliefs[0].target_role) != Can.YES:
			continue
		if not reliefs.any(func(relief): return definition.has_base_property(relief.relief_property_id)) and not _ends_otherwise(action.id, definition):
			return true
	return false


func _ends_otherwise(action_id, definition) -> bool:
	return _content.action_resolution_definitions().any(func(resolution):
		return resolution.action_id.equals(action_id) and resolution.outcomes.any(func(outcome):
			return outcome.condition != null and outcome.odds != null and outcome.condition.kind == Predicate.Kind.PROPERTY_COMPARE \
					and definition.has_base_property(outcome.condition.semantic_id)))
