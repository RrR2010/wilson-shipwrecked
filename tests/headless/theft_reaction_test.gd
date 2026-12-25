extends "res://tests/headless/support/theft_case.gd"

## A theft he sees raises anger about the thief and settles who did it. Chasing it,
## and shouting and then carrying on with what he was doing, are both reachable.


func _run() -> void:
	# Fresh, he goes after it; tired, he shouts from where he is.
	_expect_equal(_reaction({}), "chase", "fresh he chases")
	_expect_equal(_reaction({&"energy": 0.5}), "shout_at", "tired he shouts")

	var seen = _rig(5, {&"energy": 0.5})
	_look(seen)
	_care_about(seen, "fig_1")
	_choose(seen, "rest")
	var acted: Array = []
	for index in range(40):
		seen.step()
		var current = seen.owners.current_intention.current()
		var name := "" if current == null else String(current.intention_id.value)
		if acted.is_empty() or acted[-1] != name:
			acted.append(name)
	var angry: Array = seen.emotions.active().filter(func(state): return state.emotion == &"anger")
	_expect(acted.size() >= 3 and acted[1] == "shout_at" and acted.has("rest") and acted.slice(2).has("rest"), "shouts and goes back to work: %s" % [acted])
	var suspicion = seen.owners.suspicions.get_entry(_entity("fig_1"))
	_expect(suspicion != null and suspicion.confirmed and suspicion.actor.equals(_entity("gull_1")), "seeing it settles who: %s" % suspicion)

	var fresh = _rig()
	_look(fresh)
	_care_about(fresh, "fig_1")
	_steps(fresh, 4)
	angry = fresh.emotions.active().filter(func(state): return state.emotion == &"anger")
	_expect(angry.size() == 1 and angry[0].subject.equals(_entity("gull_1")), "anger about the thief")
	_completed = true


## What he does when it takes what he cares about while he is busy.
func _reaction(drives: Dictionary) -> String:
	var rig = _rig(5, drives)
	_look(rig)
	_care_about(rig, "fig_1")
	_choose(rig, "rest")
	for index in range(12):
		rig.step()
		var current = rig.owners.current_intention.current()
		if current != null and current.intention_id.value != &"rest":
			return String(current.intention_id.value)
	return ""
