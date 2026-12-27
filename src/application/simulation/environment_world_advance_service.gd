class_name EnvironmentWorldAdvanceService
extends RefCounted

const SemanticChangeSet = preload("res://src/domain/world/semantic_change_set.gd")
const WorldAdvanceResult = preload("res://src/application/simulation/world_advance_result.gd")

var _dynamic_process_advance
var _actor_advance
var _actor_stimulus_provider
var _dynamic_process_due_gate
var _semantic_event_projector
var _weather_progression
var _weather_event_projector
var _environmental_response_advance
var _relation_failure_advance
var _quantity_replenishment_advance
var _growth_advance
## InteractionReactor, or null where the content has no composition.
var reactor = null
## DayClock, or null where no day passes.
var day_clock = null


func _init(
	dynamic_process_advance,
	actor_advance = null,
	actor_stimulus_provider = null,
	dynamic_process_due_gate = null,
	semantic_event_projector = null,
	weather_progression = null,
	weather_event_projector = null,
	environmental_response_advance = null,
	relation_failure_advance = null,
	quantity_replenishment_advance = null,
	growth_advance = null
) -> void:
	assert(dynamic_process_advance != null, "EnvironmentWorldAdvanceService requires dynamic process advance service")
	assert(actor_advance != null or actor_stimulus_provider == null, "Actor stimulus provider requires actor advance service")
	assert(weather_progression != null or weather_event_projector == null, "Weather event projector requires weather progression")
	if dynamic_process_due_gate != null:
		assert(dynamic_process_due_gate.has_method("elapsed_for_step"), "Dynamic-process due gate must implement elapsed_for_step()")
	if semantic_event_projector != null:
		assert(semantic_event_projector.has_method("project"), "Gradual semantic event projector must implement project(transitions, step_id)")
	if weather_progression != null:
		assert(weather_progression.has_method("advance"), "Weather progression must implement advance(elapsed)")
	if weather_event_projector != null:
		assert(weather_event_projector.has_method("project"), "Weather event projector must implement project(transitions, step_id)")
	if environmental_response_advance != null:
		assert(environmental_response_advance.has_method("advance"), "Environmental response service must implement advance(elapsed, conditions)")
	if relation_failure_advance != null:
		assert(relation_failure_advance.has_method("advance"), "Relation failure service must implement advance()")
	if quantity_replenishment_advance != null:
		assert(quantity_replenishment_advance.has_method("advance"), "Quantity replenishment service must implement advance(elapsed, conditions)")
	_dynamic_process_advance = dynamic_process_advance
	_actor_advance = actor_advance
	_actor_stimulus_provider = actor_stimulus_provider
	_dynamic_process_due_gate = dynamic_process_due_gate
	_semantic_event_projector = semantic_event_projector
	_weather_progression = weather_progression
	_weather_event_projector = weather_event_projector
	_environmental_response_advance = environmental_response_advance
	_relation_failure_advance = relation_failure_advance
	_quantity_replenishment_advance = quantity_replenishment_advance
	_growth_advance = growth_advance


func advance(elapsed: float, step):
	var diagnostics: Array[String] = []
	var events: Array = []
	var combined_change_set = SemanticChangeSet.new()
	var gradual_transitions: Array = []
	var weather_segments: Array = []

	if day_clock != null:
		day_clock.advance(elapsed)

	# Macro environment state advances first, but it also returns the exact elapsed
	# segments spent in each regime. Environmental responses consume those segments
	# so coarse/offline advancement cannot apply the final weather retroactively.
	if _weather_progression != null:
		var weather_result: Dictionary = _weather_progression.advance(elapsed)
		weather_segments = Array(weather_result.get("segments", []))
		if _weather_event_projector != null:
			events.append_array(_weather_event_projector.project(
				Array(weather_result.get("transitions", [])),
				step.step_id
			))

	# Gradual rules run segment by segment, so a rule never sees weather or property
	# values from a later segment. Dynamic processes take the whole step; they run
	# before the last segment's renewal, which keeps slow renewal after them.
	var segments: Array = weather_segments if _weather_progression != null else [{"elapsed": elapsed}]
	var regrown_units := 0
	for index in range(segments.size() - 1):
		_advance_response(segments[index], combined_change_set, gradual_transitions, diagnostics)
		regrown_units += _advance_renewal(segments[index], combined_change_set, diagnostics)
		_advance_growth(segments[index], combined_change_set, diagnostics, events)
	if not segments.is_empty():
		_advance_response(segments[-1], combined_change_set, gradual_transitions, diagnostics)
	if reactor != null:
		for segment in segments:
			reactor.add_time(float(segment.get("elapsed", 0.0)), Dictionary(segment.get("conditions", {})))
		var reaction: Dictionary = reactor.advance()
		combined_change_set.append_set(reaction.change_set)
		events.append_array(reaction.events)

	var process_elapsed: float = elapsed
	if _dynamic_process_due_gate != null:
		process_elapsed = _dynamic_process_due_gate.elapsed_for_step(elapsed, step.simulation_time)
	var process_result: Dictionary = _dynamic_process_advance.advance(process_elapsed)
	combined_change_set.append_set(process_result["change_set"])
	gradual_transitions.append_array(Array(process_result.get("transitions", [])))
	for diagnostic in process_result["diagnostics"]:
		diagnostics.append(String(diagnostic))

	# Renewal is a continuous World process: it does not wait for Wilson, perception
	# or due gates.
	if not segments.is_empty():
		regrown_units += _advance_renewal(segments[-1], combined_change_set, diagnostics)
		_advance_growth(segments[-1], combined_change_set, diagnostics, events)

	# Relation-failure thresholds are evaluated after all authoritative property
	# mutations for this environment step. They intentionally read raw World truth,
	# so freshly degraded bindings can detach in the same causal boundary without
	# consuming stale derived-profile caches.
	if _relation_failure_advance != null:
		var failure_result: Dictionary = _relation_failure_advance.advance()
		combined_change_set.append_set(failure_result["change_set"])
		for diagnostic in failure_result.get("diagnostics", []):
			diagnostics.append(String(diagnostic))

	if _semantic_event_projector != null:
		events.append_array(_semantic_event_projector.project(gradual_transitions, step.step_id))

	if _actor_advance != null:
		var stimuli: Dictionary = {}
		if _actor_stimulus_provider != null:
			stimuli = _actor_stimulus_provider.resolve(step)
		var actor_result: Dictionary = _actor_advance.advance(elapsed, stimuli)
		for diagnostic in actor_result["diagnostics"]:
			diagnostics.append(String(diagnostic))

	var result = WorldAdvanceResult.new(events, diagnostics, combined_change_set)
	result.regrown_units = regrown_units
	return result


## What committed events set off in the same step (InteractionReactor).
func react(committed_events: Array) -> WorldAdvanceResult:
	if reactor == null:
		return WorldAdvanceResult.new()
	var reaction: Dictionary = reactor.react(committed_events)
	var result = WorldAdvanceResult.new(reaction.events, [], reaction.change_set)
	result.body_effects = reaction.felt
	return result


func _advance_response(segment: Dictionary, combined_change_set, gradual_transitions: Array, diagnostics: Array[String]) -> void:
	if _environmental_response_advance == null:
		return
	var response_result: Dictionary = _environmental_response_advance.advance(
		float(segment.get("elapsed", 0.0)),
		Dictionary(segment.get("conditions", {}))
	)
	combined_change_set.append_set(response_result["change_set"])
	gradual_transitions.append_array(Array(response_result.get("transitions", [])))
	for diagnostic in response_result.get("diagnostics", []):
		diagnostics.append(String(diagnostic))


func _advance_growth(segment: Dictionary, combined_change_set, diagnostics: Array[String], events: Array) -> void:
	if _growth_advance == null:
		return
	var growth_result: Dictionary = _growth_advance.advance(
		float(segment.get("elapsed", 0.0)),
		Dictionary(segment.get("conditions", {}))
	)
	combined_change_set.append_set(growth_result["change_set"])
	events.append_array(growth_result["events"])
	for diagnostic in growth_result["diagnostics"]:
		diagnostics.append(String(diagnostic))


## Returns the whole units gained in this segment.
func _advance_renewal(segment: Dictionary, combined_change_set, diagnostics: Array[String]) -> int:
	if _quantity_replenishment_advance == null:
		return 0
	var renewal_result: Dictionary = _quantity_replenishment_advance.advance(
		float(segment.get("elapsed", 0.0)),
		Dictionary(segment.get("conditions", {}))
	)
	combined_change_set.append_set(renewal_result["change_set"])
	for diagnostic in renewal_result["diagnostics"]:
		diagnostics.append(String(diagnostic))
	return int(renewal_result["regrown_units"])
