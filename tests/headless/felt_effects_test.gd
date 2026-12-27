extends "res://tests/headless/support/composition_case.gd"

## What a rule does to him, and what he makes of it: several rules answer one act, a
## group has one draw, one act hurts only so much, and his state changes how much it
## moves him but never what the World does.

const FeltEquation = preload("res://src/domain/cognition/felt_equation.gd")
const FeelingDefinition = preload("res://src/domain/content/feeling_definition.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")

const CATALOGUE := "res://content/catalogue.json"


func _run() -> void:
	_several_rules_and_one_draw()
	_only_the_doer_feels_it()
	_one_act_hurts_only_so_much()
	_state_changes_the_feeling()
	_bad_records_are_refused()
	_completed = true


func _poke_pack(rules: Array) -> Dictionary:
	var pack := pack_of([thing("ball", "sphere", "stone", "S")],
		{"stimuli": [{"id": "poke", "channel": "contact", "unit": "once"}], "rules": rules})
	pack["events"] = [{"id": "poked", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "emits": [{"stimulus": "poke", "strength": 1.0, "to": "target"}]}]
	return pack


func _poke(run, actor = RuntimeWorldRef.wilson()) -> Array:
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", actor)
	bindings.bind(&"target", ref("b"))
	return run.runtime.world_advance.reactor.react([WorldEvent.new(DomainId.event_definition(&"poked"), null, bindings, &"poke")]).felt


func _several_rules_and_one_draw() -> void:
	var run = start(_poke_pack([
		{"id": "a", "stimulus": "poke", "receiver": {"form": {"axis": "compact"}}, "wilson": [{"effect": "hurt", "amount": 0.1}]},
		{"id": "b", "stimulus": "poke", "receiver": {"material": {"hardness": {"min": 0.5}}}, "wilson": [{"effect": "taste", "amount": -0.5}]},
		{"id": "c", "stimulus": "poke", "receiver": {"size": "S"}, "group": "luck", "chance": 0.5, "wilson": [{"effect": "wet", "amount": 0.2}]},
		{"id": "d", "stimulus": "poke", "receiver": {"size": "S", "form": {"axis": "compact"}}, "group": "luck", "chance": 0.5, "wilson": [{"effect": "startle", "amount": 0.2}]},
	]), {"b": "ball"})
	if run == null:
		return
	var lucky := 0
	for index in 60:
		var rules: Array = _poke(run).map(func(one): return one.rule)
		expect(rules.has(&"a") and rules.has(&"b"), "rules without a group all apply: %s" % [rules])
		expect(not rules.has(&"c"), "of a group only the most specific")
		lucky += int(rules.has(&"d"))
		expect_equal(_poke(run).map(func(one): return one.rule), rules, "one draw in one step")
		advance(run)
	expect(lucky > 15 and lucky < 45, "about half the time: %d" % lucky)


func _only_the_doer_feels_it() -> void:
	var run = start(_poke_pack([{"id": "a", "stimulus": "poke", "receiver": {"size": "S"}, "wilson": [{"effect": "hurt", "amount": 0.1}]}]), {"b": "ball", "other": "ball"})
	if run != null:
		expect(_poke(run, ref("other")).is_empty(), "another's act is not felt by him")


func _one_act_hurts_only_so_much() -> void:
	var felt: Array = BodyEffect.gathered([
		{"effect": BodyEffect.HURT, "amount": 0.15, "need": &""}, {"effect": BodyEffect.HURT, "amount": 0.15, "need": &""},
		{"effect": BodyEffect.TASTE, "amount": 0.4, "need": &""}, {"effect": BodyEffect.TASTE, "amount": -0.8, "need": &""}])
	expect_equal(felt.map(func(one): return one.amount), [BodyEffect.MOST_HURT, -0.8], "hurts stop at the limit and the strongest taste stands")


func _state_changes_the_feeling() -> void:
	var table = FeelingDefinition.new(JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE))["feelings"])
	var calm := {&"distress": 0.0, &"mood": 0.0, &"fear": 0.0, &"company": 0.0, &"fatigue": 0.0, &"dark": 0.0, &"hot": 0.0}
	var told := func(felt: Array, state: Dictionary, name: StringName, agent: StringName = &"self") -> float:
		for found in FeltEquation.emotions(table, felt, calm.merged(state, true), agent):
			if found.emotion == name:
				return found.intensity
		return 0.0
	var blow: Array = [{"effect": BodyEffect.HURT, "amount": 0.08, "surprise": 1.0}]
	var fall: Array = [{"effect": BodyEffect.THROW_DOWN, "amount": 1.0, "surprise": 1.0}]
	var foul: Array = [{"effect": BodyEffect.TASTE, "amount": -0.8, "surprise": 1.0}]
	expect(told.call(blow, {&"distress": 0.8}, &"anger", &"animal") > told.call(blow, {}, &"anger", &"animal") + 0.1, "the worse off, the angrier")
	expect(told.call(blow, {}, &"anger", &"animal") > told.call(blow, {}, &"anger", &"self"), "an animal's fault angers more than his own")
	expect(told.call(blow, {&"dark": 1.0}, &"fear") > told.call(blow, {}, &"fear"), "the dark frightens")
	expect(told.call(blow, {&"company": 1.0}, &"fear") < told.call(blow, {}, &"fear"), "company calms")
	expect(told.call(fall, {}, &"amusement") > 0.3 and told.call(fall, {&"distress": 0.8}, &"amusement") < told.call(fall, {}, &"amusement") - 0.2, "a harmless fall is funny, not in need")
	expect(told.call(foul, {}, &"disgust") > 0.6, "a foul taste disgusts")
	expect_equal(FeltEquation.emotions(table, blow, calm), FeltEquation.emotions(table, blow, calm), "the same gives the same")
	for state in [{}, {&"distress": 1.0, &"mood": -1.0, &"fatigue": 1.0, &"fear": 1.0, &"dark": 1.0}]:
		for found in FeltEquation.emotions(table, blow + fall + foul, calm.merged(state, true), &"animal"):
			expect(found.intensity >= 0.0 and found.intensity <= 1.0, "%s stays within bounds" % found.emotion)
	expect(FeltEquation.distress(table, [0.0, 0.0]) == 0.0 and FeltEquation.distress(table, [1.0, 1.0, 1.0]) < 1.0, "distress stays within bounds")


func _bad_records_are_refused() -> void:
	var rule := {"id": "a", "stimulus": "poke", "receiver": {"size": "S"}}
	refused(_poke_pack([rule]), "effects is missing", "a rule that does nothing")
	refused(_poke_pack([rule.merged({"wilson": [{"effect": "anger", "amount": 0.5}]})]), "takes only the effects", "an emotion in a rule")
	refused(_poke_pack([rule.merged({"wilson": [{"effect": "hurt", "amount": 0.9}]})]), "within", "too great a hurt")
	refused(_poke_pack([rule.merged({"chance": 0.0, "wilson": [{"effect": "hurt", "amount": 0.1}]})]), "chance", "no chance at all")
	var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CATALOGUE))["feelings"]
	table["emotion"]["fear"]["hunger"] = 1.0
	expect(FeelingDefinition.problem(table) != "", "an emotion weighed by something unknown")
