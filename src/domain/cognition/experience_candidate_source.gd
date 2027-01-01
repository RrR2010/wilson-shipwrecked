class_name ExperienceCandidateSource
extends "res://src/domain/cognition/decision_candidate_source.gd"

## The one generic source for the ledger and attempt rows of
## DOMAIN_OPERATIONS.md §13. It reads Wilson's beliefs, his own needs and hands,
## his ledger and the authored actions; it never reads World truth about other
## things and names no object. The only chaining is gathering: when the only
## thing missing is that he holds a participant, up to three fetches precede the act
## (ActivityPlanner).

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const LocationMemory = preload("res://src/domain/cognition/location_memory.gd")
const Relevance = preload("res://src/domain/cognition/subject_relevance.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const SiteFunctions = preload("res://src/domain/world/site_functions.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const OneStepConsequence = preload("res://src/domain/cognition/one_step_consequence.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const LessonConsequences = preload("res://src/domain/cognition/lesson_consequences.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const PART_TRIES := 3
## An odd act tempts by curiosity and by this much of his boredom, and not at all once
## his body asks for ODD_NEED (GUARDS_AND_CALIBRATION.md §11.20).
const ODD_BOREDOM := 0.25
const ODD_NEED := 0.6
const MAX_SUBJECTS := Relevance.TOTAL
const MAX_FILLERS_PER_ROLE := 4
const MAX_BINDINGS_PER_ACTION := 6
## A hunch this strong makes an untried act seem alike, and one this strong
## predicts its effect well enough to make it familiar.
const SIMILAR_HUNCH := 0.10
const FAMILIAR_HUNCH := Rules.FAMILIAR_HUNCH
## A habit this strong makes its act a routine while its need presses.
const HABIT_FROM := 0.2
## Shares of the liking term (GUARDS_AND_CALIBRATION.md §11.9).
const HABIT_LIKING := 0.20
const ASSOCIATION_LIKING := 0.15

## Role of what he only walks to before an act.
const TOWARD: StringName = &"toward"

var _beliefs
var _ledger
var _drives
var _content
var _self_state
var _random
var _curiosity: float
var _risk_tolerance: float
var _actor_role: StringName
## EmotionStore and Wilson's body, read only; null runs without them.
var _emotions
var _body
var _consequence
## AssociationStore and HabitStore, read only; null runs without liking.
var _associations
var _habits
var _planner
var _memory
## CurrentIntentionStore and ProjectStore, read only; null runs without them.
var _agenda
var _projects
## AttentionStore, read only: how his latest tries went; null where he does not mind.
var _attention
## [resolution, action, assembly, slot name -> action roles] of the authored acts
## that put a thing together, from the sealed content, derived on first use.
var _makings = null
## EnvironmentState, read only: the light he sees by; null where it says nothing.
var environment = null
var _evaluator = null
## kind -> true of the things at hand at the decision under way
var _present_kinds: Dictionary = {}
## subject key -> what he last saw hanging from it (ActivityPlanner.hanging)
var _hanging: Dictionary = {}
## subject key -> why the last decision considered it (SubjectRelevance).
var last_selection: Dictionary = {}
## Null in the game. An offline evaluator that asks about many states may set a
## Dictionary: what depends only on his beliefs, hands, ledger facts, content and
## the decision number is then kept in it. It is reconstructible, never authority,
## and may be shared only while those do not change; needs, body, traits, emotions,
## habits and associations may.
var memo = null
## With a memo: candidates already built by this source. One source then answers
## for one unchanging state.
var _built: Dictionary = {}
## With a memo: action id -> present subjects an emotion calls for, by this source.
var _called: Dictionary = {}


## `self_state` answers `holds(subject, relation_name)`; `random` is the run's
## persisted decision counter, used only to rotate which subjects the caps skip.
## `agenda` and `projects` only say what is on his mind.
func _init(beliefs, ledger, drives, content, self_state, random, curiosity: float, risk_tolerance: float, actor_role: StringName = &"actor", emotions = null, body = null, associations = null, habits = null, agenda = null, projects = null, attention = null) -> void:
	_attention = attention
	assert(beliefs != null and ledger != null and drives != null, "ExperienceCandidateSource requires Wilson's own state")
	assert(content != null and self_state != null and random != null, "ExperienceCandidateSource requires content, self state and run random")
	_beliefs = beliefs
	_ledger = ledger
	_drives = drives
	_content = content
	_self_state = self_state
	_random = random
	_curiosity = clampf(curiosity, 0.0, 1.0)
	_risk_tolerance = clampf(risk_tolerance, 0.0, 1.0)
	_actor_role = actor_role
	_emotions = emotions
	_body = body
	_consequence = OneStepConsequence.new(ledger, drives, content, actor_role)
	_associations = associations
	_habits = habits
	_agenda = agenda
	_projects = projects
	_planner = Planner.new(content, beliefs, self_state, actor_role)
	_memory = LocationMemory.new(beliefs)


func generate(_perception_result = null) -> Array:
	if memo != null:
		_consequence.keep_uses()
	var believed = _believed()
	var evaluator = Evaluator.new(believed, _self_state, _actor_role, _content.composition)
	_evaluator = evaluator
	var result: Array = []
	var present = null if memo == null else memo.get("present")
	if present == null:
		present = _planner.at_hand(believed)
		if memo != null:
			memo["present"] = present
	_present_kinds = {}
	for subject in present:
		_present_kinds[believed.kind_of(subject)] = true
	_hanging = _planner.hanging(believed)
	# action id -> {subject key -> true}: what relieves a pressing need by that act
	var serving := {}
	var subjects: Array = _considered(present, believed, evaluator, serving)
	var picked: String = "" if memo == null else "%s|%s" % [last_selection.keys(), serving]
	for action in _content.action_definitions():
		var resolution = _resolution_of(action.id)
		if resolution == null or _uncalled(action):
			continue
		var roles: Array = action.roles.filter(func(role): return role != _actor_role)
		var offered: Array = _offered(action, resolution, roles, subjects, evaluator, serving.get(action.id.value, {}), picked)
		offered.append_array(_answers(action, resolution, roles, believed, evaluator, offered, present))
		for planned in offered:
			var candidate = _candidate(action, planned[0], planned[1], believed)
			if not candidate.odd or _may_be_odd():
				result.append(candidate)
	return result


## What a planner asks about his surroundings (BackwardPlanner), as this source
## sees them for one decision.
func surroundings() -> Dictionary:
	var believed = _believed()
	var placed: bool = _planner.own_point() != null
	return {
		"evaluator": Evaluator.new(believed, _self_state, _actor_role, _content.composition),
		"present": _planner.at_hand(believed), "hung": _planner.hung(believed),
		"firmness": func(subject): return _firmness_in(subject, believed) if placed else 1.0,
		"hope": _hope,
		"possible": func(action): return _resolution_of(action.id) != null and action.bodiless_causes.is_empty(),
		"daylight": &"" if environment == null else environment.daylight_phase,
		"seconds": _seconds_of,
	}


## How long an offer with the acts that come after it may take him, by where he
## remembers things: the walk, and what each act lasts. The ways after it are not known.
func _seconds_of(offer, further: Array) -> float:
	var metres: float = _planner.walk_distance(offer.bindings, offer.steps)
	var result: float = metres / _content.movement.walk if _content.movement != null else metres
	for step in offer.steps:
		if step.resolution_id != &"":
			result += _content.get_action_resolution_definition(step.resolution_id).duration
	for action_id in further:
		var resolution = _resolution_of(DomainId.action(action_id))
		result += 0.0 if resolution == null else resolution.duration
	return result


func _believed():
	if memo == null:
		return BelievedWorld.of(_beliefs)
	if not memo.has("believed"):
		memo["believed"] = BelievedWorld.of(_beliefs)
	return memo["believed"]


## The bindings of one act with their steps, within the caps of this decision.
func _offered(action, resolution, roles: Array, subjects: Array, evaluator, first: Dictionary, picked: String) -> Array:
	var key: String = "" if memo == null else "offered|%s|%d|%s" % [action.id.value, _random.decision_number, picked]
	if memo != null and memo.has(key):
		return memo[key].duplicate()
	var plans: Array = []
	for bindings in _bindings(action, roles, subjects, evaluator, first):
		var plan = _plan(action, resolution, bindings, evaluator)
		if plan != null:
			plans.append([bindings, plan])
	# A plan made wholly of things kept for this act is not lost to the cap.
	var kept := func(planned): return _all_in(planned[0], first)
	var offered: Array = Relevance.keep_then_rotate(plans, kept, MAX_BINDINGS_PER_ACTION, _random.decision_number) \
			if plans.any(kept) else Planner.rotate(plans, MAX_BINDINGS_PER_ACTION, _random.decision_number)
	if memo != null:
		memo[key] = offered.duplicate()
	return offered


func _plan(action, resolution, bindings, evaluator):
	if memo == null:
		return _planner.steps_for(action, resolution, bindings, evaluator)
	var key: String = "plan|%s|%s" % [action.id.value, bindings.stable_key()]
	if not memo.has(key):
		memo[key] = _planner.steps_for(action, resolution, bindings, evaluator)
	return memo[key]


## The things this decision considers. Which got in, and why, stays in
## `last_selection`; `serving` receives the acts by which a thing kept for a need
## relieves it, and the acts that things kept together are for, so that no later
## cap drops them.
func _considered(present: Array, believed, evaluator, serving: Dictionary) -> Array:
	if present.size() <= MAX_SUBJECTS:
		last_selection = Relevance.choose(present, [], [], [], _random.decision_number)
		return present
	var relieving := {}  # need id -> [[need id, worth, turn, subject, action id]]
	var acts := {}  # subject key -> {action id -> true}
	for found in _relievers(present, believed, evaluator):
		relieving.get_or_add(found[0], []).append(found)
		acts.get_or_add(found[3].key(), {})[found[4]] = true
	var needs: Array = relieving.keys()
	needs.sort_custom(func(a, b):
		if _drives.urgency(a) != _drives.urgency(b):
			return _drives.urgency(a) > _drives.urgency(b)
		return String(a) < String(b))
	var by_need: Array = []
	for need_id in needs:
		var ranked: Array = relieving[need_id]
		# Best first; equals take turns.
		ranked.sort_custom(func(a, b): return a[2] < b[2] if a[1] == b[1] else a[1] > b[1])
		var subjects: Array = []
		for found in ranked:
			if not subjects.has(found[3]):
				subjects.append(found[3])
		by_need.append([need_id, subjects])
	var groups: Array = _goal_groups(by_need, acts, present, believed, evaluator) \
			+ _making_groups(present, believed, evaluator) + _hanging_groups(present)
	last_selection = Relevance.choose(
		present, by_need, _on_his_mind(present, believed), _untried(present, believed), _random.decision_number, groups,
		_nearest(present))
	for group in groups:
		var together: Array = group[1] + ([] if group[0] == null else [group[0]])
		if together.all(func(subject): return last_selection.has(subject.key())):
			for subject in together:
				serving.get_or_add(group[2], {})[subject.key()] = true
	for subject_key in last_selection:
		if String(last_selection[subject_key]).begins_with(Relevance.NEED):
			for action_id in acts[subject_key]:
				serving.get_or_add(action_id, {})[subject_key] = true
	return present.filter(func(subject): return last_selection.has(subject.key()))


## The things he remembers a point for, the nearest first; none without points.
func _nearest(present: Array) -> Array:
	var from = _planner.own_point()
	if from == null:
		return []
	var ranked: Array = []
	for subject in present:
		var entry = _beliefs.location_entry(subject)
		if entry != null and entry.point != null:
			ranked.append([from.distance_squared_to(entry.point), subject.sort_key(), subject])
	ranked.sort_custom(func(a, b): return a[1] < b[1] if a[0] == b[0] else a[0] < b[0])
	return ranked.map(func(found): return found[2])


## [goal, the other things the act needs, action id] for the best relievers of each
## need: a thing for every other role, or, where none fills it, the parts of a
## thing he could make that would.
func _goal_groups(by_need: Array, acts: Dictionary, present: Array, believed, evaluator) -> Array:
	var result: Array = []
	for turn in range(Relevance.PLACES_NEED):
		for ranked in by_need:
			if turn >= ranked[1].size():
				continue
			var goal = ranked[1][turn]
			for action_id in acts[goal.key()]:
				var action = _content.get_action_definition(DomainId.action(action_id))
				var group = _group_for(action, goal, present, believed, evaluator)
				if group != null and not result.has(group):
					result.append(group)
	return result


func _group_for(action, goal, present: Array, believed, evaluator):
	var roles: Array = action.roles.filter(func(role): return role != _actor_role)
	if roles.size() < 2:
		return null
	var bindings = RoleBinding.new()
	bindings.bind(Responses.TARGET, goal)
	var members: Array = []
	var missing: Array = []
	for role in roles:
		if role == Responses.TARGET:
			continue
		var fillers: Array = present.filter(func(subject):
			if subject.equals(goal) or members.has(subject):
				return false
			var probe = RoleBinding.new()
			probe.bind(role, subject)
			return not _rules_out(action.requirements, probe, evaluator))
		if fillers.is_empty():
			missing.append(role)
			continue
		var filler = Planner.rotate(fillers, 1, _random.decision_number)[0]
		bindings.bind(role, filler)
		members.append(filler)
	if missing.is_empty():
		return null if _plan(action, _resolution_of(action.id), bindings, evaluator) == null else [goal, members, action.id.value]
	# One missing thing at most is made; what it must show is what the act asks of it.
	if missing.size() > 1:
		return null
	var prefix := String(missing[0]) + "."
	var wanted: Array = FeatureCues.required_labels(action.requirements).keys() \
			.filter(func(label): return label.begins_with(prefix)) \
			.map(func(label): return StringName(label.trim_prefix(prefix)))
	for making in _making_acts():
		if not wanted.all(func(capability): return making[2].slots.any(
				func(slot): return slot.provided_capabilities.any(func(id): return id.value == capability))):
			continue
		var parts: Array = _parts_to_make(making, wanted, present, believed, evaluator)
		if not parts.is_empty():
			# The goal's act waits for the thing, so what is kept together is for the making.
			return [goal, members + parts, making[1].id.value]
	return null


## [thing, [], action id] for each act he believes brings down what hangs from it.
func _hanging_groups(present: Array) -> Array:
	var result: Array = []
	if _hanging.is_empty():
		return result
	for action in _content.action_definitions():
		if _ledger.predict(action.id.value, ExperienceLedger.BRINGS_DOWN, [HunchTable.BASE]) < FAMILIAR_HUNCH:
			continue
		for subject in present:
			if _hanging.has(subject.key()):
				result.append([subject, [], action.id.value])
	return result


## [null, parts, action id] for each thing he could put together and has none of;
## for each one he has, [null, it and what it works on, action id].
func _making_groups(present: Array, believed, evaluator) -> Array:
	var result: Array = []
	for making in _making_acts():
		var host: StringName = making[2].host.value
		var made: Array = present.filter(func(subject): return believed.kind_of(subject) == host)
		if not made.is_empty():
			result.append_array(_use_groups(Planner.rotate(made, 1, _random.decision_number)[0], present, believed, evaluator))
			continue
		var parts: Array = _parts_to_make(making, [], present, believed, evaluator)
		if not parts.is_empty():
			result.append([null, parts, making[1].id.value])
	return result


## A thing he put together is of no use alone: per act it can be the tool of, it
## and a thing to use it on.
func _use_groups(tool, present: Array, believed, evaluator) -> Array:
	var result: Array = []
	for action in _content.action_definitions():
		var roles: Array = action.roles.filter(func(role): return role != _actor_role)
		if roles.size() != 2 or not roles.has(Responses.TARGET) or _resolution_of(action.id) == null:
			continue
		var role: StringName = roles[0] if roles[1] == Responses.TARGET else roles[1]
		var probe = RoleBinding.new()
		probe.bind(role, tool)
		if _rules_out(action.requirements, probe, evaluator):
			continue
		var targets: Array = present.filter(func(subject):
			if subject.equals(tool):
				return false
			var aimed = RoleBinding.new()
			aimed.bind(Responses.TARGET, subject)
			return not _rules_out(action.requirements, aimed, evaluator))
		if targets.is_empty():
			continue
		var target = Planner.rotate(targets, 1, _random.decision_number)[0]
		probe.bind(Responses.TARGET, target)
		if _plan(action, _resolution_of(action.id), probe, evaluator) != null:
			result.append([null, [tool, target], action.id.value])
	return result


## One thing per slot the act fills, making a whole plan, or nothing. `wanted`
## are capabilities the finished thing must have, shown by the part that lends each.
## Parts that together are more than he can hold give way to the next ones.
func _parts_to_make(making: Array, wanted: Array, present: Array, believed, evaluator) -> Array:
	for turn in PART_TRIES:
		var parts := _parts_in_turn(making, wanted, present, believed, evaluator, _random.decision_number + turn)
		if not parts.is_empty():
			return parts
	return []


func _parts_in_turn(making: Array, wanted: Array, present: Array, believed, evaluator, turn: int) -> Array:
	var action = making[1]
	var bindings = RoleBinding.new()
	var parts: Array = []
	for slot in making[2].slots:
		for role in making[3].get(slot.id.value, []):
			var lent: Array = slot.provided_capabilities.filter(func(id): return wanted.has(id.value))
			var fillers: Array = present.filter(func(subject):
				if parts.has(subject) or not lent.all(func(id): return believed.property_value(subject, id.value) == true):
					return false
				var component = RoleBinding.new()
				component.bind(&"component", subject)
				if evaluator.evaluate(slot.accepted_component_predicate, component) != Evaluator.Truth.TRUE:
					return false
				var probe = RoleBinding.new()
				probe.bind(role, subject)
				return not _rules_out(action.requirements, probe, evaluator))
			if fillers.is_empty():
				return []
			var filler = Planner.rotate(fillers, 1, turn)[0]
			bindings.bind(role, filler)
			parts.append(filler)
	return [] if _plan(action, making[0], bindings, evaluator) == null else parts


func _making_acts() -> Array:
	if _makings == null:
		_makings = []
		for resolution in _content.action_resolution_definitions():
			for outcome in resolution.outcomes:
				for effect in outcome.effects:
					if effect.kind != ActionEffect.Kind.ASSEMBLE:
						continue
					var assembly = _content.get_assembly_definition(effect.semantic_id)
					if not assembly.keeps_host:
						_makings.append([resolution, _content.get_action_definition(resolution.action_id), assembly, effect.value])
	return _makings


## What makes him want to put this thing together: it is not at hand, and using
## one did something for a need that presses.
func _tool_motives(action) -> Array:
	for making in _making_acts():
		var made: StringName = making[2].host.value
		if making[1].id.equals(action.id) and not _present_kinds.has(made):
			return _consequence.tool_motives(made, _present_kinds)
	return []


func _all_in(bindings, kept: Dictionary) -> bool:
	return bindings.role_names().all(func(role): return kept.has(bindings.get_subject(role).key()))


## need id -> how sure he is of where to answer it: 1 with a thing at hand that
## relieves it, at once or one step later. One that promises less than `hoped`, the
## share of a need that a look elsewhere may relieve, counts only for that much of an
## answer: a last sip does not end the search for water.
func known_answers(hoped: float) -> Dictionary:
	var believed = _believed()
	var result := {}
	for found in _relievers(_planner.at_hand(believed), believed, Evaluator.new(believed, _self_state, _actor_role, _content.composition)):
		var enough := minf(1.0, found[1] / maxf(hoped * _drives.pressure(found[0]), 0.0001))
		var bindings = RoleBinding.new()
		bindings.bind(Responses.TARGET, found[3])
		result[found[0]] = maxf(result.get(found[0], 0.0), firmness_of(found[3]) * enough * _hope(found[4], bindings))
	return result


## How firmly he holds where a thing is. A landmark stays where it is; where
## content has no points he has no walk to misremember.
func firmness_of(subject) -> float:
	return 1.0 if _planner.own_point() == null else _firmness_in(subject, _believed())


func _firmness_in(subject, believed) -> float:
	var kind: StringName = believed.kind_of(subject)
	var definition = null if kind == &"" else _content.get_entity_definition(DomainId.entity_type(kind))
	return 1.0 if definition != null and definition.landmark else _memory.firmness(subject)


## True when an act on something is one he believes relieves this need, and no act
## that needs nothing does: what there is to go and look for.
func answered_by_an_act_on_something(need_id: StringName) -> bool:
	var effect := ExperienceLedger.FEELS + String(need_id)
	var on_things := false
	for action in _content.action_definitions():
		if _ledger.hunches_of(action.id.value).any(func(line): return line.effect == effect):
			if action.roles.size() == 1:
				return false
			on_things = true
	return on_things


## [need id, worth] of what a thing he cannot see would do for his needs.
func wanted_for(subject) -> Array:
	var believed = _believed()
	var evaluator = Evaluator.new(believed, _self_state, _actor_role, _content.composition)
	var best := {}
	for action in _content.action_definitions():
		if not action.roles.has(Responses.TARGET) or _resolution_of(action.id) == null or not action.bodiless_causes.is_empty():
			continue
		var bindings = RoleBinding.new()
		bindings.bind(Responses.TARGET, subject)
		if _rules_out(action.requirements, bindings, evaluator):
			continue
		for found in _need_worth(action, bindings, believed, action.roles.size() == 2):
			best[found[0]] = maxf(found[1], best.get(found[0], 0.0))
	var needs: Array = best.keys()
	needs.sort_custom(func(a, b): return String(a) < String(b))
	return needs.map(func(need_id): return [need_id, best[need_id]])


## [need id, worth, turn, subject, action id] per bodily need that presses, for
## each thing he believes relieves it, at once or one step later.
func _relievers(present: Array, believed, evaluator) -> Array:
	var boredom: Array = _content.need_set().boredom_ids()
	var pressing: Array = _drives.need_ids().filter(func(need_id):
		return not boredom.has(need_id) and _drives.pressure(need_id) > 0.0)
	if pressing.is_empty():
		return []
	var felt: Array = pressing.map(func(need_id): return ExperienceLedger.FEELS + String(need_id))
	var result: Array = []
	for action in _content.action_definitions():
		var roles: Array = action.roles.filter(func(role): return role != _actor_role)
		var resolution = _resolution_of(action.id)
		if resolution == null or roles.is_empty() or not action.bodiless_causes.is_empty():
			continue
		var effects: Array = _ledger.hunches_of(action.id.value).map(func(line): return line.effect)
		var direct: bool = roles.size() == 1 and effects.any(func(effect): return felt.has(effect))
		var indirect: bool = roles.has(Responses.TARGET) and effects.any(func(effect):
			return effect.begins_with(ExperienceLedger.GIVES) \
					and _consequence.useful(StringName(effect.trim_prefix(ExperienceLedger.GIVES)), pressing))
		if not direct and not indirect:
			continue
		var role: StringName = roles[0] if direct else Responses.TARGET
		for index in range(present.size()):
			var bindings = RoleBinding.new()
			bindings.bind(role, present[index])
			# Alone in an act of one thing it must make a whole plan.
			if _rules_out(action.requirements, bindings, evaluator) \
					or (roles.size() == 1 and _plan(action, resolution, bindings, evaluator) == null):
				continue
			var turn := posmod(index - _random.decision_number, present.size())
			for found in _need_worth(action, bindings, believed, direct):
				result.append([found[0], found[1], turn, present[index], action.id.value])
	return result


## [need id, worth] of the bodily reasons this act on this thing would carry.
func _need_worth(action, bindings, believed, direct: bool) -> Array:
	var key := "" if memo == null else "%s|%s" % [action.id.value, bindings.stable_key()]
	var known: Dictionary = _known_about(key, action, bindings, believed)
	var reasons: Array = []
	if direct:
		_add_need_reasons(reasons, action.id.value, known)
	for motive in _consequence.motives(action.id.value, known.kinds, known.cues, bindings, believed):
		_add(reasons, Rules.Term.BODILY_NEED, motive.value, &"consequence", motive.need, motive.detail)
	return reasons.filter(func(reason): return reason.term == Rules.Term.BODILY_NEED) \
			.map(func(reason): return [reason.key, reason.value])


## [subject, why] of what an emotion, a want or a project is about, the
## strongest emotion first.
func _on_his_mind(present: Array, believed) -> Array:
	var result: Array = []
	if _emotions != null:
		var states: Array = _emotions.active()
		states.sort_custom(func(a, b):
			return a.key() < b.key() if a.intensity() == b.intensity() else a.intensity() > b.intensity())
		for state in states:
			var about: Array = present.filter(func(subject):
				return believed.kind_of(subject) == state.kind if state.subject == null else subject.equals(state.subject))
			for subject in Planner.rotate(about, 1, _random.decision_number):
				result.append([subject, &"concern:emotion"])
	if _agenda != null:
		var wants: Array = _agenda.wants()
		wants.sort_custom(func(a, b): return a.key() < b.key() if a.strength == b.strength else a.strength > b.strength)
		for want in wants:
			_add_bound(result, present, want.bindings, &"concern:want")
	if _projects != null:
		for instance in _projects.instances():
			if instance.lifecycle == ProjectInstance.Lifecycle.ACTIVE:
				_add_bound(result, present, instance.subject_bindings, &"concern:project")
	return result


func _add_bound(result: Array, present: Array, bindings, why: StringName) -> void:
	for role in bindings.role_names():
		var bound = bindings.get_subject(role)
		if present.any(func(subject): return subject.equals(bound)):
			result.append([bound, why])


## Things of a kind he has never tried anything with.
func _untried(present: Array, believed) -> Array:
	var tried := {}
	for entry in _ledger.entries():
		for role in entry.kinds:
			tried[entry.kinds[role]] = true
	return present.filter(func(subject): return not tried.has(believed.kind_of(subject)))


## An act aimed at a bodiless cause is no option until an emotion calls for it.
func _uncalled(action) -> bool:
	return not action.bodiless_causes.is_empty() \
			and (_emotions == null or Responses.called_for(_emotions, _content, action, RoleBinding.new(), {}).is_empty())


## What an emotion calls for is never lost to the caps: the act on its subject.
func _answers(action, resolution, roles: Array, believed, evaluator, offered: Array, present: Array) -> Array:
	var result: Array = []
	if _emotions == null or roles != [Responses.TARGET] or not Responses.may_call_for(_emotions, _content, action):
		return result
	var seen := {}
	for planned in offered:
		seen[planned[0].stable_key()] = true
	for planned in _called_for_present(action, resolution, believed, evaluator, present):
		if not seen.has(planned[0].stable_key()):
			result.append(planned)
	return result


## [bindings, plan] of the act on each present subject an emotion calls for. It
## does not depend on the decision number.
func _called_for_present(action, resolution, believed, evaluator, present: Array) -> Array:
	if memo != null and _called.has(action.id.value):
		return _called[action.id.value]
	var result: Array = []
	for subject in present:
		var target: Array = _target(subject, believed)
		var bindings = target[0]
		if Responses.called_for(_emotions, _content, action, bindings, target[1]).is_empty():
			continue
		var plan = _plan(action, resolution, bindings, evaluator)
		if plan != null:
			result.append([bindings, plan])
	if memo != null:
		_called[action.id.value] = result
	return result


## [bindings, kinds] of an act on one subject.
func _target(subject, believed) -> Array:
	var key: String = "" if memo == null else "target|" + String(subject.key())
	if memo != null and memo.has(key):
		return memo[key]
	var bindings = RoleBinding.new()
	bindings.bind(Responses.TARGET, subject)
	var result := [bindings, {Responses.TARGET: believed.kind_of(subject)}]
	if memo != null:
		memo[key] = result
	return result


func _resolution_of(action_id):
	if memo != null and memo.has(action_id):
		return memo[action_id]
	var found = null
	var action = _content.get_action_definition(action_id)
	for resolution in [] if action.aside or action.leisure else _content.action_resolution_definitions():
		if resolution.action_id.equals(action_id) and resolution.installs_slot == null:
			found = resolution
			break
	if memo != null:
		memo[action_id] = found
	return found


## Distinct subjects per role; a subject that could not complete a plan in a role,
## whatever fills the others, takes none of that role's places.
func _bindings(action, roles: Array, subjects: Array, evaluator, first: Dictionary) -> Array:
	var result: Array = [RoleBinding.new()]
	for role in roles:
		var fillers: Array = []
		for subject in subjects:
			var probe = RoleBinding.new()
			probe.bind(role, subject)
			if not _rules_out(action.requirements, probe, evaluator):
				fillers.append(subject)
		fillers = Relevance.keep_then_rotate(fillers, func(subject): return first.has(subject.key()),
				MAX_FILLERS_PER_ROLE, _random.decision_number)
		var next: Array = []
		for partial in result:
			for subject in fillers:
				if partial.role_names().any(func(bound): return partial.get_subject(bound).equals(subject)):
					continue
				var binding = partial.duplicate_binding()
				binding.bind(role, subject)
				next.append(binding)
		result = next
	return result


## True when the bound roles already keep the requirement from being TRUE, which a
## plan needs: a condition about them alone that is false or unknown stays so
## whatever fills the others. Holding is left out: fetching can change it.
func _rules_out(predicate, bindings, evaluator) -> bool:
	var assumed := {}
	for held in evaluator.actor_relations(predicate):
		assumed["%s|%s" % held] = true
	return _never_true(predicate, bindings, evaluator, assumed)


func _never_true(predicate, bindings, evaluator, assumed: Dictionary) -> bool:
	var fails := func(child): return _never_true(child, bindings, evaluator, assumed)
	match predicate.kind:
		RequirementPredicate.Kind.ALL_OF:
			return predicate.children.any(fails)
		RequirementPredicate.Kind.ANY_OF:
			return predicate.children.all(fails)
		RequirementPredicate.Kind.NOT:
			# Taking a thing up never makes true what asks that he does not hold it.
			return _is_settled(predicate.children[0], bindings) and evaluator.evaluate(predicate, bindings) != Evaluator.Truth.TRUE
	return _is_settled(predicate, bindings) and evaluator.evaluate(predicate, bindings, assumed) != Evaluator.Truth.TRUE


## Every role the condition speaks of is bound, the actor's aside.
func _is_settled(predicate, bindings) -> bool:
	for role in [predicate.role_name, predicate.other_role_name]:
		if role != &"" and role != _actor_role and not bindings.has(role):
			return false
	return predicate.children.all(func(child): return _is_settled(child, bindings))


func _candidate(action, bindings, steps: Array, believed):
	var key := ""
	if memo != null:
		key = "%s|%s" % [action.id.value, bindings.stable_key()]
		if _built.has(key):
			return _built[key]
	var known: Dictionary = _known_about(key, action, bindings, believed)
	var kinds: Dictionary = known.kinds
	var own = known.own
	var cues: Array = known.cues
	var rung: int = known.rung

	var reasons: Array = []
	_add_need_reasons(reasons, action.id.value, known)
	# Beside a direct relief of the same need only the stronger counts.
	for motive in _consequence.motives(action.id.value, kinds, cues, bindings, believed, known.gives):
		_add(reasons, Rules.Term.BODILY_NEED, motive.value, &"consequence", motive.need, motive.detail)
	for motive in _tool_motives(action):
		_add(reasons, Rules.Term.BODILY_NEED, motive.value, &"tool", motive.need, motive.detail)
	# What hangs there tempts him for as long as he thinks this brings it down.
	var tempting := 0.0
	for role in bindings.role_names():
		if _hanging.has(bindings.get_subject(role).key()):
			tempting = _ledger.chance(action.id.value, kinds, ExperienceLedger.BRINGS_DOWN, cues)
			for motive in _consequence.bringing_down_motives(action.id.value, kinds, tempting, cues, _hanging[bindings.get_subject(role).key()]):
				_add(reasons, Rules.Term.BODILY_NEED, motive.value, &"bringing_down", motive.need, motive.detail)
	var unknown := 1.0 if own == null else 1.0 / (1.0 + float(own.total()) / float(maxi(1, own.outcomes.size())))
	if tempting > unknown:
		_add(reasons, Rules.Term.CURIOSITY, Rules.curiosity_value(_curiosity, tempting), &"curiosity", &"hanging", {"chance": tempting})
	else:
		_add(reasons, Rules.Term.CURIOSITY, Rules.curiosity_value(_curiosity, unknown), &"curiosity", &"unknown", {"unknown": unknown})
	var fetches := steps.size() - 1
	var tiredness := Planner.tiredness(_drives, _body)
	var metres: float = _planner.walk_distance(bindings, steps)
	var effort := Rules.effort_value(metres, fetches, tiredness, _planner.full_distance())
	# Going after someone costs a tired body more than shouting from where he is.
	if not action.at_range and action.responses.has(EmotionDefinition.CONFRONT):
		effort = minf(Rules.TERM_MAX[Rules.Term.EFFORT], effort + Rules.EFFORT_TIRED * tiredness)
	_add(reasons, Rules.Term.EFFORT, effort, &"effort", &"effort", {"fetches": fetches, "tiredness": tiredness})
	var harm: float = known.harm
	var dread = null if _emotions == null else Responses.threatening(_emotions, action, bindings, kinds)
	var fear: float = 0.0
	if dread != null:
		harm = maxf(harm, dread.harm)
		fear = dread.intensity()
	if harm > 0.0:
		var detail := {"believed_harm": harm}
		if fear > 0.0:
			detail["fear"] = fear
		_add(reasons, Rules.Term.DANGER, Rules.danger_value(harm, _risk_tolerance, fear), &"ledger", &"harm", detail)
	_add_liking(reasons, bindings)
	var habit := _habit_strength(action.id.value, bindings)
	if habit > 0.0:
		_add(reasons, Rules.Term.LIKING, habit * HABIT_LIKING, &"habit", &"habit", {"strength": habit})
		rung = Rules.Rung.ROUTINE
	if _emotions != null:
		for called in Responses.called_for(_emotions, _content, action, bindings, kinds):
			var state = called[0]
			_add(reasons, Rules.Term.EMOTION, Rules.emotion_value(state.intensity(), 1.0), &"emotion", StringName(state.key()), {
				"emotion": state.emotion, "response": called[1], "intensity": state.intensity(),
			})
			# Acting on an emotion takes no reach; doing it again keeps its own rung.
			if called[1] != EmotionDefinition.REPEAT:
				rung = Rules.Rung.ROUTINE

	# Nobody falls asleep out of interest: only a need puts him to it.
	if action.asleep:
		reasons = reasons.filter(func(reason): return not Rules.OPTIONAL_TERMS.has(reason.term))
	var odd: bool = action.looks_fit != null and _evaluator.evaluate(action.looks_fit, bindings) != Evaluator.Truth.TRUE
	if odd:
		reasons = _odd_reasons(reasons, unknown)
		# How seldom it comes to him is counted (AttentionStore.ODD_APART), so the draw
		# need not make it rare a second time.
		rung = Rules.Rung.SIMILAR
	_weigh_by_memory(reasons, bindings)
	_weigh_by_nearness(reasons, metres)
	_weigh_by_tries(reasons, action.id.value, bindings)
	var made = _made_for_rest(believed) if action.asleep and bindings.role_names().is_empty() else null
	if made != null:
		bindings = bindings.duplicate_binding()
		bindings.bind(TOWARD, made)
		steps = [ActivityStep.move(TOWARD)] + steps
		var walk := Rules.effort_value(_planner.walk_distance(bindings, steps), 0, 0.0, _planner.full_distance())
		_add(reasons, Rules.Term.EFFORT, minf(walk, Rules.TERM_MAX[Rules.Term.EFFORT] - effort), &"distance", &"walk", {})
	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, action.id.value), bindings, rung, reasons
	)
	candidate.steps = steps
	candidate.goals = _goals(reasons, rung, metres)
	candidate.odd = odd
	if memo != null:
		_built[key] = candidate
	return candidate


## Only at ease does he do what makes no sense, and not one such act after another.
func _may_be_odd() -> bool:
	var boredom: Array = _content.need_set().boredom_ids()
	return (_attention == null or _attention.since_odd >= AttentionStore.ODD_APART) \
			and not _drives.need_ids().any(func(need_id): return not boredom.has(need_id) and _drives.value(need_id) >= ODD_NEED)


## No need asks for an odd act: whoever does it is curious or bored.
func _odd_reasons(reasons: Array, unknown: float) -> Array:
	var result: Array = reasons.filter(func(reason): return reason.term in [Rules.Term.EFFORT, Rules.Term.DANGER, Rules.Term.LIKING])
	_add(result, Rules.Term.CURIOSITY, Rules.curiosity_value(_curiosity, unknown), &"curiosity", &"unknown", {"unknown": unknown})
	for need_id in _content.need_set().boredom_ids():
		_add(result, Rules.Term.BOREDOM_RELIEF, ODD_BOREDOM * _drives.pressure(need_id) * unknown, &"novelty", need_id, {})
	return result


## The nearest site he believes finished that is made to rest at, where it is worth the
## walk; null for sleeping where he is.
func _made_for_rest(believed):
	var from = _planner.own_point()
	if from == null or not SiteFunctions.offered(_content, SiteFunctions.RESTS):
		return null
	var best = null
	var nearest := INF
	for subject in believed.known_subjects():
		var numbers: Dictionary = SiteFunctions.believed_at(believed, _content, subject, SiteFunctions.RESTS)
		var last = null if numbers.is_empty() else _beliefs.location_entry(subject)
		if last == null or last.missing or last.point == null:
			continue
		var metres: float = from.distance_to(last.point)
		if metres <= numbers[&"draws"] and metres < nearest:
			nearest = metres
			best = subject
	return best


## The needs this act goes on relieving: a familiar way, with nothing far to walk to.
func _goals(reasons: Array, rung: int, metres: float) -> Array[StringName]:
	var result: Array[StringName] = []
	if rung > Rules.Rung.FAMILIAR or (_content.attention != null and metres > _content.attention.nearby_metres):
		return result
	for reason in reasons:
		if reason.term == Rules.Term.BODILY_NEED and not result.has(reason.key):
			result.append(reason.key)
	return result


## What an act would do for him counts for as much as he trusts that the things
## are still where he saw them.
func _weigh_by_memory(reasons: Array, bindings) -> void:
	var firmness := 1.0
	for role in bindings.role_names():
		firmness = minf(firmness, firmness_of(bindings.get_subject(role)))
	if firmness >= 1.0:
		return
	for index in range(reasons.size()):
		var reason = reasons[index]
		if reason.term in [Rules.Term.BODILY_NEED, Rules.Term.BOREDOM_RELIEF, Rules.Term.CURIOSITY]:
			var detail: Dictionary = reason.detail.duplicate()
			detail["firmness"] = firmness
			reasons[index] = reason.with_value(reason.value * firmness, detail)


func _hope(action: StringName, bindings) -> float:
	return 1.0 if _attention == null else _attention.hope(action, bindings)


## What came to nothing several times in a row lately promises less for a while, so
## that he looks elsewhere before he insists.
func _weigh_by_tries(reasons: Array, action: StringName, bindings) -> void:
	var hope := _hope(action, bindings)
	if hope >= 1.0:
		return
	for index in range(reasons.size()):
		var reason = reasons[index]
		if reason.term in [Rules.Term.BODILY_NEED, Rules.Term.BOREDOM_RELIEF, Rules.Term.CURIOSITY]:
			var detail: Dictionary = reason.detail.duplicate()
			detail["hope"] = hope
			reasons[index] = reason.with_value(reason.value * hope, detail)


## Mere interest in a thing thins out with the way to it; a need does not.
func _weigh_by_nearness(reasons: Array, metres: float) -> void:
	if _content.attention == null or metres <= 0.0:
		return
	var nearness: float = 0.0 if metres == INF else 1.0 / (1.0 + metres / _content.attention.nearby_metres)
	for index in range(reasons.size()):
		var reason = reasons[index]
		if reason.term in [Rules.Term.BOREDOM_RELIEF, Rules.Term.CURIOSITY]:
			var detail: Dictionary = reason.detail.duplicate()
			detail["nearness"] = nearness
			reasons[index] = reason.with_value(reason.value * nearness, detail)


## What he holds about one act with these participants; no need, body, trait or
## emotion of his enters it.
func _known_about(key: String, action, bindings, believed) -> Dictionary:
	var memo_key := "known|%s" % key
	if memo != null and memo.has(memo_key):
		return memo[memo_key]
	var kinds := {}
	for role in bindings.role_names():
		kinds[role] = believed.kind_of(bindings.get_subject(role))
	var own = _ledger.entry(action.id.value, kinds)
	var cues: Array = FeatureCues.derive(action, bindings, believed, _content, _actor_role)
	var rung: int = Rules.Rung.NEW
	if own != null:
		rung = Rules.Rung.FAMILIAR
	elif action.expressive:
		# Only his own try with this kind makes it less than a whim.
		rung = Rules.Rung.WHIM
	elif _ledger.has_hunch(action.id.value, cues, FAMILIAR_HUNCH):
		rung = Rules.Rung.FAMILIAR
	elif _ledger.has_hunch(action.id.value, cues, SIMILAR_HUNCH):
		rung = Rules.Rung.SIMILAR
	var known := {
		"kinds": kinds, "own": own, "cues": cues, "rung": rung,
		"harm": _believed_harm(action.id.value, kinds, own, cues),
		# need id -> chance, filled as needs press; thing shown -> chance likewise
		"chances": {}, "gives": null if memo == null else {},
	}
	if memo != null:
		memo[memo_key] = known
	return known


func _add(reasons: Array, term: int, value: float, source: StringName, key: StringName, detail: Dictionary) -> void:
	if value > 0.0:
		reasons.append(WorthReason.new(term, value, source, key, detail))


## Pressure x share of the deficit removed x believed chance it works. The chance
## is his hunch from what he perceives, weighed as one try beside his own with
## these kinds; the size is what he felt with them, else what the hunch expects.
func _add_need_reasons(reasons: Array, action: StringName, known: Dictionary) -> void:
	var own = known.own
	var boredom: Array = _content.need_set().boredom_ids()
	var definition = _content.get_action_definition_by_name(action)
	var by_light: float = 1.0 if environment == null or definition == null else definition.daylight.get(environment.daylight_phase, 1.0)
	for need_id in _drives.need_ids():
		var need_pressure: float = _drives.pressure(need_id)
		if need_pressure <= 0.0:
			continue
		# Bored, an act he never tried is worth trying for that alone.
		if own == null and _content.boredom != null and boredom.has(need_id):
			_add(reasons, Rules.Term.BOREDOM_RELIEF, need_pressure * _content.boredom.untried, &"novelty", need_id, {})
		var effect := ExperienceLedger.FEELS + String(need_id)
		var chance: float = known.chances.get(need_id, -1.0)
		if chance < 0.0:
			chance = _ledger.chance(action, known.kinds, effect, known.cues)
			known.chances[need_id] = chance
		if chance <= 0.0:
			continue
		var felt: Array = [0, 0.0, 0, 0.0] if own == null else own.relief.get(need_id, [0, 0.0, 0, 0.0])
		var drop: float = felt[1] / felt[2] if felt[2] > 0 else _ledger.hunch_size(action, effect)
		drop = maxf(drop, felt[3])
		var share := Rules.deficit_share(_drives.value(need_id), drop, _drives.calm_below(need_id))
		var value := minf(1.0, Rules.need_relief(need_pressure, share, chance) * by_light)
		var term: int = Rules.Term.BODILY_NEED
		if boredom.has(need_id):
			term = Rules.Term.BOREDOM_RELIEF
			value *= 1.0 if own == null else own.freshness()
		_add(reasons, term, value, &"knowledge" if felt[0] == 0 else &"ledger", need_id, {"chance": chance, "share": share})


## What he likes or dislikes among the participants; the strongest feeling speaks.
func _add_liking(reasons: Array, bindings) -> void:
	if _associations == null:
		return
	var valence := 0.0
	for role in bindings.role_names():
		var held = _associations.get_association(bindings.get_subject(role))
		if held != null and absf(held["valence"]) > absf(valence):
			valence = held["valence"]
	if valence != 0.0:
		reasons.append(WorthReason.new(
			Rules.Term.LIKING, valence * ASSOCIATION_LIKING, &"association", &"association", {"valence": valence}
		))


## The strongest habit for this act among the needs pressing now; 0 when none.
func _habit_strength(action: StringName, bindings) -> float:
	if _habits == null or _habits.is_empty():
		return 0.0
	var intention = DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, action)
	var result := 0.0
	for need_id in _drives.need_ids():
		if _drives.value(need_id) <= DriveState.PRESSING_EXIT:
			continue
		var held = _habits.get_habit(LessonConsequences.need_cue(need_id), intention, bindings)
		if held != null and held["strength"] >= HABIT_FROM:
			result = maxf(result, held["strength"])
	return result


## Chance it does harm x how much it did.
func _believed_harm(action: StringName, kinds: Dictionary, own, cues: Array) -> float:
	var chance: float = _ledger.chance(action, kinds, ExperienceLedger.HURTS, cues)
	if chance <= 0.0:
		return 0.0
	var size: float = _ledger.hunch_size(action, ExperienceLedger.HURTS) if own == null or own.harm_count == 0 \
			else own.harm_total / float(own.harm_count)
	return chance * size
