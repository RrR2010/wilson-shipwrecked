class_name LocationPerceptionSource
extends RefCounted

## World -> perception boundary for where things are (RememberLocation) and for what
## was looked at (ObservationCoverage). It reads a location only for subjects the
## accessible source already perceives, so it must be collected after that source.
## Coverage is derived from where Wilson is and what he sees, never from where the
## remembered things really are.

const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const WorldQueryImpl = preload("res://src/domain/world/default_world_query.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const ObservationCoverage = preload("res://src/domain/cognition/observation_coverage.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")

var _accessible_source
var _world
var _spatial
var _observer
var _max_distance: float
var _exposure
var _modality: StringName
var _confidence: float
var _claim_by_key: Dictionary = {}
var _sequence := 0
## subject key -> [state, claim]: the location claim of a thing while the thing
## and the relations stand. Never saved.
var _claims_of: Dictionary = {}


func _init(
	accessible_source,
	world_query,
	spatial_query,
	observer,
	max_distance: float,
	exposure_resolver = null,
	modality: StringName = &"vision",
	confidence: float = 0.9
) -> void:
	assert(accessible_source != null and accessible_source.has_method("accessible_subjects"), "Accessible source must implement accessible_subjects()")
	assert(world_query != null and spatial_query != null and observer != null, "LocationPerceptionSource requires World query, spatial query and observer")
	assert(is_finite(max_distance) and max_distance > 0.0, "max_distance must be finite and positive")
	_accessible_source = accessible_source
	_world = world_query
	_spatial = spatial_query
	_observer = observer
	_max_distance = max_distance
	_exposure = exposure_resolver
	_modality = modality
	_confidence = confidence


## subject key -> what was in view at the last look: what learning does not age.
func accessible_keys() -> Dictionary:
	return _claim_by_key


## What the last look saw and how much evidence was given: the look is told apart
## from the one before it, and both outlive a save.
func memory_state() -> Dictionary:
	return {"seen": _claim_by_key.keys().map(func(key): return [key, _claim_by_key[key]]), "sequence": _sequence}


func restore_memory_state(state: Dictionary) -> void:
	_claim_by_key = {}
	for pair in state["seen"]:
		_claim_by_key[pair[0]] = pair[1]
	_sequence = state["sequence"]


func collect(_step_context = null):
	var subjects: Array = _accessible_source.accessible_subjects()
	var perceived := {}
	for subject in subjects:
		perceived[subject.key()] = true
	var evidence: Array = []
	var coverage: Array = []

	var claim_by_key := {}
	for subject in subjects:
		var claim = _location_claim(subject)
		if claim == null:
			continue
		var point = _world.get_runtime_point(subject)
		var seen = claim.key() if point == null else StringName("%s@%s" % [claim.key(), point])
		claim_by_key[subject.key()] = seen
		# Edge-driven: newly in view, or somewhere else than a moment ago.
		if _claim_by_key.get(subject.key(), &"") != seen:
			_sequence += 1
			evidence.append(PerceptualEvidence.new(claim, _confidence, StringName("location_%d" % _sequence), _modality))
			evidence.back().point = point
	_claim_by_key = claim_by_key

	var from = _world.get_runtime_point(_observer)
	var here = _world.get_runtime_place(_observer)
	if from != null:
		# He looked at every spot within reach of his eyes, whichever its region.
		for definition in _world.place_definitions():
			var covered = _coverage(RuntimeWorldRef.place(definition.id), RelationTypes.with_trait(RelationType.PLACE), ObservationCoverage.CoverageClass.HIGH, perceived)
			covered.from = from
			covered.reach = WorldQueryImpl.SIGHT_RADIUS
			coverage.append(covered)
	elif here != null:
		var place = RuntimeWorldRef.place(here)
		if _spatial.metric_distance(_observer, place) <= _max_distance and _spatial.has_line_of_sight(_observer, place):
			coverage.append(_coverage(place, RelationTypes.with_trait(RelationType.PLACE), ObservationCoverage.CoverageClass.HIGH, perceived))
	for subject in subjects:
		# Seen from afar, nothing on or in it was looked at.
		if from != null and _world.sight(_observer, subject) != WorldQueryImpl.Sight.NEAR:
			continue
		coverage.append(_coverage(subject, RelationTypes.with_trait(RelationType.SEEN_WITH_OTHER_END), ObservationCoverage.CoverageClass.HIGH, perceived))
		if _exposure != null:
			# A closed container was looked at, but says nothing about its inside.
			var inside_class: int = (ObservationCoverage.CoverageClass.EXHAUSTIVE_FOR_QUERY
				if _exposure.shows_contents(subject) else ObservationCoverage.CoverageClass.LOW)
			coverage.append(_coverage(subject, RelationTypes.with_trait(RelationType.CONCEALS), inside_class, perceived))
	return PerceptionResult.new([], evidence, [] as Array[String], coverage)


func _location_claim(subject):
	var state = _state_of(subject)
	if state == null:
		return _built_claim(subject)
	var held = _claims_of.get(subject.key())
	if held == null or held[0] != state:
		held = [state, _built_claim(subject)]
		_claims_of[subject.key()] = held
	return held[1]


## A claim reads only the thing's own place and its relations. Null for a subject
## this cannot be said of.
func _state_of(subject):
	if not RecomputeShortcuts.enabled or subject.kind != RuntimeWorldRef.Kind.ENTITY \
			or not _world.has_method("entity_revision"):
		return null
	return [_world.entity_revision(subject.id), _world.relations_revision()]


func _built_claim(subject):
	WorkMeter.add(&"location_claims")
	# A thing with several such relations is remembered by the first by priority.
	for relation_name in RelationTypes.with_trait(RelationType.STORED):
		var relation_type = DomainId.relation_type(relation_name)
		var relations: Array = _world.get_outgoing_relations(subject, relation_type)
		if relations.is_empty():
			continue
		relations.sort_custom(func(a, b): return a.object.sort_key() < b.object.sort_key())
		return EpistemicClaim.relation_claim(subject, relation_type, relations[0].object)
	var place = _world.get_runtime_place(subject)
	return null if place == null else EpistemicClaim.relation_claim(subject, DomainId.relation_type(RelationTypes.with_trait(RelationType.PLACE)[0]), RuntimeWorldRef.place(place))


func _coverage(scope, relation_types: Array, coverage_class: int, perceived: Dictionary):
	return ObservationCoverage.new(scope, relation_types, _modality, coverage_class, perceived)
