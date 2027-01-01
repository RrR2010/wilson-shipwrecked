class_name ActExpectations
extends RefCounted

## What he expects of an act, as the planner asks it: which acts he believes give a
## condition, how likely, how sure he is and what that rests on; and what an act
## requires, as conditions to be made true first. What an act gives is his own
## experience; what it requires is authored. The one is never read for the other, and
## nothing here reads the World. Changes nothing: make one for each decision.
## A thing that looks shut over something good lets him suppose that a rough act may
## give it. That is no knowledge: his own tries settle it, and nothing is stored.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")

## A thing that shows this is there for him. It is the ledger's own word.
const GIVEN := "given"
const TARGET: StringName = &"target"
## The chance he supposes, counted as one try beside his own.
const SUPPOSED := 0.35
## Share of what is unsure that one fair test settles, as memory v2 has it.
const FIRMING := 0.30


class Expectation:
	extends RefCounted
	## Chance that the act gives it, as every other source reads it.
	var chance: float = 0.0
	## How settled that is, within [0,1).
	var firm: float = 0.0
	## Expected size of a relief or harm; 0 for a thing given.
	var size: float = 0.0
	## The feature the chance rests on most. Two steps with the same one share a doubt.
	var leading_cue: String = ""
	## Fair tests with these kinds when it never once came; 0 otherwise.
	var vain: int = 0


class Requirement:
	extends RefCounted
	## Empty for an alternative.
	var role: StringName = &""
	## What a motive or a plan would ask for. Empty when no act can be asked for it.
	var condition: StringName = &""
	## Evaluator.Truth: whether he believes it holds.
	var truth: int = Evaluator.Truth.UNKNOWN
	## When any of several would do: a list of requirements for each way.
	var ways: Array = []


var _ledger
var _content
var _actor_role: StringName
## effect -> action ids, derived on first use.
var _acts = null


func _init(ledger, content, actor_role: StringName = &"actor") -> void:
	assert(ledger != null and content != null, "ActExpectations requires ledger and content")
	_ledger = ledger
	_content = content
	_actor_role = actor_role


## The ledger's effect for a condition; "" when no try of his can speak of it.
static func effect_of(condition: StringName) -> String:
	var parts := String(condition).split(":", true, 1)
	if parts.size() < 2 or parts[1].is_empty():
		return ""
	match parts[0]:
		Motive.RELIEVED: return ExperienceLedger.FEELS + parts[1]
		GIVEN: return ExperienceLedger.GIVES + parts[1]
	return ""


## Ids of the acts he has a belief about giving it, likely or not, in content order.
func acts_giving(condition: StringName) -> Array:
	if _acts == null:
		_acts = _index()
	return _acts.get(effect_of(condition), []).duplicate()


## With these kinds and the features he perceives of them; without kinds, of a thing
## he only imagines, where his tries with one kind or another do not count.
func expect(action: StringName, condition: StringName, kinds: Dictionary = {}, cues: Array = [HunchTable.BASE]) -> Expectation:
	var result := Expectation.new()
	result.leading_cue = _own_cue(action)
	var effect := effect_of(condition)
	if effect.is_empty():
		return result
	var line = _line(action, effect)
	# Only an act on nothing has tries of its own without a kind.
	var own = _ledger.entry(action, kinds)
	result.chance = _ledger.predict(action, effect, cues) if own == null else _ledger.chance(action, kinds, effect, cues)
	var tests := 0
	if own != null or not kinds.is_empty():
		tests = 0 if own == null else own.tests_of(effect)
	elif line != null:
		tests = line.uses
	result.firm = _firm(tests)
	result.vain = tests if own != null and int(own.occurred.get(effect, 0)) == 0 else 0
	if effect.begins_with(ExperienceLedger.FEELS):
		var need_id := StringName(effect.trim_prefix(ExperienceLedger.FEELS))
		var hoped: float = _ledger.hunch_size(action, effect)
		result.size = hoped if own == null else own.expected_drop(need_id, hoped)
	if line != null:
		result.leading_cue = _leading(line, cues, result.leading_cue)
	if _hinted(action, effect, kinds):
		var came: int = 0 if own == null else int(own.occurred.get(effect, 0))
		var supposed := (SUPPOSED + came) / (1.0 + tests)
		if supposed > result.chance:
			result.chance = supposed
			result.leading_cue = "hint:%s" % kinds[TARGET]
	return result


## That what he sets in a place stays there: he takes it for granted until his own
## tries with these kinds say otherwise.
func expect_to_stay(action: StringName, kinds: Dictionary, fitted: StringName, failed: StringName) -> Expectation:
	var result := Expectation.new()
	var own = _ledger.entry(action, kinds)
	var came: int = 0 if own == null else int(own.outcomes.get(fitted, 0))
	var tests: int = came + (0 if own == null else int(own.outcomes.get(failed, 0)))
	result.chance = (1.0 + came) / (1.0 + tests)
	result.firm = _firm(tests)
	result.vain = tests if came == 0 else 0
	result.leading_cue = _own_cue(action)
	return result


## How settled it is that an act on that kind gives this.
func firmness(action: StringName, kinds: Dictionary, condition: StringName) -> float:
	var own = _ledger.entry(action, kinds)
	return 0.0 if own == null else _firm(own.tests_of(effect_of(condition)))


static func _firm(tests: int) -> float:
	return 1.0 - pow(1.0 - FIRMING, tests)


## Whether the kind looks as if this were in it.
func hinted(kind_id: StringName, feature: StringName) -> bool:
	var kind = null if kind_id == &"" else _content.get_entity_definition(DomainId.entity_type(kind_id))
	return kind != null and kind.composition != null and kind.composition.hints.has(feature)


## Whether what he sees of the kind is a sign that forcing it may give this.
func _hinted(action: StringName, effect: String, kinds: Dictionary) -> bool:
	if not effect.begins_with(ExperienceLedger.GIVES):
		return false
	var definition = _content.get_action_definition_by_name(action)
	return definition != null and definition.forces and hinted(kinds.get(TARGET, &""), StringName(effect.trim_prefix(ExperienceLedger.GIVES)))


## All that the act requires, each to be true. `evaluator` holds his beliefs.
func requirements(action, bindings, evaluator) -> Array:
	return _required(action.requirements, bindings, evaluator)


## The same of a requirement that stands by itself, as that of a slot.
func asked_of(predicate, bindings, evaluator) -> Array:
	return _required(predicate, bindings, evaluator)


func _required(predicate, bindings, evaluator) -> Array:
	var Kind := RequirementPredicate.Kind
	if predicate.kind == Kind.ALL_OF:
		var all: Array = []
		for child in predicate.children:
			all.append_array(_required(child, bindings, evaluator))
		return all
	var result := Requirement.new()
	result.role = predicate.role_name
	result.truth = evaluator.evaluate(predicate, bindings)
	match predicate.kind:
		Kind.ANY_OF:
			result.ways = predicate.children.map(func(child): return _required(child, bindings, evaluator))
		Kind.HAS_CAPABILITY:
			result.condition = _given(predicate)
		Kind.PROPERTY_COMPARE:
			# Only a feature that is simply there can be given; a measure cannot.
			if predicate.compare_op == RequirementPredicate.CompareOp.EQ and predicate.expected_value is bool and predicate.expected_value:
				result.condition = _given(predicate)
		Kind.HAS_RELATION:
			result.condition = _related(predicate, bindings)
		Kind.HELD_IF:
			result.condition = _related(predicate.children[1], bindings)
	return [result]


## No act gives him a feature of his own.
func _given(predicate) -> StringName:
	return &"" if predicate.role_name == _actor_role else Motive.condition_of(GIVEN, String(predicate.semantic_id.value))


func _related(predicate, bindings) -> StringName:
	return Motive.condition_of(String(predicate.semantic_id.value),
			"%s/%s" % [_named(predicate.role_name, bindings), _named(predicate.other_role_name, bindings)])


func _named(role: StringName, bindings) -> String:
	return bindings.get_subject(role).sort_key() if bindings.has(role) else String(role)


func _index() -> Dictionary:
	# A line may have been forgotten while his own tries have not.
	var tried := {}
	for entry in _ledger.entries():
		tried.get_or_add(entry.action, {}).merge(entry.occurred)
	var result := {}
	for definition in _content.action_definitions():
		var action: StringName = definition.id.value
		var effects: Dictionary = tried.get(action, {}).duplicate()
		for line in _ledger.hunches_of(action):
			effects[line.effect] = true
		if definition.forces and _content.composition != null:
			for look in _content.composition.looks():
				for name in look.hints:
					effects[ExperienceLedger.GIVES + String(name)] = true
		for effect in effects:
			result.get_or_add(effect, []).append(action)
	return result


func _line(action: StringName, effect: String):
	for line in _ledger.hunches_of(action):
		if line.effect == effect:
			return line
	return null


## The strongest present cue that speaks for it; a feature before the act itself.
func _leading(line, cues: Array, otherwise: String) -> String:
	var sorted: Array = cues.filter(func(cue): return cue != HunchTable.BASE)
	sorted.sort()
	var best := otherwise
	var weight := 0.0
	for cue in sorted:
		if float(line.weights.get(cue, 0.0)) > weight:
			best = cue
			weight = line.weights[cue]
	return otherwise if cues.has(HunchTable.BASE) and float(line.weights.get(HunchTable.BASE, 0.0)) > weight else best


## The base cue is one word for every act, but the doubt is about this one.
static func _own_cue(action: StringName) -> String:
	return "%s:%s" % [HunchTable.BASE, action]
