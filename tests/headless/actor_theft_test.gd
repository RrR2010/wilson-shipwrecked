extends "res://tests/headless/support/theft_case.gd"

## Another actor picks things by their tags, takes them through an ordinary action,
## and its act is a World event. Wilson is never offered its act.


func _run() -> void:
	var rig = _rig()
	if rig == null:
		return
	var taken: Array = []
	for index in range(12):
		rig.clock = 1
		var trace = rig.step()
		for event in trace.stage_results.get(&"committed_events", []):
			if event.event_type.value == &"snatched":
				taken.append(String(event.bindings.get_subject(&"target").id.value))
	_expect_equal(taken, ["fig_1"], "takes the edible thing once, not the stone")
	_expect_equal(_holder(rig, "fig_1"), "gull_1", "holds it")
	_expect_equal(_place_of(rig, "gull_1"), "den", "carries it off")
	_expect_equal(_place_of(rig, "fig_1"), "den", "the thing goes with it")
	_expect(not _acts(rig).keys().any(func(act): return String(act).begins_with("snatch")), "Wilson is not offered it")

	# A second, unrelated thing by the same rule.
	var pack := _pack()
	pack.scenario.placements[2].actor = "stone_thief"
	var other = _rig_from(pack)
	if other == null:
		return
	_steps(other, 12)
	_expect_equal(_holder(other, "stone_1"), "gull_1", "another tag selects another thing")
	_expect_equal(_holder(other, "fig_1"), "", "the fig stays")

	# State survives a save.
	var copy = rig.restored_copy()
	_expect(copy != null, "restores")
	if copy != null:
		_expect_equal(copy.owners.actors.states()[0].act_count, 1, "act count persisted")
		_expect_equal(_holder(copy, "fig_1"), "gull_1", "holding persisted")
	_completed = true
