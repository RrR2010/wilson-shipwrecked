class_name SimulationOrchestrator
extends RefCounted

const ActionProgressResult = preload("res://src/domain/actions/action_progress_result.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const SimulationStepResult = preload("res://src/application/simulation/simulation_step_result.gd")
const SimulationStepTrace = preload("res://src/infrastructure/diagnostics/simulation_step_trace.gd")
const ReconsiderationGate = preload("res://src/application/simulation/reconsideration_gate.gd")
const ActivityStep = preload("res://src/domain/cognition/activity_step.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")

## Thin application-layer coordinator. Owns deterministic ordering only.
## Durable truth remains in World, ActionExecution, Wilson Cognition and Projects owners.
##
## Authoritative ordering:
## world progression -> derived invalidation -> action progression
## -> committed outcome application -> derived invalidation -> grounded drive/project/intention progression
## -> current intention execution progression -> committed-event lifecycle propagation
## -> event + passive spatial perception -> immediate Wilson learning
## -> due-gated drive progression -> perception/external trigger derivation
## -> reconsideration gating -> candidate generation/routing when admitted
## -> selected intention commit -> optional execution through composed application ports.

var _world_advance
var _action_execution
var _world_commands
var _derived_invalidator
var _activity_query
var _perception_access
var _perception
var _learning
var _opportunity_service
var _belief_store
var _opportunity_definitions: Array
var _decision_router
var _decision_commit
var _trace_sink
var _drive_progression
var _drive_candidate_source
var _project_contribution
var _project_candidate_source
var _additional_candidate_sources: Array
var _immediate_threat_candidate_source
var _reconsideration_gate
var _passive_perception_source
var _perception_trigger_source
var _lifecycle_event_coordinator
var _selected_intention_executor
var _drive_due_gate
var _grounded_drive_consequence
var _perceived_habit_candidate_source
var _grounded_intention_completion
var _container_inspection_evidence
var _experience_recorder
var _body_weakening
var _emotion_appraisal
var _lesson_consequences
var _suspicion
var _own_act_evidence
var _refused_attempt_evidence
var _episodic_memory
var _thoughts
## AttentionService and HappeningService; null where nothing paces him.
var _attention
var _happenings
## BoredomService, or null.
var _boredom
var _malformed_candidate_reported := false


func _init(
	world_advance,
	action_execution,
	world_commands,
	derived_invalidator,
	activity_query,
	perception_access,
	perception,
	learning,
	opportunity_service,
	belief_store,
	opportunity_definitions: Array,
	decision_router,
	decision_commit,
	trace_sink,
	drive_progression = null,
	drive_candidate_source = null,
	project_contribution = null,
	project_candidate_source = null,
	additional_candidate_sources: Array = [],
	immediate_threat_candidate_source = null,
	reconsideration_gate = null,
	passive_perception_source = null,
	perception_trigger_source = null,
	lifecycle_event_coordinator = null,
	selected_intention_executor = null,
	drive_due_gate = null,
	grounded_drive_consequence = null,
	perceived_habit_candidate_source = null,
	grounded_intention_completion = null,
	container_inspection_evidence = null,
	experience_recorder = null,
	body_weakening = null,
	emotion_appraisal = null,
	suspicion = null,
	lesson_consequences = null,
	own_act_evidence = null,
	refused_attempt_evidence = null,
	episodic_memory = null,
	thoughts = null,
	attention = null,
	happenings = null,
	boredom = null
) -> void:
	assert(world_advance != null, "SimulationOrchestrator requires world advance service")
	assert(action_execution != null, "SimulationOrchestrator requires action execution")
	assert(world_commands != null, "SimulationOrchestrator requires World command port")
	assert(derived_invalidator != null, "SimulationOrchestrator requires derived state invalidator")
	assert(activity_query != null, "SimulationOrchestrator requires activity query")
	assert(perception_access != null, "SimulationOrchestrator requires perception access resolver")
	assert(perception != null, "SimulationOrchestrator requires perception service")
	assert(learning != null, "SimulationOrchestrator requires learning coordinator")
	assert(opportunity_service != null, "SimulationOrchestrator requires opportunity service")
	assert(belief_store != null, "SimulationOrchestrator requires BeliefStore")
	assert(decision_router != null, "SimulationOrchestrator requires decision router")
	assert(decision_commit != null, "SimulationOrchestrator requires decision commit coordinator")
	assert(trace_sink != null, "SimulationOrchestrator requires trace sink")
	assert(drive_candidate_source == null or drive_progression != null, "Drive candidate source requires drive progression")
	assert(drive_due_gate == null or drive_progression != null, "Drive due gate requires drive progression")
	assert((project_contribution == null) == (project_candidate_source == null), "Project contribution and candidate source must be provided together")
	for source in additional_candidate_sources:
		assert(source != null and source.has_method("generate"), "Additional candidate sources must implement generate()")
	if immediate_threat_candidate_source != null:
		assert(immediate_threat_candidate_source.has_method("generate"), "Immediate threat source must implement generate(perception_result)")
	if passive_perception_source != null:
		assert(passive_perception_source.has_method("collect"), "Passive perception source must implement collect(step_context)")
	if perception_trigger_source != null:
		assert(perception_trigger_source.has_method("derive"), "Perception trigger source must implement derive(perception_result)")
	if lifecycle_event_coordinator != null:
		assert(lifecycle_event_coordinator.has_method("process"), "Lifecycle event coordinator must implement process(committed_events)")
	if selected_intention_executor != null:
		assert(selected_intention_executor.has_method("apply"), "Selected intention executor must implement apply(current_intention)")
	if drive_due_gate != null:
		assert(drive_due_gate.has_method("elapsed_for_step"), "Drive due gate must implement elapsed_for_step()")
	if grounded_drive_consequence != null:
		assert(grounded_drive_consequence.has_method("apply_grounded"), "Grounded drive consequence must implement apply_grounded(outcome, world_commit_result)")
	if perceived_habit_candidate_source != null:
		assert(perceived_habit_candidate_source.has_method("generate"), "Perceived habit source must implement generate(perception_result)")
	if grounded_intention_completion != null:
		assert(grounded_intention_completion.has_method("apply_grounded"), "Grounded intention completion must implement apply_grounded(outcome, world_commit_result)")
	_world_advance = world_advance
	_action_execution = action_execution
	_world_commands = world_commands
	_derived_invalidator = derived_invalidator
	_activity_query = activity_query
	_perception_access = perception_access
	_perception = perception
	_learning = learning
	_opportunity_service = opportunity_service
	_belief_store = belief_store
	_opportunity_definitions = opportunity_definitions.duplicate()
	_decision_router = decision_router
	_decision_commit = decision_commit
	_trace_sink = trace_sink
	_drive_progression = drive_progression
	_drive_candidate_source = drive_candidate_source
	_project_contribution = project_contribution
	_project_candidate_source = project_candidate_source
	_additional_candidate_sources = additional_candidate_sources.duplicate()
	_immediate_threat_candidate_source = immediate_threat_candidate_source
	_reconsideration_gate = reconsideration_gate if reconsideration_gate != null else ReconsiderationGate.new()
	_passive_perception_source = passive_perception_source
	_perception_trigger_source = perception_trigger_source
	_lifecycle_event_coordinator = lifecycle_event_coordinator
	_selected_intention_executor = selected_intention_executor
	_drive_due_gate = drive_due_gate
	_grounded_drive_consequence = grounded_drive_consequence
	_perceived_habit_candidate_source = perceived_habit_candidate_source
	_grounded_intention_completion = grounded_intention_completion
	_container_inspection_evidence = container_inspection_evidence
	_experience_recorder = experience_recorder
	_body_weakening = body_weakening
	_emotion_appraisal = emotion_appraisal
	_suspicion = suspicion
	_lesson_consequences = lesson_consequences
	_own_act_evidence = own_act_evidence
	_refused_attempt_evidence = refused_attempt_evidence
	_episodic_memory = episodic_memory
	_thoughts = thoughts
	_attention = attention
	_happenings = happenings
	_boredom = boredom


func advance(step):
	assert(step != null, "advance requires SimulationStepContext")
	var trace = SimulationStepTrace.new(step.step_id)
	trace.record_input(&"elapsed", step.elapsed)
	trace.record_input(&"simulation_time", step.simulation_time)

	# Replay-safe projection after restore or a missed post-commit Projects delivery.
	if _project_contribution != null and _project_contribution.has_method("reconcile"):
		trace.record_result(&"project_receipt_reconciliation", _project_contribution.reconcile())

	if _happenings != null:
		_happenings.advance(step.elapsed)
	if _attention != null:
		_attention.advance(step.elapsed)

	var world_advance_result = _world_advance.advance(step.elapsed, step)
	assert(world_advance_result != null, "world advance must return WorldAdvanceResult")
	trace.record_result(&"world_advance", world_advance_result)
	if world_advance_result.change_set != null and not world_advance_result.change_set.is_empty():
		var world_invalidation_result = _derived_invalidator.apply(world_advance_result.change_set)
		trace.record_result(&"world_derived_invalidation", world_invalidation_result)
		_notify_passive_semantic_changes(world_advance_result.change_set)

	var felt_harm: Dictionary = world_advance_result.felt_harm.duplicate()
	if _body_weakening != null and _body_weakening.has_method("apply_blows"):
		felt_harm.merge(_body_weakening.apply_blows(world_advance_result.events))

	var action_progress = null
	var commit_result = null
	var drive_consequence_result = null
	var intention_completion_result = null
	var project_progress = null
	var body_harm := 0.0
	var execution_id: StringName = _activity_query.active_execution_id()
	if execution_id != &"":
		action_progress = _action_execution.advance(execution_id, step.elapsed)
		trace.record_result(&"action_progress", action_progress)
		if action_progress != null and action_progress.new_outcome != null:
			commit_result = _world_commands.apply_outcome(action_progress.new_outcome)
			trace.record_result(&"world_commit", commit_result)
			if commit_result.ok:
				var invalidation_result = _derived_invalidator.apply(commit_result.change_set)
				trace.record_result(&"derived_invalidation", invalidation_result)
				_notify_passive_semantic_changes(commit_result.change_set)
			if _world_advance.has_method("apply_grounded"):
				_world_advance.apply_grounded(commit_result)
			if _grounded_drive_consequence != null:
				drive_consequence_result = _grounded_drive_consequence.apply_grounded(action_progress.new_outcome, commit_result)
				trace.record_result(&"drive_consequence", drive_consequence_result)
			if _body_weakening != null:
				body_harm = _body_weakening.apply_grounded(action_progress.new_outcome, commit_result)
				trace.record_result(&"body_weakening", body_harm)
			if _project_contribution != null:
				project_progress = _project_contribution.apply_grounded(action_progress.new_outcome, commit_result)
				trace.record_result(&"project_progression", project_progress)
			if _grounded_intention_completion != null:
				intention_completion_result = _grounded_intention_completion.apply_grounded(action_progress.new_outcome, commit_result)
				trace.record_result(&"intention_completion", intention_completion_result)

	# What the act set off belongs to this step, before he looks.
	var reaction = null
	var body_effects: Array = []
	if commit_result != null and commit_result.ok and _world_advance.has_method("react"):
		reaction = _world_advance.react(commit_result.events)
		if not reaction.change_set.is_empty():
			trace.record_result(&"reaction_invalidation", _derived_invalidator.apply(reaction.change_set))
			_notify_passive_semantic_changes(reaction.change_set)
		# A blow his own act brought on him is what that act did to him.
		if _body_weakening != null and _body_weakening.has_method("apply_blows"):
			for harm in _body_weakening.apply_blows(reaction.events).values():
				body_harm += harm
		body_effects = BodyEffect.gathered(reaction.body_effects)
		if _body_weakening != null and _body_weakening.has_method("apply_felt"):
			body_harm += _body_weakening.apply_felt(body_effects)
		if _grounded_drive_consequence != null and _grounded_drive_consequence.has_method("apply_felt"):
			_grounded_drive_consequence.apply_felt(body_effects, drive_consequence_result)
		if body_effects.any(func(one): return one.effect == BodyEffect.THROW_DOWN):
			_action_execution.cut_short(execution_id)
	trace.record_result(&"body_effects", body_effects)

	# While something holds him he does not go on with his walk.
	var busy_with = _activity_query.current_intention()
	var only_walking: bool = busy_with != null and busy_with.steps.all(func(remaining): return remaining.kind == ActivityStep.Kind.MOVE)
	var intention_execution_progress = null
	if _attention == null or not _attention.holds():
		intention_execution_progress = _progress_intention_execution(step, action_progress, commit_result)
	trace.record_result(&"intention_execution_progression", intention_execution_progress)

	var committed_events: Array = world_advance_result.events.duplicate()
	if commit_result != null and commit_result.ok:
		committed_events.append_array(commit_result.events)
	if reaction != null:
		committed_events.append_array(reaction.events)
	trace.record_result(&"committed_events", committed_events)

	if _happenings != null:
		_happenings.begin_all(committed_events)

	if _lifecycle_event_coordinator != null:
		var lifecycle_event_result = _lifecycle_event_coordinator.process(committed_events)
		trace.record_result(&"lifecycle_events", lifecycle_event_result)

	# Refused acts changed nothing, so only perception hears of them.
	var perceptible_events: Array = committed_events.duplicate()
	if intention_execution_progress != null:
		perceptible_events.append_array(intention_execution_progress.get("events", []))
	var access_by_execution: Dictionary = _perception_access.resolve(perceptible_events, step)
	trace.record_result(&"perception_access", access_by_execution)
	var event_perception = _perception.perceive(perceptible_events, access_by_execution)
	var passive_perception = PerceptionResult.new()
	if _passive_perception_source != null:
		passive_perception = _passive_perception_source.collect(step)
		assert(passive_perception != null, "Passive perception source must return PerceptionResult")
	trace.record_result(&"passive_perception", passive_perception)
	var perception_result = _merge_perception(event_perception, passive_perception)
	if _container_inspection_evidence != null:
		var inspection = _container_inspection_evidence.collect(null if action_progress == null else action_progress.new_outcome, commit_result)
		trace.record_result(&"container_inspection_perception", inspection)
		perception_result = _merge_perception(perception_result, inspection)
	if _own_act_evidence != null:
		var own = _own_act_evidence.collect(null if action_progress == null else action_progress.new_outcome, commit_result)
		trace.record_result(&"own_act_perception", own)
		perception_result = _merge_perception(perception_result, own)
	if _refused_attempt_evidence != null:
		perception_result = _merge_perception(perception_result, _refused_attempt_evidence.collect(perception_result))
	trace.record_result(&"perception", perception_result)

	var noticed: bool = _attention != null and _attention.notice(perception_result)

	# What he did is filed under what he believed he did it to, before this step's
	# perception can show that the thing is something else now.
	var recorded: Array = []
	if _experience_recorder != null:
		var outcome_id: StringName = &""
		if action_progress != null and action_progress.new_outcome != null:
			outcome_id = action_progress.new_outcome.execution_id
		recorded = _experience_recorder.record(
			perception_result, outcome_id, drive_consequence_result, step.elapsed, body_harm, felt_harm
		)
		trace.record_result(&"experience", recorded)

	var raised_emotions: Array = []
	if _emotion_appraisal != null:
		raised_emotions = _emotion_appraisal.appraise(perception_result, recorded, step.elapsed, body_effects)
		if _project_contribution != null and _project_contribution.has_method("take_completions"):
			raised_emotions.append_array(_emotion_appraisal.appraise_completions(_project_contribution.take_completions()))
		trace.record_result(&"emotions_raised", raised_emotions)
		# A thing is remembered as he took it to be, before this step shows otherwise.
		if _episodic_memory != null:
			_episodic_memory.witness(_emotion_appraisal.take_moments())

	# Before he learns from it, what he has never seen is still unknown to him.
	if _project_contribution != null and _project_contribution.has_method("notice"):
		_project_contribution.notice(perception_result, recorded)

	var learning_result = _learning.process(perception_result)
	trace.record_result(&"immediate_learning", learning_result)
	# Liking, habit and episodes follow the emotion, which felt the lesson with
	# the liking held before it.
	if _lesson_consequences != null:
		_lesson_consequences.apply(recorded)
	# Interest moves on what he has just learned about his sites.
	if _project_contribution != null and _project_contribution.has_method("advance_interest"):
		_project_contribution.advance_interest(step.elapsed)
	if _suspicion != null:
		var losses: Array = []
		if _project_contribution != null and _project_contribution.has_method("take_losses"):
			losses = _project_contribution.take_losses()
		var blamed: Array = _suspicion.process(perception_result, learning_result, recorded, losses)
		if _emotion_appraisal != null:
			raised_emotions.append_array(_emotion_appraisal.appraise_suspicions(blamed))
	if _episodic_memory != null:
		raised_emotions.append_array(_episodic_memory.settle(
			perception_result, recorded, [] if _emotion_appraisal == null else _emotion_appraisal.take_moments(), step.elapsed))
		trace.record_result(&"recall", _episodic_memory.last_recall)
	var expectation_stale := false
	if _learning.has_method("advance"):
		expectation_stale = bool(_learning.advance(step.elapsed))
	trace.record_result(&"belief_expectation_stale", expectation_stale)
	if _boredom != null:
		trace.record_result(&"boredom_relief", _boredom.step(step.elapsed, perception_result, recorded))

	if _decision_commit.has_method("advance_agenda"):
		_decision_commit.advance_agenda(step.elapsed)
	if _decision_commit.has_method("note_tries"):
		_decision_commit.note_tries(recorded)

	var drive_progress = null
	if _drive_progression != null:
		var drive_elapsed: float = step.elapsed
		if _drive_due_gate != null:
			drive_elapsed = _drive_due_gate.elapsed_for_step(step.elapsed, step.simulation_time)
		trace.record_result(&"drive_due_elapsed", drive_elapsed)
		drive_progress = _drive_progression.advance(drive_elapsed)
		trace.record_result(&"drive_progression", drive_progress)

	if _body_weakening != null:
		_body_weakening.advance(step.elapsed)

	var raw_triggers: Array = [] if step.trigger_set == null else Array(step.trigger_set).duplicate()
	# A finished step of a longer activity is not the end of what Wilson is doing.
	var activity_continues: bool = intention_execution_progress != null and intention_execution_progress.get("continuing", false)
	if action_progress is ActionProgressResult and action_progress.completed and not activity_continues:
		raw_triggers.append(ReconsiderationGate.Trigger.ACTION_OR_INTENTION_COMPLETION)
	if intention_execution_progress != null and intention_execution_progress.get("trigger", -1) >= 0:
		raw_triggers.append(intention_execution_progress["trigger"])
	var perception_triggers: Array = []
	if _perception_trigger_source != null:
		perception_triggers = _perception_trigger_source.derive(perception_result)
		raw_triggers.append_array(perception_triggers)
	trace.record_result(&"perception_reconsideration_triggers", perception_triggers)
	if drive_progress != null and drive_progress.has_method("requires_reconsideration") and drive_progress.requires_reconsideration():
		raw_triggers.append(ReconsiderationGate.Trigger.DRIVE_URGENCY_CHANGE)
	if not raised_emotions.is_empty():
		raw_triggers.append(ReconsiderationGate.Trigger.MAJOR_EVENT_OR_OPPORTUNITY)
	if expectation_stale:
		raw_triggers.append(ReconsiderationGate.Trigger.PERIODIC_REVIEW)
	# Something was not where Wilson remembered it.
	if learning_result is Dictionary and not learning_result.get("expectation_mismatches", []).is_empty():
		raw_triggers.append(ReconsiderationGate.Trigger.ACTION_INVALIDATION)
	if _attention != null:
		var ended: bool = busy_with != null and _activity_query.current_intention() == null
		_attention.learned(recorded)
		if _project_contribution != null and _project_contribution.has_method("take_given_up"):
			for site in _project_contribution.take_given_up():
				_attention.gives_up(site)
		if _project_contribution != null and _project_contribution.has_method("take_let_go") and _project_contribution.take_let_go():
			_attention.drops_pursuit()
		if _decision_commit.has_method("take_let_go") and _decision_commit.take_let_go():
			_attention.drops_pursuit()
		if ended:
			_attention.activity_ended(busy_with)
		raw_triggers = _attention.settle(raw_triggers, step.elapsed, raised_emotions, ended, ended and only_walking, noticed)
	var admitted_triggers: Array[int] = _reconsideration_gate.coalesce(raw_triggers)
	trace.record_result(&"reconsideration_triggers", admitted_triggers)
	var candidates: Array = []
	var decision_result = null
	var intention_commit = null
	var intention_execution = null
	if _reconsideration_gate.should_reconsider(admitted_triggers):
		candidates = _opportunity_service.generate(
			perception_result,
			_belief_store,
			_opportunity_definitions
		)
		if _immediate_threat_candidate_source != null:
			var threat_candidates: Array = _immediate_threat_candidate_source.generate(perception_result)
			candidates.append_array(threat_candidates)
			trace.record_result(&"immediate_threat_candidates", threat_candidates)
		if _drive_candidate_source != null:
			candidates.append_array(_drive_candidate_source.generate())
		if _project_candidate_source != null:
			candidates.append_array(_project_candidate_source.generate())
		for source in _additional_candidate_sources:
			candidates.append_array(source.generate())
		if _perceived_habit_candidate_source != null:
			var habit_candidates: Array = _perceived_habit_candidate_source.generate(perception_result)
			candidates.append_array(habit_candidates)
			trace.record_result(&"perceived_habit_candidates", habit_candidates)
		# A malformed producer must not poison DecisionRouter or CurrentIntentionStore.
		var valid_candidates: Array = []
		for candidate in candidates:
			if candidate == null or candidate.intention_id == null or candidate.bindings == null:
				if not _malformed_candidate_reported:
					push_error("Malformed decision candidate from source: %s" % (str(candidate.provenance) if candidate != null else "null candidate"))
					_malformed_candidate_reported = true
				continue
			valid_candidates.append(candidate)
		candidates = valid_candidates
		candidates.sort_custom(func(a, b): return a.stable_key() < b.stable_key())
		trace.record_result(&"decision_candidates", candidates)
		decision_result = _decision_router.resolve(candidates, _activity_query.current_intention())
		trace.record_result(&"decision", decision_result)
		var rise: Dictionary = {} if _attention == null or decision_result.regime != &"switch" \
				else _attention.rise_from(_activity_query.current_intention())
		intention_commit = _decision_commit.apply(decision_result, step.step_id)
		if _drive_progression != null and _drive_progression.has_method("took_up"):
			_drive_progression.took_up(decision_result)
		trace.record_result(&"intention_commit", intention_commit)
		if _project_contribution != null and _project_contribution.has_method("take_up_selected") \
				and intention_commit != null and intention_commit.ok:
			_project_contribution.take_up_selected(_activity_query.current_intention())
		if _project_contribution != null and _project_contribution.has_method("review_blocked") and decision_result.agenda != null:
			_project_contribution.review_blocked(decision_result.agenda.blocked_works)
		if intention_commit != null and intention_commit.ok and not rise.is_empty():
			_attention.rises(rise)
		elif _attention != null and intention_commit != null and intention_commit.ok and "last_record" in _decision_router \
				and _attention.shows_first(_decision_router.last_record):
			pass
		elif _selected_intention_executor != null and intention_commit != null and intention_commit.ok:
			intention_execution = _selected_intention_executor.apply(_activity_query.current_intention())
		trace.record_result(&"intention_execution", intention_execution)
		if _attention != null and "last_record" in _decision_router:
			_attention.took_up(_decision_router.last_record)
	else:
		trace.record_result(&"decision_candidates", candidates)
		trace.record_result(&"decision", null)
		trace.record_result(&"intention_commit", null)
		trace.record_result(&"intention_execution", null)

	if _thoughts != null:
		trace.record_result(&"thought", _thoughts.update(
			perception_result, null if _episodic_memory == null else _episodic_memory.last_recall, raised_emotions,
			_decision_router.last_record if decision_result != null and "last_record" in _decision_router else null, step.elapsed))

	var result = SimulationStepResult.new(
		step.step_id,
		world_advance_result,
		action_progress,
		perception_result,
		learning_result,
		candidates,
		decision_result,
		intention_commit,
		commit_result
	)
	trace.complete(result)
	_trace_sink.record(trace)
	return result


func _progress_intention_execution(step, action_progress, commit_result):
	if _selected_intention_executor == null or not _selected_intention_executor.has_method("advance"):
		return null
	var current = _activity_query.current_intention()
	if commit_result != null and not commit_result.ok and _selected_intention_executor.has_method("commit_rejected"):
		var rejected: Dictionary = _selected_intention_executor.commit_rejected(current, action_progress.new_outcome.execution_id)
		if rejected.get("handled", false):
			return rejected
	if _selected_intention_executor.has_method("advance_activity"):
		return _selected_intention_executor.advance_activity(current, step.elapsed)
	return _selected_intention_executor.advance(current)


func _notify_passive_semantic_changes(change_set) -> void:
	if _passive_perception_source == null or change_set == null or change_set.is_empty():
		return
	if _passive_perception_source.has_method("notify_semantic_changes"):
		_passive_perception_source.notify_semantic_changes(change_set)


func _merge_perception(first, second):
	var observed_events: Array = first.observed_events.duplicate()
	observed_events.append_array(second.observed_events)
	var evidence: Array = first.evidence.duplicate()
	evidence.append_array(second.evidence)
	var diagnostics: Array[String] = first.diagnostics.duplicate()
	diagnostics.append_array(second.diagnostics)
	var coverage: Array = first.coverage.duplicate()
	coverage.append_array(second.coverage)
	return PerceptionResult.new(observed_events, evidence, diagnostics, coverage)
