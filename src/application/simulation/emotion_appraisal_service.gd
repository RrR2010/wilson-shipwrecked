class_name EmotionAppraisalService
extends RefCounted

## Appraises what Wilson perceived against what he wanted, expected and values,
## and raises short-lived emotions about a subject. Lasting effects go to the
## ledger, beliefs and, for another actor he blames, associations. It reads no
## World truth.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Novelty = preload("res://src/domain/cognition/novelty.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const AssociationImpact = preload("res://src/domain/cognition/association_impact.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")

## Calibration starts.
const FULL_HARM := 0.5
const FULL_RELIEF := 0.5
const FULL_EFFORT_TRIES := 3.0
## What he has seen happen this often surprises him no more.
const SURPRISES := 4
## Stake of losing or being kept from something he was only pursuing.
const PURSUED_STAKE := 0.5
const ASSOCIATION_SCALE := 0.5
const BLAME := -0.2
## Attachment from which a thing is something he values: more than one ordinary
## try leaves behind.
const VALUED_FROM := 0.2
## A hunch weaker than this angers nobody.
const SUSPICION_FROM := 0.3
## A feeling this strong is a moment he will remember.
const STRONG_FROM := 0.5
const SuspicionStore = preload("res://src/domain/cognition/suspicion_store.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const ExperienceRecorder = preload("res://src/application/simulation/experience_recorder.gd")

const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const FeltEquation = preload("res://src/domain/cognition/felt_equation.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const PLEASANT: Array[StringName] = [Emotion.BETTER_THAN_EXPECTED, Emotion.REACHED_AFTER_EFFORT, Emotion.DISCOVERED, Emotion.SAVOURED]
const STARTLING: Array[StringName] = [Emotion.UNEXPECTED_CHANGE]
## Of what one act did to his body, at most this many feelings, and none weaker.
const MOST_FELT := 3
const FELT_FROM := 0.2
## Whatever his body felt leaves at least a face.
const LEAST_SEEN := 0.25
## What any part of a work of his is worth to him.
const WORK_STAKE := 0.5
## Relief of a need this pressing always shows.
const EASED_FROM := 0.5
const EASED_LEAST := 0.32
const ANIMAL: StringName = &"animal"
## The emotions the code itself asks the table for.
const RELIEF: StringName = &"relief"
const ANGER: StringName = &"anger"
const FEAR: StringName = &"fear"

## Confronting it in vain so often vents it all the same.
const VAIN_BLOWS := 3
## One act that eases his body this much takes half of his anger.
const SOOTHED_FROM := 0.25
## What he is glad or proud of is sweeter for each vain try just before, to a point.
const SWEETER_PER_TRY := 0.15
const SWEETER_TRIES := 3

const SOURCE_ROLE: StringName = &"source"

var _emotions
var _content
var _beliefs
var _associations
var _drives
var _intentions
var _actor_role: StringName
var _projects
## AttentionStore: how often he saw such a thing and how his latest tries went. Null
## runs without them: then only the ledger's counts speak.
var _attention
## Strong moments of the step not yet collected (`take_moments`).
var _moments: Array = []
## subject key -> whether he had never seen that happen to its kind.
var _first: Dictionary = {}
## What is being appraised: {event, id, modality}.
var _source: Dictionary = {}
## FeltState, or null in content without a table of feelings.
var felt_state = null
## His state as this step found him, before it moved him.
var _state: Dictionary = {}
## Called with an act and its bindings: whether content lets that act answer a wrong done
## by a thing. Without it only acts that confront do.
var answers_a_wrong := Callable()
## How much sweeter what he now reached is for the tries before it.
var _sweeter := 1.0


func _init(emotions, content, beliefs, associations, drives, intention_store, actor_role: StringName = &"actor", projects = null, attention = null) -> void:
	_attention = attention
	assert(emotions != null and content != null and beliefs != null, "EmotionAppraisalService requires emotions, content and beliefs")
	assert(associations != null and drives != null and intention_store != null, "EmotionAppraisalService requires associations, drives and agenda")
	_emotions = emotions
	_content = content
	_beliefs = beliefs
	_associations = associations
	_drives = drives
	_intentions = intention_store
	_actor_role = actor_role
	_projects = projects


## `records` are the step's ExperienceRecorder entries: of his own acts and of
## harm that came to him, and `body_effects` what the rules did to his body by his own
## act (BodyEffect). Returns the emotions raised.
func appraise(perception_result, records: Array, elapsed: float, body_effects: Array = []) -> Array:
	_moments = []
	_emotions.advance(elapsed)
	_state = {} if felt_state == null else felt_state.read()
	var raised: Array = []
	var own: Array = records.filter(func(record): return record["lesson"].origin != Lesson.SUFFERED)
	var wrongs := {}
	for record in own:
		wrongs[record["lesson"]] = _confronted(record)
		_answer(record)
	var changed: Dictionary = {} if _attention == null else _appraise_changes(perception_result, raised, own)
	for record in records:
		_sweeter = 1.0
		_source = {"event": record["lesson"].event_type, "id": record["lesson"].execution_id, "modality": record["lesson"].modality}
		if record["lesson"].origin == Lesson.SUFFERED:
			_appraise_suffered(record, raised)
		else:
			_appraise_own(record, raised, changed, body_effects)
			_appraise_body(record, body_effects, raised)
		_sweeter = 1.0
		if wrongs.has(record["lesson"]):
			_vent(record, wrongs[record["lesson"]], changed)
	var believed = null
	for observed in perception_result.observed_events:
		var struck = observed.perceived_bindings.get(Responses.TARGET)
		if struck != null and struck.equals(RuntimeWorldRef.wilson()):
			_source = {"event": observed.event_type, "id": observed.execution_id, "modality": &"vision" if observed.modalities.is_empty() else observed.modalities[0]}
			var cause = observed.perceived_bindings.get(SOURCE_ROLE)
			_raise_on_event(Emotion.HURT, observed.event_type.value, -1, func(_rule): return 1.0, cause, raised,
				[cause, &"" if cause == null else BelievedWorld.of(_beliefs).kind_of(cause), &"", 0.0])
			# His own blow that came back at him is no new wrong, or the anger would never end.
			if cause == null or not wrongs.values().any(func(keys): return keys.any(func(key): return _is_anger_at(key, cause))):
				_blame(cause, raised)
		var actor = observed.perceived_bindings.get(_actor_role)
		if actor == null or actor.equals(RuntimeWorldRef.wilson()):
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		_source = {"event": observed.event_type, "id": observed.execution_id, "modality": &"vision" if observed.modalities.is_empty() else observed.modalities[0]}
		_appraise_other(observed, actor, believed, raised)
	return raised


## `completions` are works finished: {site, kind, action, effort}.
func appraise_completions(completions: Array) -> Array:
	var raised: Array = []
	_source = {}
	for done in completions:
		_raise(Emotion.REACHED_AFTER_EFFORT, minf(1.0, done["effort"] / FULL_EFFORT_TRIES), done["site"], raised,
			[done["site"], done["kind"], done["action"], 0.0])
	return raised


## `hunches` newly blame someone for a missing thing. A strong one about a known
## actor or the unseen presence, over a thing he cares about or pursues, raises a
## weaker emotion than seeing it would, and leaves no lasting association. A part he
## saw gone from a work is certain, only its cause is guessed: any guess of an actor,
## the presence or nature counts.
func appraise_suspicions(hunches: Array) -> Array:
	var raised: Array = []
	_source = {}
	for hunch in hunches:
		var lost: bool = hunch.anomaly == SuspicionStore.LOSS
		if not lost and (hunch.confidence < SUSPICION_FROM \
				or (hunch.cause != SuspicionStore.KNOWN_ACTOR and hunch.cause != SuspicionStore.UNSEEN_PRESENCE)):
			continue
		var association = _associations.get_association(hunch.subject)
		var stake: float = _valued(association)
		if _pursues(hunch.subject):
			stake = maxf(stake, PURSUED_STAKE)
		if lost:
			_raise(Emotion.LOST_WORK, maxf(stake, WORK_STAKE), hunch.subject, raised, [hunch.subject, BelievedWorld.of(_beliefs).kind_of(hunch.subject), &"", 0.0])
		if stake <= 0.0:
			continue
		# The presence and nature are no things in the world, so the emotion is about them by name.
		var about: Array = [null, hunch.cause, &"", 0.0] if hunch.actor == null \
				else [hunch.actor, BelievedWorld.of(_beliefs).kind_of(hunch.actor), &"", 0.0]
		_raise(Emotion.SUSPECTED, stake, hunch.actor, raised, about)
	return raised


## What he just did vents the emotions that called for it.
func _answer(record: Dictionary) -> void:
	var action = _content.get_action_definition_by_name(record["action"])
	if action == null:
		return
	for called in Responses.called_for(_emotions, _content, action, record["bindings"], record["kinds"]):
		if called[1] != Emotion.CONFRONT:
			_emotions.mark_answered(called[0])


## Keys of the emotions this act confronted someone or something over, as they were
## before it raised anything.
func _confronted(record: Dictionary) -> Array:
	var action = _content.get_action_definition_by_name(record["action"])
	if action == null or not record["lesson"].tried:
		return []
	return _emotions.active().filter(func(state):
		var definition = _content.get_emotion_definition(state.emotion)
		if definition == null or state.answered or not definition.calls_for(Emotion.CONFRONT, state.intensity()):
			return false
		if Responses.concerns(state, Emotion.CONFRONT, action, record["bindings"], record["kinds"]):
			return true
		return action.confronts != null and state.subject != null and record["bindings"].has(Responses.TARGET) \
				and record["bindings"].get_subject(Responses.TARGET).equals(state.subject)
	).map(func(state): return state.key())


## He is rid of it when it gave way or he has tried often enough, and a relief of his
## body takes half of every such feeling, whoever it is about.
func _vent(record: Dictionary, wrongs: Array, changed: Dictionary) -> void:
	var event = null if record["lesson"].event_type == null else _content.get_event_definition(record["lesson"].event_type)
	for state in _emotions.active():
		if not wrongs.has(state.key()):
			continue
		var gave_way: bool = (event != null and event.sends_off) or (state.subject != null and changed.has(state.subject.key()))
		if not gave_way:
			var action = _content.get_action_definition_by_name(record["action"])
			if not action.responses.has(Emotion.CONFRONT) and not (answers_a_wrong.is_valid() and answers_a_wrong.call(action, record["bindings"])):
				continue
			if _emotions.count_blow(state) < VAIN_BLOWS:
				continue
		_emotions.mark_answered(state)
		_emotions.halve(state)
	var boredom: Array = _content.need_set().boredom_ids()
	if record["relief"].keys().any(func(need_id): return not boredom.has(need_id) and float(record["relief"][need_id]) >= SOOTHED_FROM - 0.0001):
		for state in _emotions.active():
			var definition = _content.get_emotion_definition(state.emotion)
			if definition != null and definition.responses.has(Emotion.CONFRONT):
				_emotions.halve(state)


func _appraise_own(record: Dictionary, raised: Array, changed: Dictionary, body_effects: Array) -> void:
	var alone: bool = not record["bindings"].has(Responses.TARGET)
	# What he savours needs no thing: it is then about what he did.
	var about: Array = [null, record["action"], record["action"], 0.0] if alone \
			else [record["bindings"].get_subject(Responses.TARGET), record["kinds"].get(Responses.TARGET, &""), record["action"], 0.0]
	# What relieves a need is savoured as much as it relieves it.
	var enjoyed := 0.0
	for need_id in record["relief"]:
		enjoyed += float(record["relief"][need_id])
	var savour := 1.0 if record["relief"].is_empty() else minf(1.0, enjoyed / FULL_RELIEF)
	_raise_on_event(Emotion.SAVOURED, record["outcome"], -1, func(_rule): return savour, about[0], raised, about, record.get("fresh", 1.0))
	_raise_on_event(Emotion.HURT, record["outcome"], -1, func(_rule): return minf(1.0, float(record["harm"]) / FULL_HARM), about[0], raised, about)
	if alone:
		return
	var target = record["bindings"].get_subject(Responses.TARGET)
	var kind: StringName = record["kinds"].get(Responses.TARGET, &"")
	var action: StringName = record["action"]
	var harm: float = record["harm"]
	# What a rule did to his body is felt by the table (_appraise_body), not here.
	var by_rule: float = 0.0 if _content.feelings == null else body_effects.reduce(func(total, one):
		return total + BodyEffect.harm(one), 0.0)
	if harm > by_rule + 0.0001:
		# Fear is about the kind: whatever else looks like it frightens him too.
		_raise(Emotion.HARM_EXPECTED, minf(1.0, harm / FULL_HARM), target, raised, [null, kind, action, harm])
	var times: int = record["times"]
	var ended = null if record["lesson"].event_type == null else _content.get_event_definition(record["lesson"].event_type)
	var mishap: bool = ended != null and ended.mishap
	var got: bool = not mishap and changed.values().any(func(subject): return record["bindings"].role_names().any(
		func(role): return record["bindings"].get_subject(role).equals(subject)))
	var effort := 0
	if _attention != null:
		# What counts is how often in a row, and only while nothing came of it.
		var what: String = AttentionStore.try_of(action, record["bindings"])
		if got or not _comes_to_nothing(record["outcome"]):
			effort = _attention.end_tries(what)
			_sweeter = 1.0 + SWEETER_PER_TRY * mini(effort, SWEETER_TRIES)
			times = 0
		elif record["lesson"].tried:
			times = _attention.count_try(what)
		if got and record["lesson"].tried:
			if effort > 0:
				_raise(Emotion.REACHED_AFTER_EFFORT, minf(1.0, effort / FULL_EFFORT_TRIES), target, raised, [target, kind, action, 0.0],
					maxf(record.get("fresh", 1.0), minf(1.0, effort / FULL_EFFORT_TRIES)))
			if record["new"] or _first_change(target, changed):
				_raise(Emotion.DISCOVERED, 1.0, target, raised, [target, kind, action, 0.0])
	var failed_stake := func(rule: Dictionary) -> float:
		return maxf(_bodily_pressure(), minf(1.0, (times - rule["after"] + 1) / FULL_EFFORT_TRIES))
	_raise_on_event(Emotion.GOAL_FAILED, record["outcome"], times, failed_stake, target, raised, [target, kind, action, 0.0],
		maxf(record.get("fresh", 1.0), minf(1.0, times / FULL_EFFORT_TRIES)))
	var felt := 0.0
	for need_id in record["relief"]:
		felt += float(record["relief"][need_id])
	_appraise_relief(record, raised, about)
	# A laugh out of what went wrong is no success.
	if felt <= 0.0 or mishap:
		return
	var lesson = record["lesson"]
	if lesson.unexpected_relief():
		_raise(Emotion.BETTER_THAN_EXPECTED, minf(1.0, felt / FULL_RELIEF) * lesson.relief_surprise(), target, raised, [target, kind, action, 0.0],
			maxf(record.get("fresh", 1.0), lesson.relief_surprise()))
	# What it took him is what came to nothing just before, not all he ever missed.
	var strove: int = record["failures"] if _attention == null else effort
	if strove > 0:
		_raise(Emotion.REACHED_AFTER_EFFORT, minf(1.0, strove / FULL_EFFORT_TRIES), target, raised, [target, kind, action, 0.0],
			maxf(record.get("fresh", 1.0), minf(1.0, strove / FULL_EFFORT_TRIES)))


## What pressed on his body and does so less now eases him, the more the worse off he is.
func _appraise_relief(record: Dictionary, raised: Array, about: Array) -> void:
	if _content.feelings == null or not _content.feelings.emotions.has(RELIEF):
		return
	var boredom: Array = _content.need_set().boredom_ids()
	for need_id in record["relief"]:
		var before: float = _drives.value(need_id) + float(record["relief"][need_id])
		if boredom.has(need_id) or before < EASED_FROM:
			continue
		var found: Array = FeltEquation.emotions(_content.feelings,
			[{"effect": BodyEffect.NEED, "amount": -float(record["relief"][need_id]) * before, "surprise": 1.0}], _state).filter(
			func(one): return one.emotion == RELIEF)
		_feel(RELIEF, maxf(EASED_LEAST, 0.0 if found.is_empty() else found[0].intensity), raised, about)
		return


## What his own act did to his body moves him by the table of feelings.
func _appraise_body(record: Dictionary, body_effects: Array, raised: Array) -> void:
	if _content.feelings == null or body_effects.is_empty() or not record["lesson"].tried:
		return
	var target = record["bindings"].get_subject(Responses.TARGET) if record["bindings"].has(Responses.TARGET) else null
	var kind: StringName = record["kinds"].get(Responses.TARGET, &"")
	var hurt := 0.0
	var felt: Array = []
	for one in body_effects:
		var before: int = 0 if _attention == null else _attention.see("felt:%s|%s|%s" % [one.effect, record["action"], kind])
		felt.append({"effect": one.effect, "amount": one.amount, "surprise": Novelty.worth_left(before)})
		hurt += BodyEffect.harm(one)
	var found: Array = FeltEquation.emotions(_content.feelings, felt, _state)
	for index in mini(MOST_FELT, found.size()):
		# The strongest is felt however weak: every effect on him leaves a face.
		if index == 0 or found[index].intensity >= FELT_FROM:
			var is_fear: bool = found[index].emotion == FEAR
			_feel(found[index].emotion, maxf(found[index].intensity, LEAST_SEEN if index == 0 else 0.0), raised,
				[null if is_fear and kind != &"" else target, kind if kind != &"" else record["action"], record["action"], hurt if is_fear else 0.0])


static func _is_anger_at(key: String, cause) -> bool:
	return key.begins_with("%s|%s|" % [ANGER, cause.sort_key()])


## A blow angers him at whose fault it is: more the worse off he is.
func _blame(cause, raised: Array) -> void:
	if cause == null or _content.feelings == null or not _content.feelings.emotions.has(ANGER):
		return
	var kind: StringName = BelievedWorld.of(_beliefs).kind_of(cause)
	var definition = null if kind == &"" else _content.get_entity_definition(DomainId.entity_type(kind))
	var agent: StringName = ANIMAL if definition != null and definition.has_category(DomainId.category(ANIMAL)) else &"thing"
	var intensity := FeltEquation.one_emotion(_content.feelings, ANGER, {FeltEquation.BAD: FeltEquation.gain(_content.feelings, FeltEquation.BAD, _state)}, _state, agent)
	if intensity >= FELT_FROM:
		_feel(ANGER, intensity, raised, [cause, kind, &"", 0.0])


## Raises an emotion the table worked out, as strong as it says.
func _feel(emotion: StringName, intensity: float, raised: Array, about: Array) -> void:
	if about[0] == null and about[1] == &"":
		return
	var state = _emotions.raise(emotion, Emotion.FELT, intensity, _content.get_emotion_definition(emotion).fade_seconds, about[0], about[1], about[2], about[3])
	if not raised.has(state):
		raised.append(state)
	if about[0] != null and intensity >= STRONG_FROM:
		_moments.append({"emotion": emotion, "appraisal": Emotion.FELT, "intensity": minf(1.0, intensity), "subject": about[0], "harm": about[3], "source": _source})


## Content ties the disappointment of a try to what came of it.
func _comes_to_nothing(outcome: StringName) -> bool:
	return _content.emotion_definitions().any(func(definition):
		return definition.appraisals.get(Emotion.GOAL_FAILED, {"events": []})["events"].has(outcome))


## Everything he sees change at once: how little of that he has seen before is how much
## it surprises him, less what he counted on of his own act. Returns subject key -> what changed.
func _appraise_changes(perception_result, raised: Array, own: Array) -> Dictionary:
	var result := {}
	_first = {}
	var believed = BelievedWorld.of(_beliefs)
	for observed in perception_result.observed_events:
		var definition = _content.get_event_definition(observed.event_type)
		var subject = observed.perceived_bindings.get(Responses.TARGET)
		if definition == null or not definition.sudden or subject == null:
			continue
		var source = observed.perceived_bindings.get(SOURCE_ROLE)
		var unforeseen := 1.0 - _counted_on(own, subject, source)
		if subject.equals(RuntimeWorldRef.wilson()):
			# What happened to him startles him about its cause, and he never meant it.
			unforeseen = 1.0
			if source == null:
				continue
			subject = source
			source = null
		var kind: StringName = believed.kind_of(subject)
		var before: int = _attention.see("%s|%s" % [observed.event_type.value, kind])
		result[subject.key()] = subject
		_first[subject.key()] = before == 0
		if source != null:
			result[source.key()] = source
			_first[source.key()] = before == 0
		_source = {"event": observed.event_type, "id": observed.execution_id, "modality": &"vision" if observed.modalities.is_empty() else observed.modalities[0]}
		if before < SURPRISES:
			_raise(Emotion.UNEXPECTED_CHANGE, 1.0, subject, raised, [subject, kind, &"", 0.0], Novelty.worth_left(before) * unforeseen)
	return result


## How sure he was that his own act would bring about such a change to this thing, or to
## what comes from the other: the surest of what it then gave.
static func _counted_on(own: Array, subject, source) -> float:
	var result := 0.0
	for record in own:
		var bindings = record["bindings"]
		if not record["lesson"].tried or not bindings.role_names().any(func(role):
				return bindings.get_subject(role).equals(subject) or (source != null and bindings.get_subject(role).equals(source))):
			continue
		for effect in record["lesson"].effects:
			if effect["occurred"] and String(effect["effect"]).begins_with(ExperienceLedger.GIVES):
				result = maxf(result, effect["expected"])
	return clampf(result, 0.0, 1.0)


func _first_change(subject, changed: Dictionary) -> bool:
	return changed.has(subject.key()) and _first[subject.key()]


## Harm that came to him: fear of each perceived cause, of its kind when he
## knows it. With none perceived he is just frightened.
func _appraise_suffered(record: Dictionary, raised: Array) -> void:
	var harm: float = record["harm"]
	var stake := minf(1.0, harm / FULL_HARM)
	var roles: Array = record["bindings"].role_names()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	if roles.is_empty():
		_raise(Emotion.HARM_EXPECTED, stake, null, raised, [null, ExperienceRecorder.UNKNOWN_CAUSE, &"", harm])
	for role in roles:
		var cause = record["bindings"].get_subject(role)
		var kind: StringName = record["kinds"].get(role, &"")
		_raise(Emotion.HARM_EXPECTED, stake, cause, raised, [cause if kind == &"" else null, kind, &"", harm])


## Another actor's act: blame it for what was taken or for what kept him from it.
func _appraise_other(observed, actor, believed, raised: Array) -> void:
	var event: StringName = observed.event_type.value
	var roles: Array = observed.perceived_bindings.keys()
	roles.sort_custom(func(a, b): return String(a) < String(b))
	for role in roles:
		var thing = observed.perceived_bindings[role]
		if role == _actor_role or thing.equals(RuntimeWorldRef.wilson()):
			continue
		var association = _associations.get_association(thing)
		var attachment: float = _valued(association)
		var pursued := _pursues(thing)
		var about: Array = [actor, believed.kind_of(actor), &"", 0.0]
		var before := raised.size()
		if attachment > 0.0 or pursued:
			var stake := maxf(attachment, PURSUED_STAKE if pursued else 0.0)
			_raise_on_event(Emotion.LOST_VALUED, event, 1, func(_rule): return stake, actor, raised, about)
		if pursued:
			var stake := maxf(PURSUED_STAKE, _bodily_pressure())
			_raise_on_event(Emotion.GOAL_BLOCKED, event, -1, func(_rule): return stake, actor, raised, about)
		if raised.size() > before:
			_associations.apply_impact(AssociationImpact.new(actor, BLAME, 0.0, 1.0, observed.execution_id))


## Raises every emotion this appraisal feeds. `about` is [subject, kind, action, harm].
## `zest` is how much of it is left for him: what he knows by heart moves him less, down
## to nothing, unless it surprised him or cost him something.
func _raise(appraisal: StringName, stake: float, felt_about, raised: Array, about: Array, zest: float = 1.0) -> void:
	for definition in _content.emotion_definitions():
		if definition.appraisals.has(appraisal):
			_apply(definition, appraisal, stake, felt_about, raised, about, zest)


## As _raise, for appraisals content ties to events. A negative `times` skips the
## repetition an own attempt needs.
func _raise_on_event(appraisal: StringName, event: StringName, times: int, stake: Callable, felt_about, raised: Array, about: Array, zest: float = 1.0) -> void:
	for definition in _content.emotion_definitions():
		var rule = definition.appraisals.get(appraisal)
		if rule == null or not rule["events"].has(event) or (times >= 0 and times < rule["after"]):
			continue
		_apply(definition, appraisal, stake.call(rule), felt_about, raised, about, zest)


func _apply(definition, appraisal: StringName, stake: float, felt_about, raised: Array, about: Array, zest: float) -> void:
	var association = null if felt_about == null else _associations.get_association(felt_about)
	var valence: float = 0.0 if association == null else float(association["valence"])
	var pleasant: bool = PLEASANT.has(appraisal)
	var scale := 1.0 + ASSOCIATION_SCALE * maxf(0.0, valence if pleasant else -valence)
	var intensity: float = definition.appraisals[appraisal]["intensity"] * (0.5 + 0.5 * clampf(stake, 0.0, 1.0)) * scale * clampf(zest, 0.0, 1.0)
	if pleasant and definition.responses.has(Emotion.CELEBRATE):
		intensity *= _sweeter
	if _content.feelings != null:
		# His state makes the same thing more or less to him.
		intensity *= FeltEquation.gain(_content.feelings, FeltEquation.GOOD if pleasant else (FeltEquation.SURPRISE if STARTLING.has(appraisal) else FeltEquation.BAD), _state)
	var state = _emotions.raise(definition.id, appraisal, intensity, definition.fade_seconds, about[0], about[1], about[2], about[3])
	if not raised.has(state):
		raised.append(state)
	if felt_about != null and intensity >= STRONG_FROM:
		_moments.append({
			"emotion": definition.id, "appraisal": appraisal, "intensity": minf(1.0, intensity), "subject": felt_about, "harm": about[3],
			"source": _source,
		})


## The strong moments since the last call, in order: {emotion, appraisal, intensity,
## subject, harm, source}. `source` tells the perceived occurrence, and is empty for
## what he only worked out.
func take_moments() -> Array:
	var result := _moments
	_moments = []
	return result


## His attachment to the thing; 0 while it is not yet something he values.
func _valued(association) -> float:
	var attachment: float = 0.0 if association == null else float(association["attachment"])
	return attachment if attachment >= VALUED_FROM - Rules.COMPARISON_EPSILON else 0.0


func _pursues(thing) -> bool:
	var held: Array = _intentions.wants()
	if _intentions.has_current():
		held.append(_intentions.current())
	if _projects != null:
		# The site of a work he has not given up.
		for instance in _projects.instances():
			if instance.lifecycle != ProjectInstance.Lifecycle.ABANDONED:
				held.append({"bindings": instance.subject_bindings})
	return held.any(func(entry): return entry.bindings.role_names().any(
		func(role): return entry.bindings.get_subject(role).equals(thing)
	))


func _bodily_pressure() -> float:
	var boredom: Array = _content.need_set().boredom_ids()
	var result := 0.0
	for need_id in _drives.need_ids():
		if not boredom.has(need_id):
			result = maxf(result, _drives.pressure(need_id))
	return result
