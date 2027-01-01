class_name ThoughtService
extends RefCounted

## Works out the one thought to show (Thought) from his intention, beliefs, feelings
## and what he just remembered. It changes nothing and nothing in the simulation
## reads it; after a load it is worked out again.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")
const ThingLikeness = preload("res://src/domain/cognition/thing_likeness.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const Thought = preload("res://src/domain/cognition/thought.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const ContentRegistry = preload("res://src/domain/content/content_registry.gd")

const TARGET: StringName = &"target"
## A passing thought stays this long before what he is doing takes its place again.
const LINGER_SECONDS := 4.0
## A feeling this strong takes the place of what he is doing.
const FELT_FROM := 0.5

var _content
var _beliefs
var _intentions
var _actor_role: StringName
var _likeness
## AttentionStore, read only: what he is giving a moment to; null in content without pace.
var _attention
## ProjectStore, read only: which work of his stands at a site.
var _projects
var _passing: float = 0.0
## The need behind the intention under way, from the decision that took it up.
var _need: StringName = &""
var _need_of: String = ""
## The Thought of the last step, or null.
var current = null


func _init(content, beliefs, intention_store, actor_role: StringName = &"actor", attention = null, projects = null) -> void:
	_projects = projects
	_attention = attention
	assert(content != null and beliefs != null and intention_store != null, "ThoughtService requires content, beliefs and agenda")
	_content = content
	_beliefs = beliefs
	_intentions = intention_store
	_actor_role = actor_role
	_likeness = ThingLikeness.new(content)


## `recall` is EpisodicMemoryService.last_recall, `raised` the emotions of the step
## and `decision` its DecisionRecord, or null.
func update(perception_result, recall, raised: Array, decision, elapsed: float):
	_passing = maxf(0.0, _passing - elapsed)
	var intention = _intentions.current()
	if decision != null and decision.winner != null:
		_remember_need(decision)
	var sudden = _refused(perception_result)
	if sudden == null and recall != null:
		sudden = _remembered(recall)
	var moment = null if _attention == null else _attention.moment()
	if sudden == null and moment == null:
		sudden = _felt(raised)
	if sudden == null and moment != null:
		_passing = 0.0
		current = _dwelt_on(moment)
	elif sudden != null:
		_passing = LINGER_SECONDS
		current = sudden
	elif _passing <= 0.0:
		current = null if intention == null else _intended(intention.intention_id.value, intention.bindings)
	return current


func _intended(action_name: StringName, bindings):
	var believed = BelievedWorld.of(_beliefs)
	var thought = Thought.new()
	thought.mode = Thought.THINKING
	thought.id = _intent_id(action_name, bindings)
	thought.intent = action_name
	var roles: Array = bindings.role_names().filter(func(role): return role != _actor_role)
	roles.sort_custom(func(a, b): return String(a) < String(b))
	var main: StringName = TARGET if roles.has(TARGET) else (&"" if roles.is_empty() else roles[0])
	if main != &"":
		thought.target = _shown(bindings.get_subject(main), believed)
		roles.erase(main)
		if not roles.is_empty():
			thought.held = _shown(bindings.get_subject(roles[0]), believed)
	if _attention != null and _attention.intent.of == "%s|%s" % [DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, action_name).sort_key(), bindings.stable_key()]:
		thought.purpose = _attention.intent.purpose
	if thought.id == _need_of:
		thought.need = _need
	thought.obstacle = _obstacle(action_name, bindings, believed)
	if not thought.obstacle.is_empty():
		thought.emotion = Thought.CONFUSION
	return thought


## What he is taking in: something still going on, a feeling about it, or a look.
func _dwelt_on(moment: Dictionary):
	var thought = Thought.new()
	thought.id = "moment|%s|%s%s" % [moment.kind, "" if moment.subject == null else moment.subject.sort_key(), moment.get("thought", "")]
	if _content.get_emotion_definition(moment.kind) != null:
		thought.mode = Thought.FEELING
		thought.emotion = moment.kind
	else:
		thought.mode = Thought.THINKING
		thought.need = _need_shown_by(moment.kind)
		thought.work = moment.get("thought", &"")
		thought.over = moment.kind == AttentionStore.GIVE_UP
		if thought.over and moment.subject != null:
			thought.work = _work_at(moment.subject)
		if thought.need == &"" and thought.work == &"":
			thought.intent = moment.kind
	if moment.subject != null and thought.work == &"":
		thought.target = _shown(moment.subject, BelievedWorld.of(_beliefs))
	return thought


## The need this moment is the sign of, or empty.
func _need_shown_by(kind: StringName) -> StringName:
	for definition in _content.need_set().definitions():
		if definition.sign == kind and kind != &"":
			return definition.id
	return &""


func _work_at(site) -> StringName:
	for instance in [] if _projects == null else _projects.instances():
		if instance.subject_bindings.role_names().any(func(role): return instance.subject_bindings.get_subject(role).equals(site)):
			return instance.definition_id.value
	return &""


static func _intent_id(action_name: StringName, bindings) -> String:
	return "intent|%s|%s" % [action_name, bindings.stable_key()]


## His own attempt came to nothing: the thought he had, and what he found.
func _refused(perception_result):
	for observed in perception_result.observed_events:
		var actor = observed.perceived_bindings.get(_actor_role)
		if observed.event_type.value != ContentRegistry.ATTEMPT_REJECTED_EVENT or observed.action_id == null \
				or actor == null or not actor.equals(RuntimeWorldRef.wilson()):
			continue
		var bindings = RoleBinding.new()
		for role in observed.perceived_bindings:
			if role != _actor_role:
				bindings.bind(role, observed.perceived_bindings[role])
		var thought = _intended(observed.action_id.value, bindings)
		thought.emotion = Thought.CONFUSION
		return thought
	return null


## A state he believes one of the things to be in that takes away what the act needs
## of it.
func _obstacle(action_name: StringName, bindings, believed) -> Dictionary:
	var action = _content.get_action_definition_by_name(action_name)
	if action == null or _content.composition == null:
		return {}
	var asked: Array = FeatureCues.required_labels(action.requirements).keys()
	asked.sort()
	for label in asked:
		var role := StringName(label.get_slice(".", 0))
		if bindings.has(role):
			var found: Dictionary = believed.blocking_state(bindings.get_subject(role), StringName(label.get_slice(".", 1)), _content.composition)
			if not found.is_empty():
				return found
	return {}


func _remembered(recall: Dictionary):
	var thought = Thought.new()
	var memory = recall["memory"]
	thought.mode = Thought.REMEMBERING
	thought.id = "memory|%s|%s" % [memory.emotion, recall["subject"].key()]
	thought.emotion = memory.emotion
	if memory.harm > 0.0:
		thought.happened = Thought.HURT
	var left: Dictionary = memory.recalled()
	if left.has(ThingLikeness.KIND):
		thought.target = {"object": left[ThingLikeness.KIND], "category": memory.traits[ThingLikeness.CATEGORY]}
	elif left.has(ThingLikeness.CATEGORY):
		thought.target = {"category": left[ThingLikeness.CATEGORY]}
	else:
		var name: StringName = left.keys()[0]
		thought.target = {"trait": String(name), "value": left[name]}
	return thought


func _felt(raised: Array):
	var strongest = null
	for state in raised:
		if state.appraisal != Emotion.REMINDED and state.intensity() >= FELT_FROM and (strongest == null or state.intensity() > strongest.intensity()):
			strongest = state
	if strongest == null:
		return null
	var thought = Thought.new()
	thought.mode = Thought.FEELING
	thought.id = "feeling|%s" % strongest.key()
	thought.emotion = strongest.emotion
	if strongest.appraisal == Emotion.SAVOURED and strongest.subject == null:
		return thought
	if strongest.subject != null:
		thought.target = _shown(strongest.subject, BelievedWorld.of(_beliefs))
	elif _content.get_entity_definition(DomainId.entity_type(strongest.kind)) != null:
		thought.target = {"object": String(strongest.kind), "category": String(_likeness.category_of_kind(strongest.kind))}
	else:
		thought.target = {"cause": String(strongest.kind)}
	return thought


func _shown(subject, believed) -> Dictionary:
	if subject.kind != RuntimeWorldRef.Kind.ENTITY:
		return {}
	var traits: Dictionary = _likeness.signature(subject, believed)
	if traits.is_empty():
		return {"category": String(_likeness.category_of_kind(&""))}
	return {"object": traits[ThingLikeness.KIND], "category": traits[ThingLikeness.CATEGORY]}


func _remember_need(decision) -> void:
	_need_of = _intent_id(decision.winner.intention_id.value, decision.winner.bindings)
	_need = &""
	var entry = decision.entry(decision.winner.stable_key())
	var best := 0.0
	for reason in [] if entry == null else entry.reasons:
		if reason.term == Rules.Term.BODILY_NEED and reason.value > best and _content.need_set().has(StringName(reason.key)):
			best = reason.value
			_need = StringName(reason.key)
