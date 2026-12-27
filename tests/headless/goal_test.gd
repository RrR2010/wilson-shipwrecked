extends SceneTree

## Works that matter (DOMAIN_OPERATIONS.md §14): how much a goal pulls, several works
## of one kind and their bounds, the joy of finishing one, what a finished site does,
## and that what is familiar moves him less.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const Emotion = preload("res://src/domain/content/emotion_definition.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const ProjectStore = preload("res://src/domain/projects/project_store.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const SiteFunctions = preload("res://src/domain/world/site_functions.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const OngoingActRates = preload("res://src/application/simulation/ongoing_act_rates.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const SimulationStepContext = preload("res://src/application/simulation/simulation_step_context.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PACK := "res://content/first_island.json"
const Lifecycle = ProjectInstance.Lifecycle

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_the_pull_of_a_goal()
	_three_of_a_kind_and_no_more()
	_another_only_while_it_lacks()
	_what_does_not_hold_draws_him_less()
	_what_is_finished_stays_so_and_what_waits_shows_it()
	_a_second_one_is_the_same_after_a_load()
	_finishing_is_a_joy()
	_what_is_familiar_moves_him_less()
	_a_bed_gives_better_sleep()
	_a_rack_keeps_food()
	_nonsense_is_refused()
	_completed = true
	if _failures.is_empty() and _completed:
		print("PASS goal_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL goal_test: %d failure(s)" % _failures.size())
	quit(1)


## The table of the design (2026-12-27 needs design §4.3), for the farthest part.
func _the_pull_of_a_goal() -> void:
	for case in [
		# lack, ambition, pressure below its band, worth, above the idle floor
		[0.0, 0.0, 0.0, 0.10, false], [1.0, 0.0, 0.0, 0.25, true],
		[0.0, 1.0, 0.5, 0.2125, true], [0.0, 1.0, 0.8, 0.10, false], [0.0, 1.0, 0.25, 0.30625, true],
	]:
		var effort: float = Rules.effort_value(INF, 0, 0.0) * (Rules.AMBITION_EFFORT_SHARE if case[1] > 0.0 else 1.0)
		var worth: float = Rules.worth({Rules.Term.GOAL: Rules.goal_value(1.0, 0.0, case[0], case[1]), Rules.Term.EFFORT: effort},
				{Rules.Term.GOAL: Rules.band_weight(case[2])})
		_expect(is_equal_approx(worth, case[3]) and (worth > Rules.IDLE_FLOOR) == case[4], "%s gives %.4f" % [case, worth])
	_expect(is_equal_approx(Rules.goal_value(1.0, 1.0, 1.0, 1.0), Rules.TERM_MAX[Rules.Term.GOAL]), "at most 0.75")


func _three_of_a_kind_and_no_more() -> void:
	var store = ProjectStore.new()
	for index in 3:
		_expect(store.add(_work(store, "bed", Lifecycle.COMPLETED)), "number %d" % index)
	_expect(not store.add(_work(store, "bed", Lifecycle.ACTIVE)), "no fourth stands")
	store.instances()[0].lifecycle = Lifecycle.ABANDONED
	store.instances()[0].met.clear()
	_expect(store.add(_work(store, "bed", Lifecycle.ACTIVE)), "one that is gone leaves room")
	for index in 40:
		store.add(_work(store, "raft_%d" % index, Lifecycle.ABANDONED if index % 2 == 0 else Lifecycle.COMPLETED))
	_expect(store.instances().size() == ProjectStore.MAX_RECORDS, "bounded: %d" % store.instances().size())
	_expect(store.instances().filter(func(work): return work.definition_id.value == &"bed").size() == 3,
		"the oldest given up, with nothing standing, left first")


func _work(store, kind: String, lifecycle: int):
	var bindings = RoleBinding.new()
	var ordinal: int = store.next_ordinal()
	bindings.bind(&"site", RuntimeWorldRef.entity(DomainId.entity(StringName("%s_site_%d" % [kind, ordinal]))))
	var work = ProjectInstance.new(DomainId.new(DomainId.Kind.PROJECT_INSTANCE, StringName("%s~%d" % [kind, ordinal])),
			DomainId.new(DomainId.Kind.PROJECT_DEFINITION, StringName(kind)), bindings, lifecycle)
	work.ordinal = ordinal
	if lifecycle == Lifecycle.COMPLETED:
		work.met.assign([ProjectInstance.requirement(&"part", &"any")])
	return work


func _another_only_while_it_lacks() -> void:
	var rig = _rig()
	if rig == null:
		return
	var definition = _definition(rig, &"sleeping_place")
	_expect(rig.project_source._wants_one(definition), "the first he may always think of")
	var site = _build(rig, "bed_site", {"bed_frame": "pole", "bed_mat": "palm_frond", "bed_cushion": "blanket_scrap"}, Vector2(0, 40))
	var work = _work(rig.owners.projects, "sleeping_place", Lifecycle.COMPLETED)
	work.subject_bindings = RoleBinding.new()
	work.subject_bindings.bind(&"site", site)
	_expect(rig.owners.projects.add(work), "a bed stands")
	rig.owners.drives.set_value(&"energy", 0.0)
	_expect(not rig.project_source._wants_one(definition), "rested: no second bed")
	rig.owners.drives.set_value(&"energy", 0.9)
	_expect(not rig.project_source._wants_one(definition), "tired, but he does not know how far the first is")


func _what_does_not_hold_draws_him_less() -> void:
	var rig = _rig()
	if rig == null:
		return
	for step in 40:
		rig.step()
	rig.owners.drives.set_value(&"energy", 0.9)
	var offers := func(): return rig.project_source.generate().filter(func(offer): return offer.intention_id.value == &"raise")
	var before: Array = offers.call()
	_expect(not before.is_empty(), "tired and knowing how to spread, he thinks of a bed")
	if before.is_empty():
		return
	var pull := func(offer): return offer.reasons.filter(func(reason): return reason.term == Rules.Term.GOAL)[0].value
	# Two works may take the same stone: each offer is compared with its own earlier self.
	var work_of := func(offer): return offer.reasons.filter(func(reason): return reason.term == Rules.Term.GOAL)[0].key
	var earlier := {}
	for offer in before:
		earlier[[work_of.call(offer), offer.bindings.stable_key()]] = pull.call(offer)
	var key: String = before[0].bindings.stable_key()
	for index in 2:
		rig.owners.attention.count_try(AttentionStore.try_of(&"raise", before[0].bindings))
	for offer in offers.call():
		if offer.bindings.stable_key() == key:
			_expect(is_equal_approx(pull.call(offer), earlier.get([work_of.call(offer), key], 0.0) * AttentionStore.HOPE_AFTER_TRY), "twice in vain: %s" % pull.call(offer))


func _what_is_finished_stays_so_and_what_waits_shows_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	var works := {}
	for lifecycle in [Lifecycle.COMPLETED, Lifecycle.ACTIVE]:
		works[lifecycle] = _work(rig.owners.projects, "work_%d" % lifecycle, lifecycle)
		rig.owners.projects.add(works[lifecycle])
	var told := func(): return RunView._works(rig.owners.projects).map(func(work): return work.state)
	_expect(told.call() == ["active", "completed"], "the newest first: %s" % [told.call()])
	works[Lifecycle.ACTIVE].idle_seconds = 300.0
	_expect(told.call() == ["set_aside", "completed"], "nothing done for it in five minutes: %s" % [told.call()])
	for lifecycle in works:
		rig.progress._lower(works[lifecycle], 0.0)
	_expect(told.call() == ["abandoned", "completed"], "only what was not finished is given up: %s" % [told.call()])


func _a_second_one_is_the_same_after_a_load() -> void:
	var rig = _rig()
	if rig == null:
		return
	for lifecycle in [Lifecycle.COMPLETED, Lifecycle.PAUSED]:
		var work = _work(rig.owners.projects, "sleeping_place", lifecycle)
		work.met.assign([ProjectInstance.requirement(&"part", &"bed_frame")])
		work.parts_set = 2
		_expect(rig.owners.projects.add(work), "added")
	var copy = rig.restored_copy()
	if copy == null:
		_failures.append("no copy")
		return
	var told := func(from): return from.owners.projects.instances().map(func(work):
		return [work.id.value, work.lifecycle, work.met, work.parts_set, work.ordinal, work.subject_bindings.get_subject(&"site").sort_key()])
	_expect(told.call(copy) == told.call(rig) and copy.owners.projects.instances().size() == 2, "both: %s" % [told.call(copy)])
	_expect(copy.owners.projects.next_ordinal() == 3, "and the next is another")


func _finishing_is_a_joy() -> void:
	var rig = _rig()
	if rig == null:
		return
	var site = RuntimeWorldRef.entity(rig.owners.entities.entities()[0].id)
	for effort in [1, 3]:
		rig.emotions.clear()
		var raised: Array = rig.appraisal.appraise_completions([{"site": site, "kind": &"bed_site", "action": &"lay_over", "effort": effort}])
		_expect(raised.size() == 1 and raised[0].appraisal == Emotion.REACHED_AFTER_EFFORT and raised[0].intensity() >= 0.45,
			"with no setback at all he is glad: %s" % [raised.map(func(state): return [state.emotion, state.intensity()])])


func _what_is_familiar_moves_him_less() -> void:
	var rig = _rig()
	if rig == null:
		return
	var food = RuntimeWorldRef.entity(rig.owners.entities.entities()[0].id)
	var kinds := {&"target": &"mushroom"}
	var felt: Array = []
	for bite in 6:
		var prior = rig.owners.experience.entry(&"eat", kinds)
		var fresh: float = 1.0 if prior == null else prior.freshness()
		felt.append(_savour(rig, food, kinds, fresh))
		rig.owners.experience.record(&"eat", kinds, &"ate", {&"hunger": 0.5})
	_expect(felt[0] >= 0.5, "the first in full: %s" % [felt])
	for bite in range(1, 5):
		_expect(felt[bite] < felt[bite - 1], "each again a little less: %s" % [felt])
	_expect(felt[1] < 0.3 and felt[5] <= 0.11, "until nothing shows: %s" % [felt])
	rig.owners.experience.advance(900.0)
	_expect(_savour(rig, food, kinds, rig.owners.experience.entry(&"eat", kinds).freshness()) >= 0.5, "after long without it, as the first time")


func _savour(rig, food, kinds: Dictionary, fresh: float) -> float:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", food)
	rig.emotions.clear()
	rig.appraisal.appraise(PerceptionResult.new(), [{
		"action": &"eat", "kinds": kinds, "bindings": bindings, "outcome": &"ate", "relief": {&"hunger": 0.5}, "harm": 0.0,
		"times": 1, "failures": 0, "new": false, "fresh": fresh, "lesson": Lesson.new(),
	}], 0.0)
	# Only the savouring fades with familiarity: relief of a pressing need shows every time (A2b).
	var savoured: Array = rig.emotions.active().filter(func(state): return state.appraisal == Emotion.SAVOURED)
	return savoured.reduce(func(most, state): return maxf(most, state.intensity()), 0.0)


func _a_bed_gives_better_sleep() -> void:
	var rig = _rig()
	if rig == null:
		return
	var parts := {"bed_frame": "pole"}
	var here: Vector2 = rig.owners.wilson_world_state.point
	var site = _build(rig, "bed_site", parts, here)
	var sleep = rig.content.get_action_definition_by_name(&"sleep")
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	_expect(rig.runtime.action_execution.start(&"night", sleep, rig.content.get_action_resolution_definition(&"sleep_default"), bindings) != null, "asleep")
	var rates = OngoingActRates.new(rig.runtime.action_execution, rig.content, null, &"actor", rig.runtime.world_query, rig.owners.entities)
	var plain: float = rates.rates({})[&"energy"]
	_attach(rig, "palm_frond", site, "bed_mat", here)
	var rested: float = rates.rates({})[&"energy"]
	_expect(plain < 0.0 and is_equal_approx(rested, plain * 1.5), "only whole does it give more: %s, then %s" % [plain, rested])
	rig.owners.wilson_world_state.point = here + Vector2(10, 0)
	_expect(is_equal_approx(rates.rates({})[&"energy"], plain), "and only beside it")
	rig.owners.wilson_world_state.point = here
	rig.owners.relations.remove_relation(rig.owners.relations.find_relations(DomainId.relation_type(&"attached_to"), null, site)[0])
	_expect(is_equal_approx(rates.rates({})[&"energy"], plain), "until a part is gone")


func _a_rack_keeps_food() -> void:
	var rig = _rig()
	if rig == null:
		return
	var at := Vector2(0, 40)
	var site = _build(rig, "rack_site", {"rack_leg_a": "pole", "rack_leg_b": "pole", "rack_line": "fiber_vine"}, at)
	var hung = _put(rig, "mushroom", at)
	var left = _put(rig, "mushroom", at)
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"hangs_from"), hung, site))
	for index in 400:
		rig.runtime.world_advance.advance(0.5, SimulationStepContext.new(StringName("step_%d" % index), 0.5, index * 0.5, null, [], []))
	var decay := func(thing): return float(rig.runtime.world_query.get_instance_property(thing, DomainId.property(&"decay")))
	_expect(decay.call(left) > 0.1 and absf(decay.call(hung) / decay.call(left) - 0.3) < 0.01,
		"what hangs there rots slower: %s against %s" % [decay.call(hung), decay.call(left)])


func _rig():
	var pack: Dictionary = ContentPackLoader.read(PACK)
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	_expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"cautious"), {})
	_expect(failure.is_empty(), failure)
	return rig if failure.is_empty() else null


func _definition(rig, id: StringName):
	return rig.content.site_project_definitions().filter(func(definition): return definition.id.value == id)[0]


func _put(rig, type: String, at: Vector2):
	var entity = EntityInstance.new(DomainId.entity(StringName("made_%d" % rig.owners.entities.entities().size())),
			DomainId.entity_type(StringName(type)), rig.owners.wilson_world_state.place_id)
	entity.point = at
	_expect(rig.owners.entities.add_entity(entity).ok, "put %s" % type)
	return RuntimeWorldRef.entity(entity.id)


func _attach(rig, type: String, site, slot: String, at: Vector2) -> void:
	_expect(rig.owners.relations.add_relation(WorldRelation.new(
		DomainId.relation_type(&"attached_to"), _put(rig, type, at), site, DomainId.assembly_slot(StringName(slot)))).ok, "attached %s" % slot)


## A site with these parts, as the World would have it: slot -> type.
func _build(rig, host: String, parts: Dictionary, at: Vector2):
	var site = _put(rig, host, at)
	for slot in parts:
		_attach(rig, parts[slot], site, slot, at)
	return site


func _nonsense_is_refused() -> void:
	for wrong in [{"flies": {"factor": 1}}, {"rests": {"factor": 0.5, "metres": 3, "draws": 30}}, {"rests": {"factor": 2}}, {"dries": {}}, {"dries": {"rot": -1}}, []]:
		_expect(SiteFunctions.problem(wrong) != "", "refused: %s" % [wrong])
	var pack: Dictionary = ContentPackLoader.read(PACK)
	for assembly in pack["assemblies"]:
		if assembly.has("functions") and assembly["functions"].has("dries"):
			assembly["functions"]["dries"]["no_such_effect"] = 1.0
	_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "an effect nobody knows")


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
