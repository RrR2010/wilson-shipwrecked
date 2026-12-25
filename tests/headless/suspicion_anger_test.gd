extends "res://tests/headless/support/theft_case.gd"

## A strong suspicion of a known actor or the unseen presence raises an anger weaker
## than for a theft he saw; the other answers raise none. It only fades.

const Store = preload("res://src/domain/cognition/suspicion_store.gd")


func _run() -> void:
	var seen = _rig()
	if seen == null:
		return
	_look(seen)
	_care_about(seen, "fig_1")
	_steps(seen, 4)
	var witnessed := _anger(seen)
	_expect(witnessed > 0.0, "a seen theft angers him")

	# By cause, with a strong hunch.
	for cause in [Store.UNKNOWN, Store.SELF, Store.NATURE]:
		_expect_equal(_felt(cause, null, 0.6), 0.0, "no anger for %s" % cause)
	for cause in [Store.KNOWN_ACTOR, Store.UNSEEN_PRESENCE]:
		var actor = _entity("gull_1") if cause == Store.KNOWN_ACTOR else null
		var felt := _felt(cause, actor, 0.6)
		_expect(felt > 0.0 and felt < witnessed, "weak anger for %s: %s < %s" % [cause, felt, witnessed])
		_expect_equal(_felt(cause, actor, 0.2), 0.0, "a weak hunch of %s raises none" % cause)
	_expect_equal(_felt(Store.KNOWN_ACTOR, _entity("gull_1"), 0.6, false), 0.0, "nor for a thing he does not care about")

	_unseen()
	var pack := _pack()
	pack.emotions[0].appraisals[2].intensity = 0.9
	_expect(not ContentPackLoader.new().load_dictionary(pack).ok, "a hunch may not anger more than the sight")
	_completed = true


## Through the services: it goes unseen, he blames someone, then learns better.
func _unseen() -> void:
	for seed in range(1, 25):
		var rig = _rig(seed, {}, &"stubborn")
		rig.owners.suspicions.remember_taker(_entity("gull_1"))
		_look(rig)
		_care_about(rig, "fig_1")
		_walk(rig, "grove")
		_steps(rig, 24)
		_walk(rig, "beach")
		_steps(rig, 2)
		var entry = rig.owners.suspicions.get_entry(_entity("fig_1"))
		if entry == null or entry.cause != Store.KNOWN_ACTOR:
			continue
		var raised := _anger(rig)
		_expect(entry.confidence >= 0.3 and raised > 0.0, "blames it and is angry: %s %s" % [entry.confidence, raised])
		for relation in rig.owners.relations.find_relations(DomainId.relation_type(&"held_by"), _entity("fig_1")):
			rig.owners.relations.remove_relation(relation)
		rig.owners.entities.set_place(DomainId.entity(&"fig_1"), DomainId.place(&"grove"))
		_walk(rig, "grove")
		var last := raised
		for index in range(6):
			_steps(rig, 1)
			_expect(_anger(rig) <= last, "never grows after being undone")
			last = _anger(rig)
		_expect(rig.owners.suspicions.get_entry(_entity("fig_1")) == null, "undone")
		_expect(last < raised, "fades")
		return
	_failures.append("no seed blames the actor")


func _felt(cause: StringName, actor, confidence: float, cared: bool = true) -> float:
	var rig = _rig()
	if cared:
		_care_about(rig, "fig_1")
	rig.appraisal.appraise_suspicions([Store.Entry.new(_entity("fig_1"), Store.MISSING, cause, actor, confidence)])
	return _anger(rig)


func _anger(rig) -> float:
	var result := 0.0
	for state in rig.emotions.active():
		if state.emotion == &"anger":
			result = maxf(result, state.intensity())
	return result
