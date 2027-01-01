class_name BackwardPlanner
extends RefCounted

## Works backwards from what he wants to what he could begin now. A condition is an OR
## over the acts he believes give it; an act is an AND over what it still requires.
## One act left is worth exactly today's relief; a further act costs only its doubt
## (the owner set the step at 1.0), and of two plans worth the same the shorter stays. Each
## missing part offers its own first act. Changes nothing, and knows only what his
## expectations and his view of the surroundings say. Make one for each decision.
## For a goal alone he also hopes: an act he has tried in vain three times is left when
## nothing else leads there (the goal is then `blocked`), and where he knows no way at
## all he looks into what resembles the thing he lacks.

const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const ActExpectations = preload("res://src/domain/cognition/act_expectations.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")

const MAX_ACTS := 4
const MAX_CONDITIONS := 48
## 48 conditions, 12 things and 12 cues each.
const MAX_LOOKUPS := 6912
## Kinds of thing at hand that one act, lacking something else, is thought of with.
const MAX_KINDS := 6
const STEP := 1.0
## What an answer is worth on what it is wasted on: shouting at a thing relieves him,
## but less than laying hands on it.
const WASTED := 0.5
## Vain tries after which a way no longer leads to a goal.
const VAIN_TRIES := 3
## What finding out is worth beside a way he knows, and how alike a thing must look.
const INVESTIGATE := 0.6
const LOOKS_ALIKE := 0.5
const TERMS := {
	Motive.NEED: Rules.Term.BODILY_NEED, Motive.GOAL: Rules.Term.GOAL,
	Motive.CURIOSITY: Rules.Term.CURIOSITY, Motive.EMOTION: Rules.Term.EMOTION,
	Motive.SUGGESTION: Rules.Term.SUGGESTION,
}
## Names the role a part takes in an install, and a thing he compares.
const PART: StringName = &"component"
## "given:what_hangs/<kind>": one of that kind comes within reach.
const DOWN := ActExpectations.GIVEN + ":" + String(ExperienceLedger.HANGING)


## An act thought of with certain things, or with nothing in particular.
class Way:
	extends RefCounted
	var action: StringName
	## Names the act in a plan: done once, it counts once.
	var key: String
	## Index of the offer, or -1 for what he cannot begin yet.
	var start := -1
	var kinds: Dictionary = {}
	var cues: Array = [HunchTable.BASE]
	## The act, kinds and cues as one word: what his expectation depends on.
	var face := ""
	var subjects: Array = []
	## What must be brought about first: conditions (StringName), or for an
	## alternative an Array of such lists.
	var needs: Array = []
	## What its worth is weighed by beside chance, each once: name -> factor.
	var trust: Dictionary = {}
	# Filled for one condition.
	var chance := 0.0
	var firm := 0.0
	var cue := ""
	var gain := 1.0
	var light := 1.0
	var vain := 0

	func towards(expected) -> Way:
		var result := Way.new()
		result.action = action
		result.key = key
		result.start = start
		result.kinds = kinds
		result.cues = cues
		result.subjects = subjects
		result.needs = needs
		result.trust = trust
		result.chance = expected.chance
		result.firm = expected.firm
		result.cue = expected.leading_cue
		result.vain = expected.vain
		return result


class Plan:
	extends RefCounted
	var start: int
	var gain := 1.0
	var light := 1.0
	## leading cue -> the lowest chance that rests on it
	var doubts: Dictionary = {}
	var trust: Dictionary = {}
	## act key -> action, the last act first
	var acts: Dictionary = {}
	## Conditions it goes through, so that none is a step towards itself.
	var through: Dictionary = {}
	var worth := 0.0

	func weigh() -> void:
		worth = gain * light * likely() * trusted()

	func likely() -> float:
		var result := pow(STEP, acts.size() - 1)
		for cue in doubts:
			result *= doubts[cue]
		return result

	func trusted() -> float:
		var result := 1.0
		for name in trust:
			result *= trust[name]
		return result

	func with(other: Plan) -> Plan:
		var result := Plan.new()
		result.start = other.start
		result.gain = gain
		result.light = light
		result.doubts = _lower(doubts, other.doubts)
		result.trust = _lower(trust, other.trust)
		result.acts = acts.merged(other.acts)
		result.through = through.merged(other.through)
		result.weigh()
		return result

	static func _lower(a: Dictionary, b: Dictionary) -> Dictionary:
		var result := a.duplicate()
		for name in b:
			result[name] = minf(b[name], result.get(name, INF))
		return result


## The work of the last plan: conditions opened, those left out, cue look-ups, and
## expectations left unasked for want of them.
var counts := {"opened": 0, "dropped": 0, "looked_up": 0, "unasked": 0}
## Conditions of goals that every way he knows has failed him for.
var blocked: Array[StringName] = []

var _mind
var _content
var _drives
var _view: Dictionary
var _actor_role: StringName
var _believed
var _offers: Array = []
## action -> indices of its offers
var _offered_of: Dictionary = {}
## action -> [Way] he could begin now
var _starts: Dictionary = {}
## action -> [Way] that lack something
var _lacking: Dictionary = {}
## "given:what_hangs/<kind>" -> {"hosts": {subject key: true}, "features": [conditions]}
var _down: Dictionary = {}
var _down_subjects: Dictionary = {}
## condition -> [Way]
var _ways: Dictionary = {}
var _plans: Dictionary = {}
## keys of _plans that are empty because what leads there was tried in vain
var _stuck: Dictionary = {}
var _expected: Dictionary = {}
var _showing: Dictionary = {}
var _fitting: Dictionary = {}
var _firmness: Dictionary = {}
## "thing|feature" -> how much it looks as if it would give it
var _alike: Dictionary = {}
var _examples: Dictionary = {}
var _seen: Dictionary = {}


## `view`, each part optional: `evaluator` of his beliefs, the things `present`, those
## `hung` out of reach as [thing, key of what it hangs from], `firmness` of where a
## thing is, `hope` in an act with its bindings, whether an act is `possible` for him,
## the phase of `daylight`, and what `fills` the slots of his work (GoalMotives). `drives` may be null without needs.
func _init(mind, content, drives, view: Dictionary, actor_role: StringName = &"actor") -> void:
	assert(mind != null and content != null, "BackwardPlanner requires expectations and content")
	_mind = mind
	_content = content
	_drives = drives
	_view = view
	_actor_role = actor_role
	_believed = null if view.get("evaluator") == null else view.evaluator.believed()


## The offers that begin a plan for one of the motives, as new candidates with only
## those reasons, in stable order. Each offer is a WorthCandidate he could begin now;
## its rung, bindings and steps stay as they are.
func plan(motives: Array, offers: Array) -> Array:
	counts = {"opened": 0, "dropped": 0, "looked_up": 0, "unasked": 0}
	for kept in [_fitting, _offered_of, _starts, _lacking, _down, _down_subjects, _ways, _plans, _stuck, blocked, _expected, _showing, _firmness, _alike, _examples, _seen]:
		kept.clear()
	_offers = offers.filter(func(offer): return not offer.odd)
	_offers.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
	_gather()
	var wanted: Array = motives.duplicate()
	wanted.sort_custom(Motive.before)
	_open(wanted.map(func(motive): return motive.condition))
	var reasons := {}  # offer -> [WorthReason]
	for motive in wanted:
		var found := _plans_for(motive.condition, MAX_ACTS, motive.insistence)
		if _stuck.has(_plan_key(motive.condition, MAX_ACTS, motive.insistence)):
			blocked.append(motive.condition)
		for start in found:
			var reason = _reason(motive, found[start])
			if reason != null:
				reasons.get_or_add(start, []).append(reason)
	var result: Array = []
	for index in range(_offers.size()):
		if reasons.has(index):
			var offer = _offers[index]
			var candidate = WorthCandidate.new(offer.intention_id, offer.bindings, offer.rung, reasons[index])
			candidate.steps = offer.steps
			result.append(candidate)
	return result


func _reason(motive, found: Plan):
	var term: int = TERMS[motive.source]
	var relief: float = motive.pressure * found.gain * found.likely()
	var value := minf(Rules.TERM_MAX[term], minf(1.0, relief * found.light) * found.trusted())
	if value <= 0.0:
		return null
	var acts: Array = found.acts.values().map(func(act): return String(act))
	acts.reverse()
	var key := StringName(String(motive.condition).substr(String(motive.condition).find(":") + 1))
	var reason = WorthReason.new(term, value, &"planner", key, {
		"acts": acts, "chance": found.likely(), "share": found.gain, "trust": found.trusted(),
		"through": found.through.keys().map(func(condition): return String(condition)),
	}, motive.condition)
	if motive.emotion != &"":
		reason.detail["emotion"] = motive.emotion
	reason.band = motive.band
	return reason


# --- What he could begin, and what hangs out of reach ---

func _gather() -> void:
	for index in range(_offers.size()):
		_offered_of.get_or_add(_offers[index].intention_id.value, []).append(index)
	for found in _view.get("hung", []):
		var condition := StringName("%s/%s" % [DOWN, _believed.kind_of(found[0])])
		if not _down.has(condition):
			_down[condition] = {"hosts": {}, "features": _features(found[0])}
			_down_subjects[condition] = found[0]
		_down[condition].hosts[found[1]] = true


func _starts_of(action: StringName) -> Array:
	if _starts.has(action):
		return _starts[action]
	var result: Array = []
	var definition = _content.get_action_definition_by_name(action)
	for index in [] if definition == null else _offered_of.get(action, []):
		result.append(_start_with(index, definition))
	_starts[action] = result
	return result


func _start_with(index: int, definition) -> Way:
	# A place bound only to walk to is no part of the act.
	var bindings = RoleBinding.new()
	for role in definition.roles:
		if _offers[index].bindings.has(role):
			bindings.bind(role, _offers[index].bindings.get_subject(role))
	var way := _way(definition, bindings)
	way.start = index
	if _view.has("hope"):
		way.trust["hope:" + way.key] = _view.hope.call(way.action, bindings)
	return way


## What a thing can do for him, as conditions.
func _features(subject) -> Array:
	var features: Dictionary = _believed.features_of(subject)
	var names: Array = features.keys().filter(func(name): return features[name] is bool and features[name] and _content.knows_capability(name))
	names.sort_custom(func(a, b): return String(a) < String(b))
	return names.map(func(name): return Motive.condition_of(ActExpectations.GIVEN, String(name)))


func _way(definition, bindings) -> Way:
	var result := Way.new()
	result.action = definition.id.value
	result.key = "%s|%s" % [result.action, bindings.stable_key()]
	for role in bindings.role_names():
		if role == _actor_role:
			continue
		var subject = bindings.get_subject(role)
		result.subjects.append(subject)
		result.kinds[role] = _believed.kind_of(subject)
	if not result.subjects.is_empty():
		result.cues = FeatureCues.derive(definition, bindings, _believed, _content, _actor_role)
		_trust_places(result, result.subjects)
	return result


## An act counts on the thing he is least sure to find, as today.
func _trust_places(way: Way, subjects: Array) -> void:
	var least = null
	for subject in subjects:
		if least == null or _firm_place(subject) < _firm_place(least):
			least = subject
	if least != null and _firm_place(least) < 1.0:
		way.trust["where:%s" % least.key()] = _firm_place(least)


func _firm_place(subject) -> float:
	if not _view.has("firmness"):
		return 1.0
	if not _firmness.has(subject.key()):
		_firmness[subject.key()] = _view.firmness.call(subject)
	return _firmness[subject.key()]


# --- Which acts lead to which condition ---

## Level by level, so that near steps towards everything he wants come before far
## steps towards one of them.
func _open(conditions: Array) -> void:
	var dropped := {}
	var level: Array = conditions
	for acts_left in range(MAX_ACTS, 0, -1):
		var next: Array = []
		for condition in level:
			if _ways.has(condition) or dropped.has(condition):
				continue
			if counts.opened >= MAX_CONDITIONS:
				dropped[condition] = true
				continue
			counts.opened += 1
			_ways[condition] = _ways_to(condition, acts_left > 1)
			for way in _ways[condition]:
				_conditions_in(way.needs, next)
		level = next
	counts.dropped = dropped.size()


static func _conditions_in(needs: Array, result: Array) -> void:
	for need in needs:
		if need is StringName:
			result.append(need)
		else:
			for alternative in need:
				_conditions_in(alternative, result)


func _ways_to(condition: StringName, further: bool) -> Array:
	if String(condition).begins_with(Motive.CONFRONTED + ":"):
		return _confrontations(String(condition).trim_prefix(Motive.CONFRONTED + ":"))
	if String(condition).begins_with(Motive.FILLED + ":"):
		return _fillings(condition, further)
	var down = _down.get(condition)
	var asked: Array = [condition] if down == null else [StringName(DOWN)] + down.features
	var ways := {}  # key -> Way, the likeliest reading of it
	for effect in asked:
		for action in _mind.acts_giving(effect):
			for way in _starts_of(action) + (_lacking_ways(action) if further else []):
				if down == null:
					if _shows(way.subjects, effect):
						continue
				elif not way.subjects.any(func(subject): return down.hosts.has(subject.key())):
					continue
				var expected = _expect(way, effect)
				if expected == null or ways.has(way.key) and ways[way.key].chance >= expected.chance:
					continue
				var found: Way = way.towards(expected)
				_measure(found, effect, expected)
				ways[way.key] = found
	return ways.values()


## What he could do to it now, out of what answers a wrong: it needs no belief, only the
## thing itself. What has no body is left to its own source.
func _confrontations(whom: String) -> Array:
	var result: Array = []
	for index in range(_offers.size()):
		var offer = _offers[index]
		var definition = _content.get_action_definition_by_name(offer.intention_id.value)
		if definition == null or not offer.bindings.has(Responses.TARGET) or offer.bindings.get_subject(Responses.TARGET).sort_key() != whom:
			continue
		if not definition.responses.has(EmotionDefinition.CONFRONT) and (definition.confronts == null
				or _view.evaluator.evaluate(definition.confronts, offer.bindings) != Evaluator.Truth.TRUE):
			continue
		var way := Way.new()
		way.action = definition.id.value
		way.key = offer.stable_key()
		way.start = index
		way.chance = 1.0
		if definition.wasted_on != null and _view.evaluator.evaluate(definition.wasted_on, offer.bindings) == Evaluator.Truth.TRUE:
			way.gain = WASTED
		way.firm = 1.0
		way.cue = "act:%s" % way.action
		result.append(way)
	return result


## Setting a part in the slot: one he could fetch now or, while none will do, one that
## hangs out of reach or that he has yet to come by.
func _fillings(condition: StringName, further: bool) -> Array:
	var fill = _view.get("fills", {}).get(condition)
	if fill == null:
		return []
	if fill.has("gathers"):
		return _gatherings(fill)
	var result: Array = []
	for way in _starts_of(fill.action):
		if way.subjects.any(func(subject): return subject.equals(fill.site)):
			result.append(_staying(way, fill))
	if not further or result.any(func(way): return way.vain < VAIN_TRIES):
		return result
	var definition = _content.get_action_definition_by_name(fill.action)
	for down in _down:
		var bindings = RoleBinding.new()
		bindings.bind(PART, _down_subjects[down])
		if not _serves(fill, bindings):
			continue
		bindings.bind(Responses.TARGET, fill.site)
		var way := _way(definition, bindings)
		way.key += "|" + down
		way.needs = [down]
		result.append(_staying(way, fill))
	var needs: Array = _part_needs(fill)
	if not needs.is_empty():
		var way := Way.new()
		way.action = fill.action
		way.key = "%s|?" % way.action
		way.needs = needs
		result.append(_staying(way, fill))
	return result


## Taking up a thing that counts towards the goal.
func _gatherings(fill: Dictionary) -> Array:
	var result: Array = []
	for index in range(_offers.size()):
		var offer = _offers[index]
		var definition = _content.get_action_definition_by_name(offer.intention_id.value)
		if definition == null or offer.steps.is_empty() or not offer.bindings.has(Responses.TARGET) \
				or not fill.gathers.call(offer.bindings.get_subject(Responses.TARGET)):
			continue
		var resolution = _content.get_action_resolution_definition(offer.steps.back().resolution_id)
		if resolution == null or not resolution.effects.any(func(effect):
				return effect.kind == ActionEffect.Kind.CREATE_RELATION and effect.subject_role == Responses.TARGET \
					and effect.object_role == _actor_role and RelationTypes.has_trait(effect.semantic_id.value, RelationType.IN_HAND)):
			continue
		var way := _start_with(index, definition)
		way.chance = 1.0
		way.firm = 1.0
		way.cue = "act:%s" % way.action
		result.append(way)
	return result


func _staying(way: Way, fill: Dictionary) -> Way:
	return way.towards(_mind.expect_to_stay(way.action, way.kinds, fill.fitted, fill.failed))


func _serves(fill: Dictionary, bindings) -> bool:
	if fill.feature != "":
		return FeatureCues.labels(PART, _believed.features_of(bindings.get_subject(PART)), _content).has(fill.feature)
	return _view.evaluator.evaluate(fill.asked, bindings) == Evaluator.Truth.TRUE


## What a part he does not have must be able to do.
func _part_needs(fill: Dictionary) -> Array:
	if fill.feature != "":
		var feature := StringName(fill.feature.trim_prefix(FeatureCues.label(PART, &"")))
		return [Motive.condition_of(ActExpectations.GIVEN, String(feature))] if _content.knows_capability(feature) else []
	var needs = _needs(_mind.asked_of(fill.asked, RoleBinding.new(), _view.get("evaluator")), RoleBinding.new())
	return [] if needs == null else needs


## Where he knows no way to a feature, finding out is the way: with each thing that
## looks as if it had it in it, or like things he knows to have it. What he tried on
## the kind already is worth less.
func _investigations(condition: StringName) -> Dictionary:
	var feature := _feature(condition)
	var result := {}
	if feature == &"" or _believed == null or String(condition).begins_with(DOWN):
		return result
	for index in range(_offers.size()):
		var offer = _offers[index]
		var definition = _content.get_action_definition_by_name(offer.intention_id.value)
		if definition == null or not definition.roles.has(Responses.TARGET) or not offer.bindings.has(Responses.TARGET) \
				or definition.expressive and not definition.responses.has(EmotionDefinition.EXAMINE):
			continue
		var subject = offer.bindings.get_subject(Responses.TARGET)
		var fit := _looks_fit(subject, feature)
		if fit <= 0.0:
			continue
		var way := _start_with(index, definition)
		var found := Plan.new()
		found.start = index
		found.doubts = {"look:%s" % _believed.kind_of(subject): fit * INVESTIGATE * (1.0 - _mind.firmness(way.action, way.kinds, condition))}
		found.trust = way.trust
		found.acts = {way.key: way.action}
		found.through = {condition: true}
		found.weigh()
		_keep(result, found)
	return result


## How much a thing looks as if it would give the feature: 1 when its look hints at it,
## else what it has in common with the thing he knows that is most like it and shows it.
func _looks_fit(subject, feature: StringName) -> float:
	var key := "%s|%s" % [subject.key(), feature]
	if not _alike.has(key):
		var fit := 0.0
		if _believed.property_value(subject, feature) != true:
			if _mind.hinted(_believed.kind_of(subject), feature):
				fit = 1.0
			else:
				for cues in _examples_of(feature):
					fit = maxf(fit, _in_common(_seen_in(subject), cues, FeatureCues.label(PART, feature)))
				fit = fit if fit >= LOOKS_ALIKE else 0.0
		_alike[key] = fit
	return _alike[key]


## What the things he knows to have it look like, each kind once.
func _examples_of(feature: StringName) -> Array:
	if not _examples.has(feature):
		var looks := {}
		for other in _believed.known_subjects():
			var kind: StringName = _believed.kind_of(other)
			if not looks.has(kind) and _believed.property_value(other, feature) == true:
				looks[kind] = _seen_in(other)
		_examples[feature] = looks.values()
	return _examples[feature]


## {cue: true} for what he perceives of it.
func _seen_in(subject) -> Dictionary:
	if not _seen.has(subject.key()):
		var cues := {}
		for cue in FeatureCues.labels(PART, _believed.features_of(subject), _content):
			cues[cue] = true
		_seen[subject.key()] = cues
	return _seen[subject.key()]


## Share of what either shows that both do; `apart_from` is what the one lacks.
static func _in_common(a: Dictionary, b: Dictionary, apart_from: String) -> float:
	var both := 0
	for cue in a:
		if b.has(cue) and cue != apart_from:
			both += 1
	var all: int = a.size() + b.size() - int(a.has(apart_from)) - int(b.has(apart_from)) - both
	return 0.0 if all == 0 else float(both) / all


## With one in front of him that shows it already there is nothing to gain.
func _shows(subjects: Array, condition: StringName) -> bool:
	var feature := _feature(condition)
	return feature != &"" and subjects.any(func(subject): return _believed.property_value(subject, feature) == true)


static func _feature(condition: StringName) -> StringName:
	var prefix := ActExpectations.GIVEN + ":"
	return StringName(String(condition).trim_prefix(prefix)) if String(condition).begins_with(prefix) else &""


func _measure(way: Way, condition: StringName, expected) -> void:
	var prefix := Motive.RELIEVED + ":"
	if not String(condition).begins_with(prefix):
		return
	var need_id := StringName(String(condition).trim_prefix(prefix))
	way.gain = Rules.deficit_share(_drives.value(need_id), expected.size, _drives.calm_below(need_id))
	way.light = _content.get_action_definition_by_name(way.action).daylight.get(_view.get("daylight", &""), 1.0)


func _expect(way: Way, condition: StringName):
	if way.face.is_empty():
		way.face = "%s|%s|%s" % [way.action, way.kinds, way.cues]
	var key := way.face + String(condition)
	if not _expected.has(key):
		if counts.looked_up + way.cues.size() > MAX_LOOKUPS:
			counts.unasked += 1
			return null
		counts.looked_up += way.cues.size()
		_expected[key] = _mind.expect(way.action, condition, way.kinds, way.cues)
	return _expected[key]


# --- Acts that lack something ---

func _lacking_ways(action: StringName) -> Array:
	if not _lacking.has(action):
		_lacking[action] = _think_of(_content.get_action_definition_by_name(action))
	return _lacking[action]


## The act on a thing at hand when a tool is missing, on one of each kind that hangs
## out of reach, and on a thing he only imagines: food at hand does not make a closed
## fruit worthless. Without a target, the act itself when a part is missing.
func _think_of(definition) -> Array:
	if definition == null or _view.has("possible") and not _view.possible.call(definition):
		return []
	var nothing = RoleBinding.new()
	var required: Array = _mind.requirements(definition, nothing, _view.get("evaluator"))
	var tools: Array = definition.roles.filter(func(role): return role != _actor_role and role != Responses.TARGET)
	var result: Array = []
	if not definition.roles.has(Responses.TARGET):
		_add_way(result, definition, _equipped(definition, required, tools, null), false)
		return result
	# With every tool at hand a thing at hand is an offer already.
	if not tools.is_empty():
		for subject in _one_of_each_kind(definition, required):
			_add_way(result, definition, _equipped(definition, required, tools, subject), false)
	for condition in _down:
		if _fits(definition, Responses.TARGET, _down_subjects[condition]):
			_add_way(result, definition, _equipped(definition, required, tools, _down_subjects[condition]), false, [condition])
	_add_way(result, definition, _equipped(definition, required, tools, null), true)
	return result


func _add_way(result: Array, definition, bindings, imagined: bool, first: Array = []) -> void:
	var needs = _needs(_mind.requirements(definition, bindings, _view.get("evaluator")), bindings)
	if needs == null or needs.is_empty() and first.is_empty():
		return
	var way: Way
	if imagined:
		if not _asks_of(definition, bindings):
			return
		# Of a thing he only imagines no kind and no feature speaks.
		way = Way.new()
		way.action = definition.id.value
		way.key = "%s|?" % way.action
		_trust_places(way, bindings.role_names().map(func(role): return bindings.get_subject(role)))
	else:
		way = _way(definition, bindings)
		way.key += "|" + ",".join(first)
	way.needs = first + needs
	result.append(way)


## Whether something is asked of the thing it is done to that an act could give.
func _asks_of(definition, bindings) -> bool:
	return not _wanted_of(_mind.requirements(definition, bindings, _view.get("evaluator")), Responses.TARGET).is_empty()


## The target with the surest thing at hand for every other role that has one.
func _equipped(definition, required: Array, tools: Array, target):
	var result = RoleBinding.new()
	if target != null:
		result.bind(Responses.TARGET, target)
	var used: Array = [] if target == null else [target]
	for role in tools:
		for subject in _candidates(required, role):
			if not used.any(func(other): return other.equals(subject)) and _fits(definition, role, subject):
				result.bind(role, subject)
				used.append(subject)
				break
	return result


func _one_of_each_kind(definition, required: Array) -> Array:
	var seen := {}
	var result: Array = []
	for subject in _candidates(required, Responses.TARGET):
		var kind: StringName = _believed.kind_of(subject)
		if not seen.has(kind) and result.size() < MAX_KINDS and _fits(definition, Responses.TARGET, subject):
			seen[kind] = true
			result.append(subject)
	return result


## Things at hand that show something asked of the role, the surest found first.
func _candidates(required: Array, role: StringName) -> Array:
	var wanted := _wanted_of(required, role)
	if wanted.size() == 1:
		return _things_showing(wanted[0])
	var result: Array = []
	for condition in wanted:
		for subject in _things_showing(condition):
			if not result.has(subject):
				result.append(subject)
	return result


func _things_showing(condition: StringName) -> Array:
	if not _showing.has(condition):
		var feature := _feature(condition)
		var order: Array = []
		for subject in _view.get("present", []):
			if _believed.property_value(subject, feature) == true:
				order.append([-_firm_place(subject), subject.sort_key(), subject])
		order.sort_custom(func(a, b): return a[1] < b[1] if a[0] == b[0] else a[0] < b[0])
		_showing[condition] = order.map(func(place): return place[2])
	return _showing[condition]


static func _wanted_of(required: Array, role: StringName) -> Array:
	var result: Array = []
	for requirement in required:
		for way in requirement.ways:
			for condition in _wanted_of(way, role):
				if not result.has(condition):
					result.append(condition)
		if requirement.role == role and requirement.truth != Evaluator.Truth.TRUE \
				and _feature(requirement.condition) != &"" and not result.has(requirement.condition):
			result.append(requirement.condition)
	return result


func _fits(definition, role: StringName, subject) -> bool:
	var key := "%s|%s|%s" % [definition.id.value, role, subject.key()]
	if not _fitting.has(key):
		var bindings = RoleBinding.new()
		bindings.bind(role, subject)
		_fitting[key] = _needs(_mind.requirements(definition, bindings, _view.get("evaluator")), bindings) != null
	return _fitting[key]


## What is still to be brought about, or null when these things will not do. To have a
## thing in hand is a fetch of the act itself, and what no act gives is not asked, as
## today.
func _needs(required: Array, bindings):
	var result: Array = []
	for requirement in required:
		if not requirement.ways.is_empty():
			var alternatives: Array = []
			for way in requirement.ways:
				var needs = _needs(way, bindings)
				if needs != null:
					alternatives.append(needs)
			if alternatives.is_empty():
				return null
			if not alternatives.any(func(needs): return needs.is_empty()):
				result.append(alternatives)
		elif requirement.truth == Evaluator.Truth.TRUE:
			continue
		elif requirement.condition == &"":
			if requirement.truth == Evaluator.Truth.FALSE:
				return null
		elif _feature(requirement.condition) != &"":
			if bindings.has(requirement.role):
				return null
			if not result.has(requirement.condition):
				result.append(requirement.condition)
	return result


# --- What a plan is worth ---

## Offer -> the best Plan that begins with it.
func _plans_for(condition: StringName, acts_left: int, insistence: float) -> Dictionary:
	if acts_left < 1 or not _ways.has(condition):
		return {}
	var key := _plan_key(condition, acts_left, insistence)
	if not _plans.has(key):
		var result := {}
		var stuck := false
		var ways: Array = _ways[condition]
		if insistence > 0.0:
			ways = ways.filter(func(way): return way.vain < VAIN_TRIES) + ways.filter(func(way): return way.vain >= VAIN_TRIES)
		for way in ways:
			# What failed him every time leads to a goal only beside another way.
			if insistence > 0.0 and way.vain >= VAIN_TRIES and result.is_empty():
				stuck = true
				break
			var chance: float = way.chance + insistence * (1.0 - way.firm) * (1.0 - way.chance)
			if chance <= 0.0 or way.gain <= 0.0:
				continue
			var last := Plan.new()
			last.start = way.start
			last.gain = way.gain
			last.light = way.light
			last.doubts = {way.cue: chance}
			last.trust = way.trust
			last.acts = {way.key: way.action}
			last.through = {condition: true}
			if way.start >= 0:
				last.weigh()
				_keep(result, last)
				continue
			var before := _all_of(way.needs, acts_left - 1, insistence)
			if insistence > 0.0 and before.is_empty():
				stuck = stuck or _is_stuck(way.needs, acts_left - 1, insistence)
			for start in before:
				if not before[start].through.has(condition):
					_keep(result, last.with(before[start]))
		if insistence > 0.0 and result.is_empty():
			if stuck:
				_stuck[key] = true
			else:
				result = _investigations(condition)
		_plans[key] = result
	return _plans[key]


static func _plan_key(condition: StringName, acts_left: int, insistence: float) -> String:
	return "%s|%d|%s" % [condition, acts_left, insistence]


func _is_stuck(needs: Array, acts_left: int, insistence: float) -> bool:
	return needs.any(func(need): return _stuck.has(_plan_key(need, acts_left, insistence)) if need is StringName \
			else need.any(func(alternative): return _is_stuck(alternative, acts_left, insistence)))


## Plans that bring about all of these, by the offer they begin with; the other
## parts are then had in their own best way.
func _all_of(needs: Array, acts_left: int, insistence: float) -> Dictionary:
	var parts: Array = []
	for need in needs:
		var found := {}
		if need is StringName:
			found = _plans_for(need, acts_left, insistence)
		else:
			for alternative in need:
				for plan_of_it in _all_of(alternative, acts_left, insistence).values():
					_keep(found, plan_of_it)
		if found.is_empty():
			return {}
		parts.append(found)
	if parts.size() == 1:
		return parts[0]
	var best: Array = parts.map(func(found): return _best(found))
	var result := {}
	for index in range(parts.size()):
		for start in parts[index]:
			var whole: Plan = parts[index][start]
			for other in range(parts.size()):
				if other == index:
					continue
				var joined: Plan = _joined(whole, best[other], start)
				if parts[other].has(start):
					var same: Plan = _joined(whole, parts[other][start], start)
					if same.worth > joined.worth:
						joined = same
				whole = joined
			_keep(result, whole)
	return result


static func _joined(a: Plan, b: Plan, start: int) -> Plan:
	var result := a.with(b)
	result.start = start
	return result


static func _best(plans: Dictionary) -> Plan:
	var result: Plan = null
	for start in plans:
		var found: Plan = plans[start]
		if result == null or found.worth > result.worth or found.worth == result.worth and start < result.start:
			result = found
	return result


static func _keep(plans: Dictionary, found: Plan) -> void:
	var held = plans.get(found.start)
	if held == null or found.worth > held.worth or found.worth == held.worth and found.acts.size() < held.acts.size():
		plans[found.start] = found
