class_name AttentionService
extends RefCounted

## Paces Wilson: what he did plays out, he takes in how it ended, reacts to it as much
## as it matters, and only then decides what is next. It counts time in the simulation,
## so a run without a picture has the same pauses; a picture only shows them.
##
## Reactions come from the emotions raised, so they follow what he expected and
## learned, never which thing it was.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")
const DriveState = preload("res://src/domain/cognition/drive_state.gd")
const FirstEncounter = preload("res://src/domain/cognition/first_encounter.gd")

## A feeling weaker than this does not show.
const SHOWS_FROM := 0.3
## A feeling from here on makes him stop on his way.
const STOPS_FROM := 0.45
## A feeling older than this belongs to something before.
const FRESH_SECONDS := 2.5
## What hurt or frightened him does not hold him where he is.
const ALARM_SHARE := 0.35
## A feeling that drives him on, after his first reaction, takes this share of its time.
const SECOND_SHARE := 0.6
## What he has seen happen this often no longer stops him on his way.
const WATCHED_BEFORE := 3
## A body that presses this hard leaves him this share of the time for it.
const PRESSED_FROM := 0.7
const PRESSED_SHARE := 0.5
## A result he knew of earns a look from this surprise on, in full at 1.
const SURPRISED_FROM := 0.5
## A result he had counted on this much earns half a look the first time.
const GOOD_GUESS := 0.5
## A look shorter than this is no look at all.
const SHORTEST_LOOK := 0.4
## He stops for a new thing within this share of what counts as nearby.
const NEAR_SHARE := 0.6
## A need shows for so long, then he looks about for so long.
const SIGN_SECONDS := 2.0
const SIGN_LOOK_SECONDS := 2.0
## A need below this is calm: it may show again, and leaves room for a pause.
const CALM_BELOW := 0.45
## One act that eases a need this much leaves him a pause, at least so long and longer
## the dreamier he is.
const EASED_FROM := 0.25
const PAUSE_SECONDS := 6.0
const PAUSE_DREAMY_SECONDS := 2.0

var _store
var _happenings
var _content
var _intentions
var _beliefs
var _drives
var _traits
var _executor
var _emotions
## Where he is, and what a thing is like to him; without them nothing strikes him as new.
var _self_state
var _likeness
## DreamService, or null: what a pause brings to mind.
var dreams = null


## The new thing he comes upon in this step, until its moments are given.
var _facing = null
## The get-up owed by the activity that just ended, until this step's moments are given.
var _rise: Dictionary = {}
## The act that just ended, until this step's moments are given.
var _done: StringName = &""


func _init(store, happenings, content, intentions, beliefs, drives, traits, executor, emotions, self_state = null, likeness = null) -> void:
	assert(store != null and happenings != null and content != null, "AttentionService requires its owners and content")
	assert(content.attention != null, "AttentionService requires the content's pace")
	_store = store
	_happenings = happenings
	_content = content
	_intentions = intentions
	_beliefs = beliefs
	_drives = drives
	_traits = traits
	_executor = executor
	_emotions = emotions
	_self_state = self_state
	_likeness = likeness


## Time passes for all of it, before anything else in the step.
func advance(elapsed: float) -> void:
	_store.advance(elapsed)
	if _store.watching != null and _happenings.left(_store.watching) <= 0.0:
		_store.watching = null


## True while something holds him where he is.
func holds() -> bool:
	return _store.moment() != null


## Notes what he sees begin to happen. Returns true when it is still new to him.
func notice(perception) -> bool:
	var result := false
	var believed = null
	for observed in perception.observed_events:
		var definition = _content.get_event_definition(observed.event_type)
		var subject = observed.perceived_bindings.get(Responses.TARGET)
		if definition == null or subject == null or not (definition.sudden or definition.unfolds > 0.0):
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		if _happenings.left(subject) > 0.0:
			_store.watching = subject
			result = result or _store.seen(seen_key(observed.event_type.value, believed.kind_of(subject))) <= WATCHED_BEFORE
	return _comes_upon(perception) or result


## Whether he is now near something unlike what he knows and free to stop for it. What
## he sees from afar waits until he passes by. A body that presses hard cuts it all.
func _comes_upon(perception) -> bool:
	if _self_state == null or _likeness == null:
		return false
	var believed = null
	for evidence in perception.evidence:
		var subject = evidence.claim.subject
		if subject.kind != RuntimeWorldRef.Kind.ENTITY:
			continue
		if believed == null:
			believed = BelievedWorld.of(_beliefs)
		var kind: StringName = believed.kind_of(subject)
		if kind != &"" and not _store.has_met("faced|%s" % kind):
			_store.see_strange(subject)
	if _pressed():
		_store.encounter = null
		return false
	if _store.strange.is_empty() or holds() or _executor.is_acting() or _store.encounter_age < AttentionStore.ENCOUNTER_APART:
		return false
	# Nor does he stop for it while something else makes him angry or curious: that comes first.
	if _emotions.active().any(func(state): return not state.answered and (_calls_for(state, Emotion.CONFRONT) or _calls_for(state, Emotion.EXAMINE))):
		return false
	var here = _self_state.point()
	for subject in _store.strange.duplicate():
		var where = _beliefs.location_entry(subject)
		if here == null or where == null or where.point == null or here.distance_to(where.point) > _content.attention.nearby_metres * NEAR_SHARE:
			continue
		_store.strange.erase(subject)
		believed = BelievedWorld.of(_beliefs)
		if _store.meet("faced|%s" % believed.kind_of(subject)) > 0:
			continue
		var traits: Dictionary = FirstEncounter.traits_of(_likeness.signature(subject, believed))
		var strangeness: float = FirstEncounter.strangeness(traits, _store.has_met)
		for name in traits:
			_store.meet(name)
		if strangeness < FirstEncounter.STOPS_FROM:
			continue
		_store.come_upon(subject if strangeness > FirstEncounter.TRIES_FROM else null)
		_facing = subject
		return true
	return false


## What this step's tries showed him, kept until the activity ends: how much of a look
## at it he owes. `recorded` are the step's ExperienceRecorder entries.
func learned(recorded: Array) -> void:
	for entry in recorded:
		if entry["lesson"].origin != Lesson.SUFFERED:
			_store.regard = maxf(_store.regard, regard_of(entry))
		if _needs_that_show().any(func(definition): return float(entry["relief"].get(definition.id, 0.0)) >= EASED_FROM - 0.0001):
			_store.eased = true


## A first try and a result never seen before are taken in; what went as it always
## does is not, and he goes straight on.
static func regard_of(entry: Dictionary) -> float:
	var lesson = entry["lesson"]
	if entry["times"] == 1 and entry["failures"] == 0:
		var guessed: bool = lesson.effects.any(func(effect): return effect["occurred"] and effect["expected"] >= GOOD_GUESS)
		return 0.5 if guessed else 1.0
	if entry["new"]:
		return 1.0
	# Surprise wears off with a result that keeps coming.
	return clampf((absf(lesson.surprise()) - SURPRISED_FROM) / (1.0 - SURPRISED_FROM), 0.0, 1.0) * entry["fresh"]


static func seen_key(event: StringName, kind: StringName) -> String:
	return "%s|%s" % [event, kind]


## What he was busy with has ended: it becomes part of his line of thought.
func activity_ended(intention) -> void:
	var believed = BelievedWorld.of(_beliefs)
	var subjects: Array = []
	var kinds: Array = []
	for role in intention.bindings.role_names():
		var subject = intention.bindings.get_subject(role)
		if subject.kind == RuntimeWorldRef.Kind.WILSON:
			continue
		subjects.append(subject)
		var kind: StringName = believed.kind_of(subject)
		if kind != &"" and not kinds.has(kind):
			kinds.append(kind)
	var key := "%s|%s" % [intention.intention_id.sort_key(), intention.bindings.stable_key()]
	var purpose: String = _store.intent.purpose if _store.intent.of == key else ""
	if _content.movement != null:
		_rise = _content.movement.rise_after(intention.intention_id.value)
	_store.remember_done(intention.intention_id.value, subjects, kinds, purpose, _store.regard)
	if _store.encounter != null and subjects.any(func(subject): return subject.equals(_store.encounter)):
		# One act of his senses, then one real try.
		if _store.encounter_stage == FirstEncounter.Stage.TRY:
			_store.encounter = null
		_store.encounter_stage = FirstEncounter.Stage.TRY
	_done = intention.intention_id.value
	if purpose == Purpose.LEISURE:
		_store.leisure_age = 0.0


## Leaving in the middle of an act that has him sitting or lying, he gets up first.
## It waits for him to have his hands free.
func gives_up(site) -> void:
	_store.giving_up = site


func drops_pursuit() -> void:
	_store.dropping = true


## Asked before he leaves it: the moment that takes, or empty.
func rise_from(intention) -> Dictionary:
	if intention == null or _content.movement == null or _executor.acting() != intention.intention_id.value:
		return {}
	return _content.movement.rise_after(intention.intention_id.value)


func rises(rise: Dictionary) -> void:
	if not rise.is_empty():
		_store.give([{"kind": StringName(rise["moment"]), "left": float(rise["seconds"]), "subject": null}])


## What he now is about to do is for something.
func took_up(record) -> void:
	var current = _intentions.current()
	if record == null or record.winner == null or current == null:
		return
	var key := "%s|%s" % [current.intention_id.sort_key(), current.bindings.stable_key()]
	var entry = record.entry(record.winner.stable_key())
	if entry != null and record.winner.stable_key() == key:
		if _store.intent.of != key:
			_store.regard = 0.0
			_store.take_up(entry.candidate.odd)
			_has_to_do_with(current)
		_store.intent = {"of": key, "purpose": Purpose.of(entry.reasons)}


## What he sets his hand to is nothing he would then stop at in wonder.
func _has_to_do_with(current) -> void:
	if current.steps.is_empty() or current.steps[-1].resolution_id == &"":
		return
	var resolution = _content.get_action_resolution_definition(current.steps[-1].resolution_id)
	var believed = BelievedWorld.of(_beliefs)
	for role in _content.get_action_definition(resolution.action_id).roles:
		var kind: StringName = believed.kind_of(current.bindings.get_subject(role)) if current.bindings.has(role) else &""
		if kind != &"":
			_store.meet("faced|%s" % kind)


## Decides whether he may think of something new in this step. Returns the triggers
## that remain: none while something holds him, and an ended activity once nothing
## does any more. `ended` says an activity ended in this step, `arrived` that it was
## only a walk, `noticed` that something new to him began, `raised` what he felt.
func settle(triggers: Array, elapsed: float, raised: Array, ended: bool, arrived: bool, noticed: bool) -> Array:
	var done := _done
	_done = &""
	for definition in _needs_that_show():
		if _drives.value(definition.id) < CALM_BELOW:
			_store.shown_needs.erase(definition.id)
	if triggers.has(ReconsiderationGate.Trigger.THREAT):
		_store.drop_moments()
		_store.encounter = null
		_facing = null
		return triggers
	var moved: bool = raised.any(func(state): return state.appraisal != Emotion.REMINDED and state.intensity() >= STOPS_FROM)
	if holds():
		var over: bool = _store.pass_moment(elapsed)
		if moved or noticed:
			# Something new in the middle of it.
			_store.give(_moments_for(false))
			return []
		return triggers + [ReconsiderationGate.Trigger.ACTION_OR_INTENTION_COMPLETION] if over else []
	if ended:
		var after: Array = _moments_for(arrived)
		# Having sat or lain down, he gets up before anything else.
		if not _rise.is_empty():
			after.push_front({"kind": StringName(_rise["moment"]), "left": float(_rise["seconds"]), "subject": null})
			_rise = {}
		_add_pause(after)
		_add_thought(after, done)
		_store.give(after)
		_store.regard = 0.0
	elif (moved or noticed or _store.giving_up != null or _store.dropping or _need_to_show() != null) and not _executor.is_acting():
		_store.give(_moments_for(false))
		if holds():
			_executor.pause()
	return [] if holds() else triggers


## Watching what is still going on, then what he feels about it, or one look at how
## it ended, as far as that showed him anything.
func _moments_for(arrived: bool) -> Array:
	var result: Array = []
	var felt: Array = _reactions()
	# Hurt himself, he has no eyes for what else goes on.
	if _store.watching != null and not felt.any(func(state): return state.appraisal == Emotion.HURT):
		var left: float = _happenings.left(_store.watching)
		if left > 0.0:
			result.append({"kind": AttentionStore.WATCH, "left": left, "subject": _store.watching})
	if _store.giving_up != null:
		result.append({"kind": AttentionStore.GIVE_UP, "left": _content.attention.look_seconds + _content.attention.reaction_seconds, "subject": _store.giving_up})
		_store.giving_up = null
		_store.dropping = false
	elif _store.dropping:
		result.append({"kind": AttentionStore.GIVE_UP, "left": _content.attention.look_seconds + _content.attention.reaction_seconds, "subject": null})
		_store.dropping = false
	var pace := _pace()
	var urgent := PRESSED_SHARE if _pressed() else 1.0
	var numbers = _content.attention
	var share := 1.0
	for state in felt:
		result.append(_moment_of(state, pace * urgent * share))
		share = SECOND_SHARE
	if _facing != null:
		result.append({"kind": AttentionStore.NOTICE, "left": numbers.look_seconds * urgent, "subject": _facing})
		_facing = null
	elif felt.is_empty():
		var dreamy: float = 0.5 if _traits == null else _traits.dreaminess
		if arrived:
			result.append({"kind": AttentionStore.LOOK_AROUND, "left": numbers.arrival_seconds * (0.6 + 0.8 * dreamy) * urgent, "subject": null})
		elif numbers.look_seconds * _store.regard >= SHORTEST_LOOK:
			result.append({"kind": AttentionStore.LOOK, "left": numbers.look_seconds * _store.regard * urgent, "subject": null})
	result = result.filter(func(one): return one.left > 0.0)
	_add_sign(result)
	return result


## What shows of all he freshly feels: one reaction to what just happened, pain before
## all else and then the strongest, and after it only what has him go against someone or
## keep away. The rest gives way to it for good, but what would drive him still has to
## show before he acts on it (`shows_first`).
func _reactions() -> Array:
	var felt: Array = _emotions.active().filter(func(state):
		return not state.shown and state.appraisal != Emotion.REMINDED and state.age <= FRESH_SECONDS and state.intensity() >= SHOWS_FROM)
	if felt.is_empty():
		return felt
	felt.sort_custom(func(a, b):
		if (a.appraisal == Emotion.HURT) != (b.appraisal == Emotion.HURT):
			return a.appraisal == Emotion.HURT
		return a.key() < b.key() if a.intensity() == b.intensity() else a.intensity() > b.intensity())
	var driving: Array = felt.filter(_grips)
	var result: Array = [felt[0]]
	if not driving.is_empty() and not _grips(felt[0]):
		result.append(driving[0])
	for state in felt:
		state.shown = result.has(state) or not driving.has(state)
	return result


func _grips(state) -> bool:
	var definition = _content.get_emotion_definition(state.emotion)
	return definition != null and definition.grips(state.intensity())


func _calls_for(state, response: StringName) -> bool:
	var definition = _content.get_emotion_definition(state.emotion)
	return definition != null and definition.calls_for(response, state.intensity())


func _moment_of(state, share: float) -> Dictionary:
	var numbers = _content.attention
	var definition = _content.get_emotion_definition(state.emotion)
	var seconds: float = (numbers.look_seconds + numbers.reaction_seconds * state.intensity()) * share
	return {"kind": state.emotion if definition == null else definition.shows_as(state.intensity()),
		"left": seconds * (ALARM_SHARE if state.harm > 0.0 else 1.0), "subject": state.subject}


## Asked as he is about to begin what he chose: whether he first lets the anger show that
## has him do it, where it has had no moment of its own yet.
func shows_first(record) -> bool:
	if record == null or record.winner == null or holds() or _executor.is_acting():
		return false
	var entry = record.entry(record.winner.stable_key())
	var purpose: String = "" if entry == null else Purpose.of(entry.reasons)
	if not purpose.begins_with(Purpose.EMOTION):
		return false
	for state in _emotions.active():
		if purpose == Purpose.EMOTION + String(state.emotion) and not state.shown and state.intensity() >= SHOWS_FROM \
				and _calls_for(state, Emotion.CONFRONT):
			state.shown = true
			_store.give([_moment_of(state, _pace())])
			_executor.pause()
			return true
	return false


func _pace() -> float:
	return 0.7 + 0.6 * (0.5 if _traits == null else _traits.expressiveness)


func _needs_that_show() -> Array:
	return _content.need_set().definitions().filter(func(definition): return definition.sign != &"" and _drives.has_need(definition.id))


## The need that has risen into a band it has not shown yet, the worst one, or null.
func _need_to_show():
	var result = null
	for definition in _needs_that_show():
		if _band_reached(definition.id) > _store.shown_needs.get(definition.id, 0) \
				and (result == null or _drives.value(definition.id) > _drives.value(result.id)):
			result = definition
	return result


func _band_reached(need_id: StringName) -> int:
	var value: float = _drives.value(need_id)
	return 2 if value >= DriveState.URGENT_ENTER else (1 if value >= DriveState.PRESSING_ENTER else 0)


## It shows and he looks about, where nothing else moves him; else it waits. A plain look
## makes way for it.
func _add_sign(moments: Array) -> void:
	var need = _need_to_show()
	if need == null or moments.any(func(one): return one.kind != AttentionStore.LOOK and one.kind != AttentionStore.LOOK_AROUND):
		return
	_store.shown_needs[need.id] = _band_reached(need.id)
	moments.clear()
	moments.append({"kind": need.sign, "left": SIGN_SECONDS, "subject": null})
	moments.append({"kind": AttentionStore.LOOK_AROUND, "left": SIGN_LOOK_SECONDS, "subject": null})


## Eased, with no need and no fear on him, he lets the world be for a while. It comes
## after the rest; what he owes to a second feeling gives way to it.
func _add_pause(moments: Array) -> void:
	var eased: bool = _store.eased
	_store.eased = false
	if not eased or _store.pause_age < AttentionStore.PAUSE_APART:
		return
	var boredom: Array = _content.need_set().boredom_ids()
	if _drives.need_ids().any(func(need_id): return not boredom.has(need_id) and _drives.value(need_id) > CALM_BELOW) \
			or _emotions.active().any(func(state): return state.harm > 0.0 and state.intensity() >= SHOWS_FROM):
		return
	if moments.size() >= AttentionStore.MAX_MOMENTS:
		moments.resize(AttentionStore.MAX_MOMENTS - 1)
	var dreamy: float = 0.5 if _traits == null else _traits.dreaminess
	moments.append({"kind": AttentionStore.PAUSE, "left": PAUSE_SECONDS + PAUSE_DREAMY_SECONDS * dreamy, "subject": null})
	var goal: StringName = &"" if dreams == null else dreams.comes_to_mind()
	if goal != &"":
		moments[-1]["thought"] = goal
	_store.pause_age = 0.0


## What he has just done may bring a seed to mind too; nothing else does.
func _add_thought(moments: Array, done: StringName) -> void:
	if dreams == null or done == &"" or not moments.is_empty():
		return
	var goal: StringName = dreams.comes_to_mind(done)
	if goal != &"":
		moments.append({"kind": AttentionStore.PAUSE, "left": _content.attention.look_seconds, "subject": null, "thought": goal})


func _pressed() -> bool:
	var boredom: Array = _content.need_set().boredom_ids()
	return _drives.need_ids().any(func(need_id): return not boredom.has(need_id) and _drives.pressure(need_id) >= PRESSED_FROM)
