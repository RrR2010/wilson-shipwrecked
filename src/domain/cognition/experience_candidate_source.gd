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
const Planner = preload("res://src/domain/cognition/activity_planner.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const Evaluator = preload("res://src/domain/cognition/believed_requirement_evaluator.gd")
const RequirementPredicate = preload("res://src/domain/actions/requirement_predicate.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")
const EmotionDefinition = preload("res://src/domain/content/emotion_definition.gd")
const OneStepConsequence = preload("res://src/domain/cognition/one_step_consequence.gd")
const LessonConsequences = preload("res://src/domain/cognition/lesson_consequences.gd")

## GUARDS_AND_CALIBRATION.md §11.1
const MAX_SUBJECTS := 12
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
func _init(beliefs, ledger, drives, content, self_state, random, curiosity: float, risk_tolerance: float, actor_role: StringName = &"actor", emotions = null, body = null, associations = null, habits = null) -> void:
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
	_planner = Planner.new(content, beliefs, self_state, actor_role)


func generate(_perception_result = null) -> Array:
	if memo != null:
		_consequence.keep_uses()
	var believed = _believed()
	var evaluator = Evaluator.new(believed, _self_state, _actor_role)
	var result: Array = []
	var present = null if memo == null else memo.get("present")
	if present == null:
		present = _planner.at_hand(believed)
		if memo != null:
			memo["present"] = present
	var subjects: Array = Planner.rotate(present, MAX_SUBJECTS, _random.decision_number)
	for action in _content.action_definitions():
		var resolution = _resolution_of(action.id)
		if resolution == null or _uncalled(action):
			continue
		var roles: Array = action.roles.filter(func(role): return role != _actor_role)
		var offered: Array = _offered(action, resolution, roles, subjects, evaluator)
		offered.append_array(_answers(action, resolution, roles, believed, evaluator, offered, present))
		for planned in offered:
			result.append(_candidate(action, planned[0], planned[1], believed))
	return result


func _believed():
	if memo == null:
		return BelievedWorld.new(_beliefs)
	if not memo.has("believed"):
		memo["believed"] = BelievedWorld.new(_beliefs)
	return memo["believed"]


## The bindings of one act with their steps, within the caps of this decision.
func _offered(action, resolution, roles: Array, subjects: Array, evaluator) -> Array:
	var key: String = "" if memo == null else "offered|%s|%d" % [action.id.value, _random.decision_number]
	if memo != null and memo.has(key):
		return memo[key].duplicate()
	var plans: Array = []
	for bindings in _bindings(action, roles, subjects, evaluator):
		var plan = _plan(action, resolution, bindings, evaluator)
		if plan != null:
			plans.append([bindings, plan])
	var offered: Array = Planner.rotate(plans, MAX_BINDINGS_PER_ACTION, _random.decision_number)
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
	for resolution in _content.action_resolution_definitions():
		if resolution.action_id.equals(action_id) and resolution.installs_slot == null:
			found = resolution
			break
	if memo != null:
		memo[action_id] = found
	return found


## Distinct subjects per role; a subject that could not complete a plan in a role,
## whatever fills the others, takes none of that role's places.
func _bindings(action, roles: Array, subjects: Array, evaluator) -> Array:
	var result: Array = [RoleBinding.new()]
	for role in roles:
		var fillers: Array = []
		for subject in subjects:
			var probe = RoleBinding.new()
			probe.bind(role, subject)
			if not _rules_out(action.requirements, probe, evaluator):
				fillers.append(subject)
		fillers = Planner.rotate(fillers, MAX_FILLERS_PER_ROLE, _random.decision_number)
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
	var unknown := 1.0 if own == null else 1.0 / (1.0 + float(own.total()) / float(maxi(1, own.outcomes.size())))
	_add(reasons, Rules.Term.CURIOSITY, Rules.curiosity_value(_curiosity, unknown), &"curiosity", &"unknown", {"unknown": unknown})
	var fetches := steps.size() - 1
	var tiredness := Planner.tiredness(_drives, _body)
	# Sight reaches only what is around him, so no walking distance is believed here.
	var effort := Rules.effort_value(0.0, fetches, tiredness)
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

	var candidate = WorthCandidate.new(
		DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, action.id.value), bindings, rung, reasons
	)
	candidate.steps = steps
	if memo != null:
		_built[key] = candidate
	return candidate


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
	for need_id in _drives.need_ids():
		var need_pressure := Rules.pressure(_drives.urgency(need_id))
		if need_pressure <= 0.0:
			continue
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
		var share := Rules.deficit_share(_drives.value(need_id), drop)
		var value := Rules.need_relief(need_pressure, share, chance)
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
