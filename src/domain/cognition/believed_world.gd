class_name BelievedWorld
extends RefCounted

## Read-only projection of Wilson's own beliefs about subjects: perceived kind,
## revealed capabilities and properties, relations and quantity. It imports no
## World truth; what Wilson has not perceived is absent, which means unknown.

const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")

## The property under which perception records what kind of thing a subject is.
const KIND_PROPERTY: StringName = &"perceived_kind"

## subject key -> subject ref
var _subjects: Dictionary = {}
## subject key -> {property name -> {"value": v, "confidence": c}}
var _properties: Dictionary = {}
var _relations: Dictionary = {}
var _quantities: Dictionary = {}
## action name -> general relief knowledge, in belief order.
var _reliefs: Dictionary = {}


func _init(belief_store) -> void:
	assert(belief_store != null, "BelievedWorld requires BeliefStore")
	for entry in belief_store.entries():
		if entry.confidence <= 0.0:
			continue
		var claim = entry.proposition.claim
		var key: StringName = claim.subject.key()
		if claim.kind == EpistemicClaim.Kind.RELIEF:
			if not _reliefs.has(claim.subject.value):
				_reliefs[claim.subject.value] = []
			_reliefs[claim.subject.value].append({
				"need": claim.semantic_id.value,
				"role": claim.role_name,
				"capability": &"" if claim.object == null else claim.object.value,
				"expected": float(claim.value),
				"confidence": entry.confidence,
			})
			continue
		match claim.kind:
			EpistemicClaim.Kind.PROPERTY:
				_subjects[key] = claim.subject
				_keep_strongest(_properties, key, claim.semantic_id.value, claim.value, entry.confidence)
			EpistemicClaim.Kind.QUANTITY:
				_subjects[key] = claim.subject
				_keep_strongest(_quantities, key, &"quantity", claim.value, entry.confidence)
			EpistemicClaim.Kind.RELATION:
				_relations["%s|%s|%s" % [key, claim.semantic_id.value, claim.object.key()]] = true


## need -> {expected, confidence}: what he knows in general the act relieves, given
## what he perceives about these participants. The most trusted claim per need.
func known_reliefs(action_name: StringName, bindings) -> Dictionary:
	var result: Dictionary = {}
	for known in _reliefs.get(action_name, []):
		if known["capability"] != &"" and not (bindings.has(known["role"]) \
				and property_value(bindings.get_subject(known["role"]), known["capability"]) == true):
			continue
		var held = result.get(known["need"])
		if held == null or known["confidence"] > held["confidence"]:
			result[known["need"]] = known
	return result


## Subjects whose kind he has perceived, in stable order.
func known_subjects() -> Array:
	var keys: Array = _subjects.keys().filter(func(key): return kind_of(_subjects[key]) != &"")
	keys.sort_custom(func(a, b): return String(a) < String(b))
	return keys.map(func(key): return _subjects[key])


func kind_of(subject) -> StringName:
	var value = property_value(subject, KIND_PROPERTY)
	return &"" if value == null else StringName(value)


## Null when he has no belief.
func property_value(subject, property_name: StringName):
	var held = _properties.get(subject.key(), {}).get(property_name)
	return null if held == null else held["value"]


func quantity(subject):
	var held = _quantities.get(subject.key(), {}).get(&"quantity")
	return null if held == null else held["value"]


func has_relation(subject, relation_name: StringName, object) -> bool:
	return _relations.has("%s|%s|%s" % [subject.key(), relation_name, object.key()])


## Capability names he believes things of this kind have, sorted.
func kind_capabilities(kind_name: StringName, capability_names: Array) -> Array:
	var found: Dictionary = {}
	for subject in known_subjects():
		if kind_of(subject) != kind_name:
			continue
		for capability_name in capability_names:
			if property_value(subject, capability_name) == true:
				found[capability_name] = true
	var result: Array = found.keys()
	result.sort_custom(func(a, b): return String(a) < String(b))
	return result


func _keep_strongest(target: Dictionary, key: StringName, name: StringName, value: Variant, confidence: float) -> void:
	if not target.has(key):
		target[key] = {}
	var held = target[key].get(name)
	# Entries arrive in stable order, so an exact tie keeps the first.
	if held == null or confidence > held["confidence"]:
		target[key][name] = {"value": value, "confidence": confidence}
