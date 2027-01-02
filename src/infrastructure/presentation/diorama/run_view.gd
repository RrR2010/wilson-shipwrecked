class_name RunView
extends RefCounted

## What a scene draws of a run after one step, as plain data: read from the owners,
## it changes nothing. A scene keeps two of these and shows what lies between them,
## so it never reads a run while a step is being worked out.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
const Responses = preload("res://src/domain/cognition/emotion_responses.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Progress = preload("res://src/domain/projects/site_project_progress_service.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")

## How a thing shows: on the ground, in his hand, on or fitted to another, or not at all.
const GROUND: StringName = &"ground"
const HAND: StringName = &"hand"
const PERCHED: StringName = &"perched"
const HIDDEN: StringName = &"hidden"

const REASONS := 4
const OTHERS := 2
## The latest works that are told of.
const WORKS := 3
## Band of a state -> what shows on the surface.
const SURFACES := {&"damp": [&"wet", 0.55], &"soaked": [&"wet", 1.0], &"stale": [&"rotten", 0.55], &"rotten": [&"rotten", 1.0]}


## `before` is the view of the step before, or an empty one. What he is doing keeps
## the reasons of the decision that took it up.
## `committed` are the World events of the step, for what may be heard of it, and `felt`
## what the rules of the World did to his body in it.
static func of(run, before: Dictionary, committed: Array = [], felt: Array = []) -> Dictionary:
	var composition = run.composition
	var owners = run.owners
	var wilson = RuntimeWorldRef.wilson()
	var things := {}
	for entity in owners.entities.entities():
		if entity.lifecycle == EntityInstance.Lifecycle.ACTIVE and entity.point != null:
			things[String(entity.id.value)] = _thing(entity, run.runtime.world_query)
			things[String(entity.id.value)]["wet"] = _wet(run, entity)
	var needs := {}
	for need in owners.drives.need_ids():
		needs[need] = owners.drives.value(need)
	var way: PackedVector2Array = run.motion.walked()
	var stands = run.motion.body_point()
	var current = owners.current_intention.current()
	var thought = composition.thoughts.current
	var known := _known(run)
	var view := {
		"seconds": composition.clock * run.STEP_SECONDS,
		"affect": _affect(owners.emotions),
		"weather": &"" if owners.environment == null else owners.environment.weather,
		"things": things,
		"way": way,
		"at": owners.wilson_world_state.point if stands == null else stands,
		"doing": _doing(run, wilson),
		"moment": _moment(owners.attention.moment()),
		"happenings": _happenings(owners.happenings.happenings(), run.content.knocks, committed),
		"needs": needs,
		"hurried": composition.hurried,
		"vitality": owners.wilson_body_state.vitality,
		"thought": {} if thought == null else _placed(thought.to_record(), current, known),
		"why": _why(composition.router.last_record, current, before.get("why", {}), owners.projects),
		"known": known,
		"daylight": &"" if owners.environment == null else owners.environment.daylight_phase,
		"day": 0 if owners.environment == null or run.content.day == null else run.content.day.number_at(owners.environment.day_elapsed),
		"events": _events(run, committed) + _felt(felt),
		"feelings": _feelings(owners.emotions),
		"works": _works(owners.projects),
		"surfaces": _surfaces(run),
	}
	return view


## id -> [surface state, how far], for the things that are wet or going bad. Rot shows
## over wet; the first band of each is half way, the second all the way.
static func _surfaces(run) -> Dictionary:
	var result := {}
	for entity in run.owners.entities.entities():
		var definition = run.content.get_entity_definition(entity.type_id)
		if entity.lifecycle != EntityInstance.Lifecycle.ACTIVE or definition == null or definition.composition == null:
			continue
		var bands := {}
		for axis in definition.composition.axes:
			bands[axis.id] = axis.band_in(entity)
		var shown: Array = SURFACES.get(bands.get(&"decay"), SURFACES.get(bands.get(&"moisture"), []))
		if not shown.is_empty():
			result[String(entity.id.value)] = shown
	return result


## How a work of his stands, in a word: its lifecycle, or "set_aside" while it is under
## way and no part was set for as long as his interest holds without one.
static func work_state(instance) -> String:
	if instance.is_active() and instance.idle_seconds >= Progress.GRACE_SECONDS:
		return "set_aside"
	return String(ProjectInstance.Lifecycle.find_key(instance.lifecycle)).to_lower()


## The latest works, the newest first: [{work: its definition, state}].
static func _works(projects) -> Array:
	var works: Array = [] if projects == null else projects.instances().duplicate()
	works.sort_custom(func(a, b): return a.ordinal > b.ordinal)
	return works.slice(0, WORKS).map(func(work): return {"work": String(work.definition_id.value), "state": work_state(work)})


## emotion -> {strength, about} of the freshest one of each: how strongly it was raised,
## and about what kind of thing.
static func _feelings(emotions) -> Dictionary:
	var result := {}
	var ages := {}
	for state in [] if emotions == null else emotions.active():
		var name := String(state.emotion)
		if ages.has(name) and ages[name] <= state.age:
			continue
		ages[name] = state.age
		var about := String(state.kind) if state.kind != &"" or state.subject == null else String(state.subject.sort_key())
		result[name] = {"strength": state.peak, "about": about}
	return result


## The thought about what he is after, with the place it takes him to: {id, known}.
static func _placed(record: Dictionary, current, known: Dictionary) -> Dictionary:
	if current == null or record.thought_id != "intent|%s|%s" % [current.intention_id.value, current.bindings.stable_key()]:
		return record
	for about in _about(current.bindings):
		if about.has("place"):
			var id := String(about.place)
			record["place"] = {"id": id, "known": known.has(id)}
			break
	return record


## place id -> true for the places he believes he has been to. Only of these may
## the picture give the name.
static func _known(run) -> Dictionary:
	var result := {}
	for definition in run.content.place_definitions():
		var claim = EpistemicClaim.property_claim(
			RuntimeWorldRef.place(definition.id), DomainId.property(BeliefStore.VISITED_PROPERTY), true
		)
		if run.owners.beliefs.get_entry(BeliefProposition.new(claim)) != null:
			result[String(definition.id.value)] = true
	return result


## The same for what was done to his body: "felt_" and the name of the effect.
static func _felt(effects: Array) -> Array:
	return effects.map(func(one): return {
		"event": "felt_%s" % one.effect, "thing": "", "point": null, "material": "", "family": "", "own": true, "upon_him": true})


## {event, thing, point (or null), material, family, own (his doing),
## upon_him} per event. The
## thing is what was aimed at, else the tool.
static func _events(run, committed: Array) -> Array:
	var result: Array = []
	var wilson = RuntimeWorldRef.wilson()
	for event in committed:
		var held := {
			"event": String(event.event_type.value), "thing": "", "point": null, "material": "", "family": "",
			"own": event.bindings.has(&"actor") and event.bindings.get_subject(&"actor").equals(wilson),
			"upon_him": event.bindings.has(Responses.TARGET) and event.bindings.get_subject(Responses.TARGET).equals(wilson),
		}
		for role in [Responses.TARGET, &"tool"]:
			if not event.bindings.has(role):
				continue
			var subject = event.bindings.get_subject(role)
			if subject.kind != RuntimeWorldRef.Kind.ENTITY:
				continue
			var entity = run.owners.entities.get_entity(subject.id)
			if entity == null:
				continue
			held.thing = String(subject.id.value)
			held.point = entity.point
			var definition = run.content.get_entity_definition(entity.type_id)
			if definition != null and definition.composition != null and not definition.composition.parts.is_empty():
				var material = definition.composition.parts[0].material
				held.material = String(material.id.value)
				held.family = String(material.family)
			break
		result.append(held)
	return result


## Whether its moisture stands above the band of a thing nothing has happened to.
static func _wet(run, entity) -> bool:
	var definition = run.content.get_entity_definition(entity.type_id)
	for axis in [] if definition == null or definition.composition == null else definition.composition.axes:
		if axis.id == &"moisture":
			return axis.band_in(entity) != axis.resting_band()
	return false


static func _thing(entity, world) -> Dictionary:
	var result := {"kind": String(entity.type_id.value), "at": entity.point, "quantity": entity.quantity, "shows": GROUND, "host": ""}
	var subject = RuntimeWorldRef.entity(entity.id)
	for relation_type in RelationTypes.ids_with_trait(RelationType.STORED):
		for relation in world.find_relations(relation_type, subject):
			if RelationTypes.has_trait(relation_type.value, RelationType.CONCEALS):
				result.shows = HIDDEN
			elif relation.object.kind == RuntimeWorldRef.Kind.WILSON:
				result.shows = HAND
			elif relation.object.kind == RuntimeWorldRef.Kind.ENTITY:
				result.shows = PERCHED
				result.host = String(relation.object.id.value)
			return result
	return result


## The act under way with what it is aimed at, or an empty one while he walks or idles.
static func _doing(run, wilson) -> Dictionary:
	for state in run.runtime.action_execution.active_states():
		if not state.bindings.has(&"actor") or not state.bindings.get_subject(&"actor").equals(wilson):
			continue
		var target = state.bindings.get_subject(Responses.TARGET) if state.bindings.has(Responses.TARGET) else null
		return {
			"act": String(state.action_definition.id.value),
			"target": String(target.id.value) if target != null and target.kind == RuntimeWorldRef.Kind.ENTITY else "",
			"elapsed": state.elapsed,
			"duration": state.resolution_definition.duration,
			"commit": state.resolution_definition.commit_fraction,
		}
	return {}


## emotion -> the strongest intensity of it now.
static func _affect(emotions) -> Dictionary:
	var result := {}
	for state in [] if emotions == null else emotions.active():
		var name := String(state.emotion)
		result[name] = maxf(result.get(name, 0.0), state.intensity())
	return result


## What he is giving a moment to: {kind, target}, or an empty one.
static func _moment(moment) -> Dictionary:
	if moment == null:
		return {}
	var subject = moment.subject
	return {
		"kind": String(moment.kind),
		"target": String(subject.id.value) if subject != null and subject.kind == RuntimeWorldRef.Kind.ENTITY else "",
	}


## thing -> {from: where it came from or null, share: how much of it is over, seconds,
## on_him: it hits him on the way, said in the step of the blow}.
static func _happenings(happenings: Array, knocks, committed: Array) -> Dictionary:
	var on_him := {}
	for event in committed:
		if knocks != null and event.event_type.value == knocks.event and event.bindings.has(&"source") \
				and event.bindings.get_subject(Responses.TARGET).equals(RuntimeWorldRef.wilson()):
			on_him[event.bindings.get_subject(&"source").key()] = true
	var result := {}
	for held in happenings:
		if held.subject.kind == RuntimeWorldRef.Kind.ENTITY:
			result[String(held.subject.id.value)] = {"from": held.from, "share": held.elapsed / held.seconds, "seconds": held.seconds, "on_him": on_him.has(held.subject.key())}
	return result


## {act, about: [names of kinds or places], reasons: [{term, key, source, value}],
## others: [{act, about}], key}: why he does what he does, as the decision saw it.
static func _why(record, current, before: Dictionary, projects) -> Dictionary:
	if record != null and record.winner != null:
		var entry = record.entry(record.winner.stable_key())
		if entry != null:
			var ranked: Array = record.entries.filter(func(other): return other.exclusion == &"" and other != entry and other.worth > 0.0 \
					and not other.candidate.is_idle())
			ranked.sort_custom(func(a, b): return a.key < b.key if a.worth == b.worth else a.worth > b.worth)
			var why := _named(record.winner)
			why["key"] = record.winner.stable_key()
			why["idle"] = record.winner.is_idle()
			why["purpose"] = Purpose.of(entry.reasons)
			why["reasons"] = _reasons(entry, projects)
			why["others"] = ranked.slice(0, OTHERS).map(func(other): return _named(other.candidate))
			before = why
	if current == null:
		return {} if not before.get("idle", false) else before
	if before.get("act", "") == String(current.intention_id.value) and before.get("about") == _about(current.bindings):
		return before
	# Taken up again, or from a loaded run: the reasons are not at hand.
	return {"act": String(current.intention_id.value), "about": _about(current.bindings), "reasons": [], "others": [], "key": "", "idle": false}


static func _named(candidate) -> Dictionary:
	return {"act": String(candidate.intention_id.value), "about": _about(candidate.bindings)}


## [{"thing" or "place": id}] of what an intention involves, by role.
static func _about(bindings) -> Array:
	var result: Array = []
	if bindings == null:
		return result
	var roles: Array = bindings.role_names().filter(func(role): return role != &"actor")
	roles.sort_custom(func(a, b): return a == Responses.TARGET if (a == Responses.TARGET) != (b == Responses.TARGET) else String(a) < String(b))
	for role in roles:
		var subject = bindings.get_subject(role)
		if subject.kind == RuntimeWorldRef.Kind.ENTITY:
			result.append({"thing": String(subject.id.value)})
		elif subject.kind == RuntimeWorldRef.Kind.PLACE:
			result.append({"place": String(subject.id.value)})
	return result


## The weightiest reasons, for and against, one per term and key. What the planner says of a
## part of a work or of whom to confront is told by the work and by the emotion.
static func _reasons(entry, projects) -> Array:
	var held := {}
	for reason in entry.reasons:
		var about := String(reason.key)
		if reason.source == &"planner" and reason.term == Rules.Term.GOAL:
			about = _work_of(projects, about.get_slice("/", 0))
		elif reason.source == &"planner" and reason.term == Rules.Term.EMOTION:
			about = String(reason.detail.emotion)
		var name := "%d|%s" % [reason.term, about]
		if not held.has(name):
			held[name] = {"term": Rules.TERM_NAMES[reason.term], "key": about, "source": String(reason.source), "value": 0.0}
		held[name].value += reason.value
	var result: Array = held.values().filter(func(reason): return absf(reason.value) >= 0.01)
	result.sort_custom(func(a, b): return a.term < b.term if absf(a.value) == absf(b.value) else absf(a.value) > absf(b.value))
	return result.slice(0, REASONS)


static func _work_of(projects, instance_id: String) -> String:
	for instance in [] if projects == null else projects.instances():
		if String(instance.id.value) == instance_id:
			return String(instance.definition_id.value)
	return instance_id
