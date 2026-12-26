class_name BelievedWorld
extends RefCounted

## Read-only projection of Wilson's own beliefs about subjects: perceived kind,
## revealed capabilities and properties, relations and quantity. It imports no
## World truth; what Wilson has not perceived is absent, which means unknown.

const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")

## The property under which perception records what kind of thing a subject is.
const KIND_PROPERTY: StringName = &"perceived_kind"
## Prefix of the property under which he holds whether a slot of a site is filled.
## It says how a structure stands, not what the thing is like.
const SLOT_PREFIX := "slot:"
## Whether he holds a thing is a part of a site. No slot id can spell it.
const BOUND_PROPERTY: StringName = &"slot:#bound"
## Prefix of the property under which RefusalMemory keeps a refused attempt. It
## says nothing of what the thing is like, so this projection leaves it out.
const REFUSAL_PREFIX := "refused:"

## subject key -> subject ref
var _subjects: Dictionary = {}
## subject key -> {property name -> {"value": v, "confidence": c}}
var _properties: Dictionary = {}
var _relations: Dictionary = {}
var _quantities: Dictionary = {}
## known_subjects() of this snapshot, derived on first use.
var _known = null


func _init(belief_store) -> void:
	assert(belief_store != null, "BelievedWorld requires BeliefStore")
	for entry in belief_store.entries():
		if entry.confidence <= 0.0:
			continue
		WorkMeter.add(&"believed_entries")
		var claim = entry.proposition.claim
		if claim.kind == EpistemicClaim.Kind.PROPERTY and String(claim.semantic_id.value).begins_with(REFUSAL_PREFIX):
			continue
		var key: StringName = claim.subject.key()
		match claim.kind:
			EpistemicClaim.Kind.PROPERTY:
				_subjects[key] = claim.subject
				_keep_strongest(_properties, key, claim.semantic_id.value, claim.value, entry.confidence)
			EpistemicClaim.Kind.QUANTITY:
				_subjects[key] = claim.subject
				_keep_strongest(_quantities, key, &"quantity", claim.value, entry.confidence)
			EpistemicClaim.Kind.RELATION:
				_relations["%s|%s|%s" % [key, claim.semantic_id.value, claim.object.key()]] = true


## The projection of what the store holds now, shared by its readers until a
## belief changes.
static func of(belief_store):
	var script: GDScript = load("res://src/domain/cognition/believed_world.gd")
	if not RecomputeShortcuts.enabled:
		return script.new(belief_store)
	return belief_store.projection(script.new)


## Subjects whose kind he has perceived, in stable order.
func known_subjects() -> Array:
	if _known == null:
		var keys: Array = _subjects.keys().filter(func(key): return kind_of(_subjects[key]) != &"")
		keys.sort_custom(func(a, b): return String(a) < String(b))
		_known = keys.map(func(key): return _subjects[key])
	return _known.duplicate()


func kind_of(subject) -> StringName:
	var value = property_value(subject, KIND_PROPERTY)
	return &"" if value == null else StringName(value)


## Null when he has no belief, or believes the thing shows it no more.
func property_value(subject, property_name: StringName):
	var held = _properties.get(subject.key(), {}).get(property_name)
	return null if held == null or _is_gone(held["value"]) else held["value"]


## {"axis", "band"} of a state he believes the thing to be in that keeps it from
## doing this now, or empty.
func blocking_state(subject, capability_name: StringName, composition) -> Dictionary:
	var affordance = null if composition == null else composition.affordance(capability_name)
	if affordance == null:
		return {}
	for axis_id in affordance.blocked_by:
		var axis = composition.axis(axis_id)
		var value = property_value(subject, axis.property_id.value)
		var band: StringName = &"" if value == null else axis.number_definition.band_of(float(value))
		if affordance.blocked_by[axis_id].has(band):
			return {"axis": String(axis_id), "band": String(band)}
	return {}


static func slot_property(slot_id: StringName):
	return DomainId.property(StringName(SLOT_PREFIX + String(slot_id)))


## Null when he has no belief about that slot.
func slot_filled(subject, slot_id: StringName):
	return property_value(subject, StringName(SLOT_PREFIX + String(slot_id)))


func quantity(subject):
	var held = _quantities.get(subject.key(), {}).get(&"quantity")
	return null if held == null else held["value"]


func has_relation(subject, relation_name: StringName, object) -> bool:
	return _relations.has("%s|%s|%s" % [subject.key(), relation_name, object.key()])


static func bound_property():
	return DomainId.property(BOUND_PROPERTY)


## True when he holds that the thing is a part of a site; loose is the default.
func is_bound(subject) -> bool:
	return property_value(subject, BOUND_PROPERTY) == true


## name -> value of each feature he perceives of the subject, its kind and slots left out.
func features_of(subject) -> Dictionary:
	var result := {}
	var held: Dictionary = _properties.get(subject.key(), {})
	for name in held:
		if name != KIND_PROPERTY and not String(name).begins_with(SLOT_PREFIX) and not _is_gone(held[name]["value"]):
			result[name] = held[name]["value"]
	return result


## The empty symbol withdraws a feature: it replaces the old value and says nothing.
func _is_gone(value: Variant) -> bool:
	return value is String and value == ""


func _keep_strongest(target: Dictionary, key: StringName, name: StringName, value: Variant, confidence: float) -> void:
	if not target.has(key):
		target[key] = {}
	var held = target[key].get(name)
	# Entries arrive in stable order, so an exact tie keeps the first.
	if held == null or confidence > held["confidence"]:
		target[key][name] = {"value": value, "confidence": confidence}
