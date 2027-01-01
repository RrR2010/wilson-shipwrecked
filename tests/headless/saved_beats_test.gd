extends "res://tests/headless/support/emotion_case.gd"

## The coconut scene saved at each of its beats and loaded goes on as if it had never been
## saved: what he is after and what waits for it, which needs have shown, a pause and its
## thought, the seed of a dream, a dream that waits, a shelved work, what he still has to
## let go of, and his blows in vain.

const SCENE := "res://content/scenarios/coconut_scene.json"
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const Motive = preload("res://src/domain/cognition/motive.gd")
const ProjectInstance = preload("res://src/domain/projects/project_instance.gd")
const Pursuit = preload("res://src/domain/cognition/pursuit.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const Life = ProjectInstance.Lifecycle
const STEPS := 500
const ALONG := 12


func _run() -> void:
	var pack: Dictionary = ContentPackLoader.read(SCENE)
	_every_field_comes_back(pack)
	_what_waits_for_his_hands_still_comes(pack)
	_a_wrong_pursuit_is_refused(pack)
	for life in [["", ["sign", "pause", "thought", "seed", "waiting", "pursuit"]], ["hurt", ["blows", "pursuit"]]]:
		_each_beat(pack, life[0], life[1])
	_completed = true


func _every_field_comes_back(pack: Dictionary) -> void:
	var rig = _start(pack, "hurt")
	if rig == null:
		return
	rig.step()
	var owners = rig.owners
	owners.current_intention.pursue({"condition": &"filled:hut~1/roof", "source": Motive.GOAL, "act": &"shake", "sought": ["gives:what_hangs"]})
	owners.current_intention.advance_pursuit(40.0)
	owners.current_intention.pursue({"condition": &"relieved:hunger", "source": Motive.NEED, "act": &"strike", "sought": ["gives:edible"]})
	owners.current_intention.advance_pursuit(7.5)
	owners.current_intention.pursuit_failed()
	var attention = owners.attention
	attention.shown_needs = {&"thirst": 1, &"hunger": 2}
	attention.eased = true
	attention.pause_age = 12.5
	attention.dropping = true
	attention.giving_up = owners.projects.instances()[0].subject_bindings.get_subject(&"site")
	attention.give([{"kind": AttentionStore.PAUSE, "left": 3.0, "subject": null, "thought": &"raft"}, {"kind": AttentionStore.LOOK, "left": 1.0, "subject": null}])
	owners.emotions.active()[0].blows = 2
	owners.projects.instances()[0].blocked = true
	owners.projects.instances()[0].idle_seconds = Rules.PULL_GONE - 1.0
	var copy = _loaded(rig)
	if copy == null:
		return
	_same(rig, copy, "every field set")
	var after = copy.owners.current_intention.pursuit()
	_expect_equal([after.condition, after.source, after.age, after.failures, after.act, after.sought, after.returns_to],
			[&"relieved:hunger", Motive.NEED, 7.5, 1, &"strike", ["gives:edible"], {"condition": &"filled:hut~1/roof", "source": Motive.GOAL, "left": 260.0}], "what he is after")
	var held = copy.owners.attention
	_expect_equal([held.shown_needs, held.eased, held.pause_age, held.dropping, held.giving_up.equals(attention.giving_up)], [{&"thirst": 1, &"hunger": 2}, true, 12.5, true, true], "what has shown and what has yet to")
	_expect_equal(held.moments().map(func(one): return one.get("thought")), [&"raft", null], "what the pause brought to mind")
	_expect_equal(copy.owners.emotions.active()[0].blows, 2, "blows in vain")
	var work = copy.owners.projects.instances()[0]
	_expect_equal([work.blocked, work.idle_seconds], [true, Rules.PULL_GONE - 1.0], "a shelved work and how long it was left alone")
	var goal = copy.content.goal_definitions()[0].id
	_expect_equal(copy.owners.project_ideas.seed_of(goal).sort_key(), owners.project_ideas.seed_of(goal).sort_key(), "the seed of a dream")


func _what_waits_for_his_hands_still_comes(pack: Dictionary) -> void:
	var rig = _start(pack)
	if rig == null:
		return
	rig.owners.attention.dropping = true
	var copy = _loaded(rig)
	if copy == null:
		return
	for index in 60:
		copy.step()
		var moment = copy.owners.attention.moment()
		if moment != null and moment.kind == AttentionStore.GIVE_UP:
			return
	_expect(false, "what he let go of before the save still shows after it")


func _a_wrong_pursuit_is_refused(pack: Dictionary) -> void:
	var rig = _start(pack)
	if rig == null:
		return
	for wrong in [{"age": NAN}, {"age": -1.0}, {"age": Pursuit.LASTS}, {"failures": Pursuit.MAX_FAILURES},
			{"returns_to": {"condition": &"relieved:thirst", "source": Motive.NEED, "left": Pursuit.LASTS + 1.0}},
			{"returns_to": {"condition": &"relieved:hunger", "source": Motive.NEED, "left": 5.0}}]:
		var held = Pursuit.new(&"relieved:hunger", Motive.NEED)
		for field in wrong:
			held.set(field, wrong[field])
		_expect(not rig.owners.current_intention.restore_pursuit(held).ok, "refused: %s" % [wrong])


## At the first of each beat of this life it is saved, and the loaded run is led beside it
## for a while, until it has come to all it is `asked` for.
func _each_beat(pack: Dictionary, variant: String, asked: Array) -> void:
	var met := {}
	var rig = _start(pack, variant)
	if rig == null:
		return
	var beside: Array = []
	for index in STEPS:
		rig.step()
		for other in beside:
			other.run.step()
			other.left -= 1
			if _choice(other.run) != _choice(rig):
				_expect(false, "%s step %d, saved at %s: chose %s, not %s" % [variant, index, other.beat, _choice(other.run), _choice(rig)])
				return
			if other.left == 0:
				_same(rig, other.run, "%s step %d, saved at %s" % [variant, index, other.beat])
		beside = beside.filter(func(other): return other.left > 0)
		var fresh: Array = _beats(rig).filter(func(beat): return not met.has(beat))
		if fresh.is_empty():
			if beside.is_empty() and asked.all(func(beat): return met.has(beat)):
				return
			continue
		for beat in fresh:
			met[beat] = index
		var copy = _loaded(rig)
		if copy == null:
			return
		_same(rig, copy, "%s step %d, loaded at %s" % [variant, index, fresh])
		beside.append({"run": copy, "left": ALONG, "beat": fresh})
	_expect(asked.all(func(beat): return met.has(beat)), "%s: the life came to %s, asked were %s" % [variant, met, asked])


func _beats(rig) -> Array:
	var result: Array = []
	var attention = rig.owners.attention
	var moment = attention.moment()
	if moment != null:
		if rig.content.need_set().definitions().any(func(definition): return definition.sign == moment.kind):
			result.append("sign")
		if moment.kind == AttentionStore.PAUSE:
			result.append("pause")
		if moment.has("thought"):
			result.append("thought")
	if not rig.owners.project_ideas.seeds().is_empty():
		result.append("seed")
	if rig.owners.projects.instances().any(func(instance): return instance.lifecycle == Life.WAITING):
		result.append("waiting")
	if rig.owners.projects.instances().any(func(instance): return instance.blocked):
		result.append("blocked")
	if rig.owners.emotions.active().any(func(state): return state.blows > 0):
		result.append("blows")
	var after = rig.owners.current_intention.pursuit()
	if after != null:
		result.append("pursuit")
		if after.returns_to != null:
			result.append("returns_to")
		if after.failures > 0:
			result.append("failure")
	if attention.dropping or attention.giving_up != null:
		result.append("letting go")
	return result


func _start(pack: Dictionary, variant: String = ""):
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack if variant == "" else ScenarioLayoutLoader.varied(pack, variant))
	_expect(content.ok and layout.ok, "the scene loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var profiles: Array = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var with_profiles = ContentPackLoader.new().load_dictionary(pack.merged({"profiles": profiles}, true))
	var rig = ExperienceRig.new()
	var failure: String = rig.start(with_profiles.value, layout.value, 1, with_profiles.value.get_wilson_profile_definition(&"explorer"), {})
	_expect(failure.is_empty(), "the run starts: %s" % failure)
	if not failure.is_empty():
		return null
	_all_of_it(rig)
	return rig


func _loaded(rig):
	var copy = rig.restored_copy()
	_expect(copy != null, "it loads")
	if copy != null:
		_all_of_it(copy)
	return copy


func _all_of_it(rig) -> void:
	rig.composition.decide_in_shadow().leads = true
	rig.composition.pull_over_time()
	rig.composition.show_needs()
	rig.composition.end_anger_for_a_reason()
	rig.composition.hold_pursuit()
	rig.composition.dream()


func _choice(rig) -> String:
	var current = rig.owners.current_intention.current()
	return "-" if current == null else "%s|%s" % [current.intention_id.value, current.bindings.stable_key()]


func _same(a, b, where: String) -> void:
	var service = SimulationSnapshotService.new()
	var one: Dictionary = service.capture_owners(a.owners)
	var other: Dictionary = service.capture_owners(b.owners)
	for section in one:
		_expect(var_to_bytes(one[section]) == var_to_bytes(other[section]), "%s: %s is %s, loaded %s" % [where, section, str(one[section]).left(600), str(other[section]).left(600)])
