extends SceneTree

## Tools and intermediates are considered together with what they serve
## (GUARDS_AND_CALIBRATION.md §11.1), among many other things: the tool of an act
## that serves a need, and the parts of a thing he could put together. Then the
## study island's hatchet is made and used through the ordinary services.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const Relevance = preload("res://src/domain/cognition/subject_relevance.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ExperienceCandidateSource = preload("res://src/domain/cognition/experience_candidate_source.gd")

const PACK := "res://tools/decision_study/content/study_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const TURNS := 8
const HANDLES: Array[String] = ["driftwood_1", "plank_1", "stake_1", "pole_1", "pole_2"]

var _failures: Array[String] = []
var _completed := false


## A decision counter of the test's own, to walk the rotation.
class Turn:
	extends RefCounted
	var decision_number := 0


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS tool_chain_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL tool_chain_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_a_group_gets_in_whole_or_not_at_all()
	_the_parts_of_a_tool_are_considered_together()
	_the_tool_of_a_useful_act_is_considered_with_its_target()
	_he_makes_the_hatchet_and_fells_a_palm_with_it()
	_completed = true


func _a_group_gets_in_whole_or_not_at_all() -> void:
	var present: Array = range(30).map(func(index): return _ref("thing_%02d" % index))
	var goal = present[0]
	var by_need := [[&"hunger", [goal]]]
	var groups := [[goal, [present[20], present[21]]], [null, [present[22], present[23]]]]
	var first_in := {}
	for number in range(6):
		var why := Relevance.choose(present, by_need, [], [], number, groups)
		_expect_equal(why.size(), Relevance.TOTAL, "turn %d: the bound holds" % number)
		var means := why.values().count(Relevance.MEANS)
		_expect(means <= Relevance.PLACES_MEANS, "turn %d: no more means than places" % number)
		for group in groups:
			var inside: int = group[1].filter(func(subject): return why.get(subject.key()) == Relevance.MEANS).size()
			_expect(inside == 0 or inside == group[1].size(), "turn %d: a group is whole or absent" % number)
			if inside > 0:
				first_in[groups.find(group)] = true
	_expect_equal(first_in.size(), 2, "groups that do not fit together take turns")
	var unmet := Relevance.choose(present, [], [], [], 0, [[goal, [present[20]]]])
	_expect(not unmet.values().has(Relevance.MEANS), "no means for a goal that did not get in")


func _the_parts_of_a_tool_are_considered_together() -> void:
	var rig = _rig()
	if rig == null:
		return
	_calm(rig)
	var turn := Turn.new()
	var source = _source(rig, turn)
	var missed: Array = []
	for number in range(TURNS):
		turn.decision_number = number
		if _of(source.generate(), &"haft").is_empty():
			missed.append(number)
	_expect(missed.is_empty(), "he can think of hafting every time: missed on turns %s" % [missed])
	_expect(source.last_selection.size() <= Relevance.TOTAL, "within the bound")


## Hungry, believing that felling a palm shows food and owning no hatchet, he
## still has its three parts in mind.
func _the_tool_of_a_useful_act_is_considered_with_its_target() -> void:
	# Nothing else to eat, so the palm is what hunger points at.
	var rig = _rig(["berry_bush", "mussel_rock", "egg_nest", "root_patch", "mushroom", "red_mushroom"])
	if rig == null:
		return
	_calm(rig)
	rig.owners.drives.set_value(&"hunger", 0.95)
	rig.owners.experience.seed_hunch(&"chop", "gives:edible", "act", 0.8, 0.0)
	var turn := Turn.new()
	var source = _source(rig, turn)
	var together := 0
	for number in range(TURNS):
		turn.decision_number = number
		source.generate()
		var chosen: Dictionary = source.last_selection
		var palm: bool = chosen.has(_ref("sapling_1").key()) or chosen.has(_ref("sapling_2").key())
		if palm and chosen.has(_ref("flint_1").key()) and HANDLES.any(func(id): return chosen.has(_ref(id).key())):
			together += 1
	_expect(together >= TURNS / 2, "the palm and the parts of what fells it are often together: %d of %d" % [together, TURNS])


func _he_makes_the_hatchet_and_fells_a_palm_with_it() -> void:
	var rig = _rig()
	if rig == null:
		return
	_calm(rig)
	rig.owners.drives.set_value(&"stimulation", 0.9)
	var hafting := _of(rig.source.generate(), &"haft")
	_expect(not hafting.is_empty(), "hafting is offered")
	if hafting.is_empty():
		return
	_do(rig, hafting[0])
	var hatchet = null
	for entity in rig.owners.entities.entities():
		if entity.type_id.value == &"hatchet":
			hatchet = RuntimeWorldRef.entity(entity.id)
	_expect(hatchet != null, "the hatchet exists")
	if hatchet == null:
		return
	_calm(rig)
	rig.clock = 1
	rig.step()
	_expect_equal(rig.believed().kind_of(hatchet), &"hatchet", "he sees it")
	for role in hafting[0].bindings.role_names():
		var part = hafting[0].bindings.get_subject(role)
		if part.kind == RuntimeWorldRef.Kind.ENTITY and rig.runtime.world_query.find_relations(DomainId.relation_type(&"attached_to"), part).size() > 0:
			_expect(rig.believed().is_bound(part), "he sees that %s is part of it now" % part.key())
	rig.owners.drives.set_value(&"stimulation", 0.9)
	var felling: Array = _of(rig.source.generate(), &"chop").filter(
		func(candidate): return candidate.bindings.get_subject(&"tool").equals(hatchet))
	_expect(not felling.is_empty(), "he may chop with it")
	if felling.is_empty():
		return
	_do(rig, felling[0])
	var hearts: Array = rig.owners.entities.entities().filter(func(entity): return entity.type_id.value == &"palm_heart")
	_expect(not hearts.is_empty(), "the palm gives its heart")


func _do(rig, candidate) -> void:
	rig.commit.apply(DecisionSelectionResult.new(candidate, &"test"), &"step")
	var commitment = rig.owners.current_intention.current().selected_step_id
	for index in range(60):
		var current = rig.owners.current_intention.current()
		if current == null or current.selected_step_id != commitment:
			return
		rig.clock = 1
		rig.step()
	_failures.append("activity stalled: %s" % candidate.intention_id.value)


func _of(candidates: Array, action: StringName) -> Array:
	return candidates.filter(func(candidate): return candidate.intention_id.value == action)


func _source(rig, turn):
	return ExperienceCandidateSource.new(
		rig.owners.beliefs, rig.owners.experience, rig.owners.drives, rig.content,
		rig.source._self_state, turn, rig.owners.traits.curiosity, rig.owners.traits.risk_tolerance,
		&"actor", rig.owners.emotions, rig.owners.wilson_body_state, rig.owners.associations,
		rig.owners.habits, rig.owners.current_intention, rig.owners.projects
	)


## The study island after one look around.
func _rig(without: Array = []):
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack.scenario.placements = pack.scenario.placements.filter(func(placed): return not without.has(placed.type))
	var text := JSON.stringify(pack)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(text)
	_expect(content.ok and layout.ok, "pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), "starts: %s" % failure)
	if not failure.is_empty():
		return null
	rig.clock = 1
	rig.step()
	return rig


## No need presses, and whatever he began on looking around is dropped.
func _calm(rig) -> void:
	for need_id in rig.owners.drives.need_ids():
		rig.owners.drives.set_value(need_id, 0.0)


func _ref(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
