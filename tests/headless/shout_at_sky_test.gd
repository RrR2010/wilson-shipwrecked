extends "res://tests/headless/support/theft_case.gd"

## Anger whose cause has no body calls a content-declared act with no target: he
## shouts at the sky. It competes like any called act and only he is heard.

const Store = preload("res://src/domain/cognition/suspicion_store.gd")

const ACT := "shout_at_sky"


func _run() -> void:
	var calm = _rig()
	if calm == null:
		return
	_look(calm)
	_care_about(calm, "fig_1")
	_expect(not _acts(calm).has(ACT), "not offered without the emotion")
	_blame(calm, Store.KNOWN_ACTOR, _entity("gull_1"))
	_expect(not _acts(calm).has(ACT), "not offered at someone who has a body")
	_blame(calm, Store.UNSEEN_PRESENCE, null)
	var offered := _acts(calm)
	_expect(offered.has(ACT), "offered at the unseen: %s" % [offered.keys()])
	_expect(not offered.has("shout_at gull_1") or _term(offered["shout_at gull_1"], DecisionRules.Term.EMOTION) > 0.0, "a body keeps its own act")
	if offered.has(ACT):
		_expect(_term(offered[ACT], DecisionRules.Term.EMOTION) > 0.0, "carries the emotion")
		_expect_equal(offered[ACT].rung, DecisionRules.Rung.ROUTINE, "takes no reach")
	_through_his_own_decision()
	_rejected_content()
	_completed = true


## It goes unseen, he blames the presence, and in the normal decision he shouts.
func _through_his_own_decision() -> void:
	for seed in range(1, 80):
		var rig = _rig(seed, {}, &"cautious")
		_look(rig)
		_care_about(rig, "fig_1")
		_walk(rig, "grove")
		_steps(rig, 24)
		_walk(rig, "beach")
		var before: Array = []
		var belief := 0.0
		var entry = null
		var shouts := 0
		for index in range(120):
			rig.step()
			if entry == null:
				entry = rig.owners.suspicions.get_entry(_entity("fig_1"))
				if entry == null or entry.cause != Store.UNSEEN_PRESENCE or _anger(rig) <= 0.0:
					break
				before = _world(rig)
				belief = rig.owners.presence.presence_belief
			var record = rig.router.last_record
			if record != null and record.winner != null and String(record.winner.intention_id.value) == ACT:
				_print_decision(seed, entry, record)
			for heard in rig.recorder.last_recorded:
				if heard["action"] != StringName(ACT):
					continue
				print("  heard: %s %s roles=%s anger=%.2f" % [heard["action"], heard["outcome"], heard["bindings"].role_names(), _anger(rig)])
				_expect_equal(heard["outcome"], &"shouted", "he is heard shouting")
				_expect_equal(_world(rig), before, "nothing else changed")
				_expect_equal(rig.owners.presence.presence_belief, belief, "shouting teaches nothing of the presence")
				# Nothing gives way up there: the third shout is the last.
				shouts += 1
				var vented: bool = rig.emotions.active().all(func(state): return state.emotion != &"anger" or state.answered or state.blows < 3)
				_expect(vented, "three are enough")
				if shouts < 3:
					continue
				_expect(not _acts(rig).has(ACT), "not offered again")
				return
	_failures.append("no seed shouts at the sky")


func _rejected_content() -> void:
	var broken := {
		"a target": func(act, _resolution): act["roles"] = ["actor", "target"],
		"an effect": func(_act, resolution): resolution["effects"] = [{"kind": "release_held", "subject_role": "actor"}],
		"not expressive": func(act, _resolution): act["expressive"] = false,
		"no response": func(act, _resolution): act["responses"] = [],
		"walking": func(act, _resolution): act["at_range"] = false,
		"a cause with a body": func(act, _resolution): act["bodiless_causes"] = ["known_actor"],
	}
	for label in broken:
		var pack := _pack()
		var act = pack.actions.filter(func(record): return record.id == ACT)[0]
		var resolution = pack.resolutions.filter(func(record): return record.action == ACT)[0]
		broken[label].call(act, resolution)
		_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "rejects %s" % label)


func _blame(rig, cause: StringName, actor) -> void:
	rig.appraisal.appraise_suspicions([Store.Entry.new(_entity("fig_1"), Store.MISSING, cause, actor, 0.6)])


func _world(rig) -> Array:
	var places: Array = []
	for id in ["fig_1", "stone_1", "gull_1"]:
		places.append([_place_of(rig, id), _holder(rig, id)])
	return places


func _print_decision(seed: int, entry, record) -> void:
	print("  seed %d: blames %s (%.2f); decision %d picks %s" % [seed, entry.cause, entry.confidence, record.decision_number, record.winner.stable_key()])
	var candidates: Dictionary = record.to_dictionary().candidates
	for key in candidates:
		print("    %s rung=%s worth=%.3f %s %s" % [key, candidates[key].rung, candidates[key].worth, candidates[key].terms, candidates[key].exclusion])


func _anger(rig) -> float:
	var result := 0.0
	for state in rig.emotions.active():
		if state.emotion == &"anger":
			result = maxf(result, state.intensity())
	return result
