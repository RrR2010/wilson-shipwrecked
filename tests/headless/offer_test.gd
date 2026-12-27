extends "res://tests/headless/support/composition_case.gd"

## What an act does to things of a kind nobody wrote a rule for, and what does not occur
## to him though he could do it.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorldEvent = preload("res://src/domain/actions/world_event.gd")
const BodyEffect = preload("res://src/domain/composition/body_effect.gd")
const OfferLimits = preload("res://src/domain/cognition/offer_limits.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")

const PACE := 1.2


func _run() -> void:
	_what_things_do_to_him()
	_a_long_way_needs_a_reason()
	_not_once_more_for_nothing()
	_odd_acts_stay_apart()
	_completed = true


## The events of the shared catalogue, over things that exist only here.
func _pack() -> Dictionary:
	var pack := pack_of([thing("shard", "shard", "glass", "S"), thing("frond", "sheet", "leaf", "S"), thing("meat", "chunk", "flesh", "S"),
		thing("ball", "sphere", "stone", "M"), thing("pot", "bowl", "iron", "S"), thing("block", "block", "stone", "M"), thing("cloth", "sheet", "cloth", "S")])
	var catalogue: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/catalogue.json"))
	pack["events"] = catalogue["events"].filter(func(event): return event.id in ["tapped", "licked", "sniffed", "draped", "item_taken", "shaken"])
	pack["events"].append({"id": "sat_down", "perceptible_roles": ["actor", "target"], "modalities": ["vision"], "emits": [{"stimulus": "load", "strength": 1.0, "to": "target"}]})
	return pack


## effect -> how many times in `times` tries.
func _felt(run, event: String, target: String, times: int = 1) -> Dictionary:
	var result := {}
	for turn in times:
		var bindings = RoleBinding.new()
		bindings.bind(&"actor", RuntimeWorldRef.wilson())
		bindings.bind(&"target", ref(target))
		for one in run.runtime.world_advance.reactor.react([WorldEvent.new(DomainId.event_definition(StringName(event)), null, bindings, &"do")]).felt:
			result[one.effect] = result.get(one.effect, 0) + 1
		run.clock += 1
		advance(run)
	return result


func _what_things_do_to_him() -> void:
	var run = start(_pack(), {"shard": "shard", "frond": "frond", "meat": "meat", "ball": "ball", "pot": "pot", "block": "block", "cloth": "cloth"})
	if run == null:
		return
	expect(_felt(run, "licked", "shard", 8).has(BodyEffect.HURT), "licking a sharp hard thing cuts")
	expect(band(run, "shard", "stained") == &"stained", "and leaves it stained")
	for event in ["licked", "tapped", "item_taken"]:
		expect(not _felt(run, event, "frond", 6).has(BodyEffect.HURT), "a soft leaf does not cut when %s" % event)
	expect(_felt(run, "sat_down", "block").has(BodyEffect.HURT) == false, "a flat thing does not throw him")
	expect(_felt(run, "sat_down", "ball", 6).has(BodyEffect.THROW_DOWN), "what rolls throws whoever sits on it")
	expect(_felt(run, "tapped", "pot").has(BodyEffect.STARTLE), "hollow metal rings under the hand")
	set_amount(run, "meat", 1.0, "decay")
	expect(_felt(run, "licked", "meat").has(BodyEffect.TASTE), "gone meat tastes")
	set_amount(run, "cloth", 1.0)
	expect(_felt(run, "draped", "cloth").has(BodyEffect.WET), "a soaked cloth wets the head it is put on")


func _wants(term: int, source: StringName, key: StringName, target = ref("a")) -> WorthCandidate:
	var bindings = RoleBinding.new()
	bindings.bind(&"target", target)
	return WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, &"poke"), bindings, Rules.Rung.WHIM, [WorthReason.new(term, 0.2, source, key)])


func _a_long_way_needs_a_reason() -> void:
	var unknown := func(_place): return false
	var known := func(_place): return true
	var far := PACE * (OfferLimits.LONG_WALK_SECONDS + 1.0)
	var fun = _wants(Rules.Term.BOREDOM_RELIEF, &"novelty", &"stimulation")
	var drink = _wants(Rules.Term.BODILY_NEED, &"known", &"thirst")
	expect(OfferLimits.keeps(fun, far - 2.0 * PACE, PACE, {}, [], known), "a short walk needs none")
	expect(not OfferLimits.keeps(fun, far, PACE, {}, [], known), "a long one for fun does not occur to him")
	expect(not OfferLimits.keeps(drink, far, PACE, {&"thirst": 0.2}, [], known), "nor for a drink he hardly wants")
	expect(OfferLimits.keeps(drink, far, PACE, {&"thirst": 0.6}, [], known), "a thirst is a reason")
	expect(OfferLimits.keeps(_wants(Rules.Term.GOAL, &"project", &"work"), far, PACE, {}, [], known), "so is a work")
	var there = _wants(Rules.Term.CURIOSITY, &"explore", &"unknown", RuntimeWorldRef.place(DomainId.place(&"cove")))
	expect(OfferLimits.keeps(there, far, PACE, {}, [], unknown), "so is a place he never saw")
	expect(not OfferLimits.keeps(there, far, PACE, {}, [], known), "but not one he knows")


func _not_once_more_for_nothing() -> void:
	var known := func(_place): return true
	var fun = _wants(Rules.Term.BOREDOM_RELIEF, &"novelty", &"stimulation")
	var done := {"action": &"poke", "subjects": [ref("a")], "kinds": [], "purpose": "have_fun", "regard": 0.0, "age": 0.0}
	expect(not OfferLimits.keeps(fun, 0.0, PACE, {}, [done], known), "the same again after nothing new does not occur to him")
	expect(OfferLimits.keeps(fun, 0.0, PACE, {}, [done.merged({"regard": 0.4}, true)], known), "after something new it does")
	expect(OfferLimits.keeps(fun, 0.0, PACE, {}, [done.merged({"subjects": [ref("b")]}, true)], known), "and on another thing")
	expect(OfferLimits.keeps(_wants(Rules.Term.BODILY_NEED, &"known", &"hunger"), 0.0, PACE, {}, [done], known), "he eats until he has had enough")


func _odd_acts_stay_apart() -> void:
	var store = AttentionStore.new()
	store.take_up(true)
	expect(store.odd and store.since_odd == 0, "an odd act is counted")
	for index in AttentionStore.ODD_APART + 3:
		store.take_up(false)
	expect(not store.odd and store.since_odd == AttentionStore.ODD_APART, "the count stops at what matters")
