extends "res://tests/headless/support/emotion_case.gd"

## Project system, PR 6 (#154): a project born of an idea (proposal §5 and §11 test 7).
## Exploring rarely makes him think of a work whose interactions he does not know; he
## guesses what each part must show and may be wrong; three failures make it
## unworkable until he learns the interactions himself.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const ActionEffect = preload("res://src/domain/actions/action_effect.gd")
const ActionOutcome = preload("res://src/domain/actions/action_outcome.gd")
const RunRandomState = preload("res://src/domain/core/run_random_state.gd")
const Ideas = preload("res://src/domain/cognition/project_idea_store.gd")
const ProjectIdeaService = preload("res://src/domain/projects/project_idea_service.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")

const ISLAND := "res://tests/headless/fixtures/project_disaster_island.json"
const SITE := "pole_1~frame_assembly~1"
const BUILDING := ["drive_in", "spread", "lash"]
const SUPPORT := "component.structural_member"


func _fixture() -> String:
	return ISLAND


func _run() -> void:
	_an_idea_is_born_from_exploring_and_is_the_same_for_the_same_key()
	_a_wrong_guess_fails_changes_and_ends_unworkable()
	_three_failures_on_the_top_leave_the_base_standing()
	_a_standing_stage_proves_it()
	_learning_what_was_missing_brings_it_back()
	_an_idea_left_alone_is_set_aside_and_may_come_back()
	_it_is_the_same_after_a_load()
	_over_many_seeds_it_stays_rare()
	_completed = true


func _an_idea_is_born_from_exploring_and_is_the_same_for_the_same_key() -> void:
	var rig = _idea_island()
	if rig == null:
		return
	var idea = rig.owners.project_ideas.open_idea()
	_expect(idea != null and idea.definition_id.value == &"rain_frame", "he thinks of it")
	if idea == null:
		return
	_expect(rig.owners.project_ideas.wait > 590.0 and rig.owners.project_ideas.wait <= 600.0,
		"no other for ten minutes: %s" % rig.owners.project_ideas.wait)
	_expect_equal(idea.guesses.size(), 4, "a guess per slot")
	_expect(idea.guesses.values().all(func(cue): return cue.begins_with("component.") and cue != "component.graspable"),
		"guesses name what a part shows, not what lets him hold it: %s" % [idea.guesses])
	_expect_equal(idea.guesses["post_a"], idea.guesses["post_b"], "slots of one act share a guess")
	var again = _rig_without_knowledge(rig.owners.run_random.run_seed)
	_look(again)
	var twin = again.owners.project_ideas.open_idea()
	_expect(twin != null and twin.inspiration.equals(idea.inspiration) and twin.guesses == idea.guesses, "the same key gives the same idea")
	_expect_equal(again.ideas.consider(), null, "and nothing more from the same things")
	print("trace: born          from %s, guesses %s" % [idea.inspiration.id.value, idea.guesses])


func _a_wrong_guess_fails_changes_and_ends_unworkable() -> void:
	var rig = _idea_island(func(idea): return idea.guesses["post_a"] != SUPPORT)
	if rig == null:
		return
	var idea = rig.owners.project_ideas.open_idea()
	var first: String = idea.guesses["post_a"]
	var offers := _founding(rig)
	_expect(not offers.is_empty(), "the idea opens the project")
	_expect(offers.keys().all(func(part): return _cue_of(part) == first), "only parts showing his guess: %s for %s" % [offers.keys(), first])
	if offers.is_empty():
		return
	var part: String = offers.keys()[0]
	rig.commit.apply(DecisionSelectionResult.new(offers[part], &"test"), &"step")
	_finish(rig)
	_look(rig)
	_expect_equal([idea.failures, idea.status], [1, Ideas.Status.HYPOTHESIS], "the real requirement decides: it did not stay")
	_expect(rig.owners.projects.instances().is_empty(), "no work without a part that holds")
	var second: String = idea.guesses["post_a"]
	_expect(second != first and idea.tried["post_a"] == [first] and idea.guesses["post_b"] == second,
		"the guess changes: %s then %s, tried %s" % [first, second, idea.tried.get("post_a")])
	print("trace: wrong guess   %s tried %s, did not stay; now guesses %s" % [part, first, second])
	_fail(rig, "raise", "vine_1")
	_expect_equal(idea.status, Ideas.Status.HYPOTHESIS, "two failures are not yet enough")
	_fail(rig, "raise", "leaf_1")
	_expect_equal([idea.failures, idea.status], [3, Ideas.Status.UNWORKABLE], "the third gives it up")
	_expect(_founding(rig).is_empty(), "no longer offered")
	print("trace: unworkable    after 3 failures, tried %s" % [idea.tried["post_a"]])


func _three_failures_on_the_top_leave_the_base_standing() -> void:
	var rig = _idea_island()
	if rig == null:
		return
	var idea = rig.owners.project_ideas.open_idea()
	_set_part(rig, "pole_1", "post_a", true)
	var project = rig.owners.projects.instances()[0] if not rig.owners.projects.instances().is_empty() else null
	_expect(project != null, "an install founds the idea's project")
	if project == null:
		return
	_expect_equal(idea.status, Ideas.Status.HYPOTHESIS, "one post is not a stage")
	for index in range(3):
		_fail(rig, "lay_over", "vine_1")
	_expect_equal([idea.status, project.lifecycle], [Ideas.Status.UNWORKABLE, ProjectInstance.Lifecycle.ABANDONED], "given up")
	_expect_equal(rig.runtime.world_query.assembly_parts(_entity(SITE)).size(), 1, "what stands stays")
	_look(rig)
	_expect_equal(project.lifecycle, ProjectInstance.Lifecycle.ABANDONED, "seeing the site and parts does not revive it")


func _a_standing_stage_proves_it() -> void:
	var rig = _idea_island()
	if rig == null:
		return
	var idea = rig.owners.project_ideas.open_idea()
	_fail(rig, "raise", "vine_1")
	_fail(rig, "raise", "leaf_1")
	_set_part(rig, "pole_1", "post_a", true)
	_expect_equal([idea.failures, idea.status], [0, Ideas.Status.HYPOTHESIS], "a part that stays up starts the count again")
	_set_part(rig, "pole_2", "post_b")
	_expect_equal(idea.status, Ideas.Status.PROVEN, "the first whole stage proves it")
	for index in range(4):
		_fail(rig, "lay_over", "vine_1")
	_expect_equal(idea.status, Ideas.Status.PROVEN, "a proven idea is not given up")
	_expect(idea.guesses["cover"] != "", "and he still guesses what he has not seen work")
	print("trace: proven        stage 1 stands, later failures only change the guess to %s" % idea.guesses["cover"])


func _learning_what_was_missing_brings_it_back() -> void:
	for serves in [true, false]:
		var rig = _idea_island(Callable(), serves)
		if rig == null:
			return
		var idea = rig.owners.project_ideas.open_idea()
		_set_part(rig, "pole_1", "post_a", true)
		for index in range(3):
			_fail(rig, "lay_over", "vine_1")
		var project = rig.owners.projects.instances()[0]
		rig.owners.experience.record(&"drive_in", {&"target": &"pole_wood"}, &"driven_in")
		rig.owners.experience.record(&"spread", {&"target": &"broad_leaf"}, &"spread_out")
		_look(rig)
		_expect_equal(idea.status, Ideas.Status.UNWORKABLE, "still one interaction short")
		rig.owners.experience.record(&"lash", {&"target": &"fiber_vine"}, &"lashed_on")
		if serves:
			_look(rig)
			_expect_equal(idea.status, Ideas.Status.UNWORKABLE, "a need he never felt asks for nothing")
			rig.owners.drives.set_value(&"comfort", 0.5)
			rig.owners.drives.set_value(&"comfort", 0.0)
		_look(rig)
		_expect_equal([idea.status, project.lifecycle, project.interest],
			[Ideas.Status.LEARNED, ProjectInstance.Lifecycle.ACTIVE, 1.0], "he knows how now")
		_expect_equal(rig.ideas.guess_for(rig.content.site_project_definitions()[0], DomainId.assembly_slot(&"cover")), "",
			"and no longer guesses")
		_set_part(rig, "pole_2", "post_b")
		var offered := _offered_parts(rig)
		_expect(offered.has("leaf_1") and not offered.has("vine_1"), "the real requirement picks the parts: %s" % [offered])


func _an_idea_left_alone_is_set_aside_and_may_come_back() -> void:
	var rig = _idea_island()
	if rig == null:
		return
	var ideas = rig.owners.project_ideas
	var idea = ideas.open_idea()
	rig.ideas.advance(599.0 - idea.untried)
	_expect(ideas.open_idea() == idea and not rig.ideas.available().is_empty(), "ten minutes to try it")
	var copy = rig.restored_copy()
	rig.ideas.advance(2.0)
	copy.ideas.advance(2.0)
	_expect_equal([idea.status, copy.owners.project_ideas.get_idea(idea.definition_id).status], [Ideas.Status.SET_ASIDE, Ideas.Status.SET_ASIDE], "then he lets it be")
	_expect(ideas.open_idea() == null and rig.ideas.available().is_empty(), "it keeps no other away and offers nothing")
	rig.ideas.advance(600.0)
	for index in range(4000):
		rig.ideas._moments[idea.inspiration.sort_key()] = idea.inspiration
		rig.owners.run_random.run_seed += 1
		if rig.ideas.consider() != null:
			break
	_expect_equal([idea.status, idea.untried], [Ideas.Status.HYPOTHESIS, 0.0], "such a thing brings it back")


func _it_is_the_same_after_a_load() -> void:
	var rig = _idea_island()
	if rig == null:
		return
	_fail(rig, "raise", "vine_1")
	var idea = rig.owners.project_ideas.open_idea()
	var copy = rig.restored_copy()
	if copy == null:
		_failures.append("restore failed")
		return
	var saved = copy.owners.project_ideas.open_idea()
	_expect(saved != null and saved.definition_id.equals(idea.definition_id) and saved.inspiration.equals(idea.inspiration),
		"the idea is saved")
	if saved == null:
		return
	_expect_equal([saved.status, saved.failures, saved.guesses, saved.tried, copy.owners.project_ideas.wait],
		[idea.status, idea.failures, idea.guesses, idea.tried, rig.owners.project_ideas.wait], "with its guesses and the wait")
	_expect_equal(_founding(copy).keys(), _founding(rig).keys(), "and offers the same")


## One thing explored, one project: the share of runs that get the idea is close to
## 0.03 x curiosity (0.0255 for this profile).
func _over_many_seeds_it_stays_rare() -> void:
	var rig = _rig_without_knowledge(5, true, false)
	if rig == null:
		return
	_look(rig)
	var pole = _ref(rig, "pole_1")
	var bindings = RoleBinding.new()
	bindings.bind(&"target", pole)
	var recorded := [{"new": true, "bindings": bindings}]
	var nothing = PerceptionResult.new([])
	var born := 0
	var seeds := 4000
	for seed in range(seeds):
		var store = Ideas.new()
		var service = ProjectIdeaService.new(store, rig.owners.projects, rig.owners.beliefs, rig.owners.experience,
			rig.owners.drives, rig.content, preload("res://tools/experience_trace/experience_rig.gd").Hands.new(rig.runtime.world_query),
			RunRandomState.new(seed), rig.owners.traits.curiosity)
		service.notice(nothing, recorded)
		if service.consider() != null:
			born += 1
	var share := float(born) / seeds
	_expect(share > 0.018 and share < 0.033, "rare: %d of %d" % [born, seeds])
	print("trace: frequency     %d ideas in %d single moments (%.4f)" % [born, seeds, share])


# --- helpers ------------------------------------------------------------------

## The island where he knows none of the building interactions.
func _rig_without_knowledge(seed: int, serves: bool = true, both: bool = false):
	var pack := _pack()
	pack.scenario.knowledge = pack.scenario.knowledge.filter(func(known): return not BUILDING.has(known.action))
	if not both:
		pack.projects = [pack.projects[0]]
	if not serves:
		pack.projects[0].erase("serves")
	return _rig_from(pack, seed)


## The first seed whose first look at the island gives the idea, having looked.
func _idea_island(wanted: Callable = Callable(), serves: bool = true):
	for seed in range(1, 200):
		var rig = _rig_without_knowledge(seed, serves)
		if rig == null:
			return null
		_look(rig)
		var idea = rig.owners.project_ideas.open_idea()
		if idea != null and (not wanted.is_valid() or wanted.call(idea)):
			rig.owners.current_intention.clear(&"test")
			return rig
	_failures.append("no seed gives the idea")
	return null


## part id -> founding offer of the project.
func _founding(rig) -> Dictionary:
	var result := {}
	for candidate in rig.offers(rig.project_source.generate()):
		if candidate.intention_id.value == &"raise":
			result[String(candidate.bindings.get_subject(&"component").id.value)] = candidate
	return result


func _offered_parts(rig) -> Array:
	return rig.offers(rig.project_source.generate()).map(func(candidate): return String(candidate.bindings.get_subject(&"component").id.value))


func _cue_of(part: String) -> String:
	return {"pole": SUPPORT, "leaf": "component.covering", "vine": "component.binding_component"}[part.get_slice("_", 0)]


func _entity(id: String) -> RefCounted:
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _bindings(part: String, with_site: bool) -> RefCounted:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"component", _entity(part))
	if with_site:
		bindings.bind(&"target", _entity(SITE))
	return bindings


## His own install act that visibly did not stay up.
func _fail(rig, action: String, part: String) -> void:
	var outcome = ActionOutcome.new(&"failed", DomainId.action(StringName(action)), _bindings(part, action != "raise"), [],
		DomainId.event_definition(&"did_not_stay"))
	var commit = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(commit.ok, "failed act commits: %s" % str(commit.diagnostics))
	rig.progress.apply_grounded(outcome, commit)


## His own install that stays up.
func _set_part(rig, part: String, slot: String, founding: bool = false) -> void:
	var effects: Array = []
	if founding:
		effects.append(ActionEffect.assemble(DomainId.assembly_definition(&"frame_assembly"), &"component", {StringName(slot): [&"component"]}))
	else:
		effects.append(ActionEffect.new(ActionEffect.Kind.CREATE_RELATION, &"component",
			DomainId.relation_type(&"attached_to"), DomainId.assembly_slot(StringName(slot)), &"target"))
	var outcome = ActionOutcome.new(&"set", DomainId.action(&"raise" if founding else &"fix"), _bindings(part, not founding), effects,
		DomainId.event_definition(&"part_set"))
	var commit = rig.runtime.world_commands.apply_outcome(outcome)
	_expect(commit.ok, "install: %s" % str(commit.diagnostics))
	rig.runtime.derived_invalidator.apply(commit.change_set)
	rig.progress.apply_grounded(outcome, commit)
	_look(rig)
	rig.owners.current_intention.clear(&"test")
