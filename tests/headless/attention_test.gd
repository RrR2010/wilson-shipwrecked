extends "res://tests/headless/support/composition_case.gd"

## Where his attention is, as rules: moments pass one after the other, a line of
## thought draws him on and fades, tries are counted only while they come to nothing,
## and all of it is bounded and survives a save.

const AttentionStore = preload("res://src/domain/cognition/attention_store.gd")
const HappeningStore = preload("res://src/domain/world/happening_store.gd")
const LineOfThought = preload("res://src/domain/cognition/line_of_thought.gd")
const AttentionService = preload("res://src/application/simulation/attention_service.gd")
const BeliefStore = preload("res://src/domain/cognition/belief_store.gd")
const Gate = preload("res://src/application/simulation/reconsideration_gate.gd")
const Purpose = preload("res://src/domain/cognition/purpose.gd")
const Rules = preload("res://src/domain/cognition/decision_rules.gd")
const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorthCandidate = preload("res://src/domain/cognition/worth_candidate.gd")
const WorthReason = preload("res://src/domain/cognition/worth_reason.gd")
const Lesson = preload("res://src/domain/cognition/lesson.gd")
const ExperienceLedger = preload("res://src/domain/cognition/experience_ledger.gd")
const HunchTable = preload("res://src/domain/cognition/hunch_table.gd")
const BeliefEvidence = preload("res://src/domain/cognition/belief_evidence.gd")
const BeliefProposition = preload("res://src/domain/cognition/belief_proposition.gd")
const FirstEncounter = preload("res://src/domain/cognition/first_encounter.gd")
const EpistemicClaim = preload("res://src/domain/cognition/epistemic_claim.gd")
const PerceptualEvidence = preload("res://src/domain/cognition/perceptual_evidence.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
const BelievedWorld = preload("res://src/domain/cognition/believed_world.gd")
const Codec = preload("res://src/infrastructure/persistence/domain_value_codec.gd")
const Sections = preload("res://src/infrastructure/persistence/simulation_owner_sections.gd")


func _run() -> void:
	_moments_pass_in_turn()
	_tries_count_in_a_row()
	_everything_is_bounded()
	_a_subject_draws_him_on()
	_a_happening_ends_by_itself()
	_what_it_is_for()
	_danger_ends_the_moment()
	_only_what_is_new_earns_a_look()
	_meets_what_is_unlike_all_he_knows()
	_completed = true


func _thing(id: String):
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _moments_pass_in_turn() -> void:
	var store := AttentionStore.new()
	store.give([{"kind": &"watch", "left": 1.0, "subject": _thing("a")}, {"kind": &"joy", "left": 0.5, "subject": null}])
	expect(not store.pass_moment(0.5), "still watching")
	expect(not store.pass_moment(0.5) and store.moment().kind == &"joy", "then he is glad")
	expect(store.pass_moment(0.5) and store.moment() == null, "then nothing holds him")
	expect(not store.pass_moment(0.5), "and it ended only once")
	store.give([{"kind": &"joy", "left": 900.0, "subject": null}])
	expect(store.moment().left <= AttentionStore.MOMENT_SECONDS, "no moment lasts for good")


func _tries_count_in_a_row() -> void:
	var store := AttentionStore.new()
	expect_equal([store.count_try("hit|box"), store.count_try("hit|box")], [1, 2], "the same again")
	expect_equal(store.count_try("hit|jar"), 1, "something else counts for itself")
	expect_equal([store.end_tries("hit|box"), store.end_tries("hit|jar"), store.end_tries("hit|jar")], [2, 1, 0], "success ends it")
	store.count_try("hit|box")
	store.advance(AttentionStore.TRY_SECONDS)
	expect_equal(store.count_try("hit|box"), 1, "and so does time")


func _everything_is_bounded() -> void:
	var store := AttentionStore.new()
	for index in 200:
		store.see("event|%d" % index)
		store.remember_done(&"hit", [_thing("t%d" % index)], [&"box"], "")
	expect_equal(store.snapshot_entries().seen.size(), AttentionStore.MAX_SEEN, "what he has seen")
	expect_equal([store.see("event|199"), store.see("event|0")], [1, 0], "the oldest is forgotten first")
	expect_equal(store.trail().size(), AttentionStore.TRAIL, "what he did")
	for index in 40:
		store.see_strange(_thing("t%d" % index))
	expect_equal(store.strange.size(), AttentionStore.MAX_STRANGE, "what he has not been near")
	store.come_upon(_thing("b"))
	store.watching = _thing("a")
	store.give([{"kind": &"watch", "left": 1.25, "subject": _thing("a")}])
	store.intent = {"of": "x", "purpose": "build"}
	store.count_try("hit|box")
	var codec = Codec.new()
	var definition := {"attention": {}}
	Sections._decode_attention(JSON.parse_string(JSON.stringify(Sections._capture_attention(store, codec))), definition, codec, {})
	var again := AttentionStore.new()
	again.restore(definition.attention)
	expect_equal(JSON.stringify(Sections._capture_attention(again, codec)), JSON.stringify(Sections._capture_attention(store, codec)), "a save gives back all of it")


func _offer(act: String, id: String, term: int = Rules.Term.CURIOSITY, source := &"curiosity", key := &"unknown"):
	var bindings = RoleBinding.new()
	bindings.bind(&"target", _thing(id))
	return WorthCandidate.new(DomainId.new(DomainId.Kind.SEMANTIC_INTENTION, StringName(act)), bindings, Rules.Rung.NEW,
			[WorthReason.new(term, 0.2, source, key)])


func _a_subject_draws_him_on() -> void:
	var store := AttentionStore.new()
	var kinds := {"box_1": &"box", "box_2": &"box", "jar_1": &"jar", "far_1": &"rock"}
	var metres := {"box_1": 1.0, "box_2": 2.0, "jar_1": 3.0, "far_1": 40.0}
	var worth := func(candidate, steadiness := 0.5) -> float:
		var offers: Array = LineOfThought.offers([candidate], store.trail(), func(subject): return kinds[String(subject.id.value)],
				func(subject): return metres[String(subject.id.value)], 0.3, steadiness, 12.0)
		return 0.0 if offers.is_empty() else offers[0].reasons[0].value
	expect_equal(worth.call(_offer("open", "box_1")), 0.0, "nothing to go on from at first")
	store.remember_done(&"hit", [_thing("box_1")], [&"box"], "")
	var same: float = worth.call(_offer("open", "box_1"))
	var kind: float = worth.call(_offer("open", "box_2"))
	var near: float = worth.call(_offer("open", "jar_1"))
	expect(same > kind and kind > near and near > 0.0, "the same thing, then its kind, then what is near: %s %s %s" % [same, kind, near])
	expect_equal(worth.call(_offer("open", "far_1")), 0.0, "what has nothing to do with it gains nothing")
	expect(worth.call(_offer("hit", "box_1")) < near + 0.05, "the very same act again leads nowhere")
	expect(worth.call(_offer("open", "box_1"), 0.9) > same and worth.call(_offer("open", "box_1"), 0.1) < same, "some hold to it more than others")
	expect(worth.call(_offer("open", "box_1"), 1.0) <= Rules.TERM_MAX[Rules.Term.THREAD], "never more than its bound")
	store.advance(45.0)
	expect(worth.call(_offer("open", "box_1")) < same * 0.55, "it fades with time")
	store.remember_done(&"sit", [_thing("far_1")], [&"rock"], "")
	expect(worth.call(_offer("open", "box_1")) < same * 0.37, "and with what came after")
	store.advance(AttentionStore.TRAIL_SECONDS)
	expect_equal(worth.call(_offer("open", "box_1")), 0.0, "until it is gone")
	for turn in LineOfThought.ENOUGH:
		store.remember_done(&"hit", [_thing("box_1")], [&"box"], "")
	expect_equal(worth.call(_offer("open", "box_1")), 0.0, "in the end he has had enough of it")


func _a_happening_ends_by_itself() -> void:
	var store := HappeningStore.new()
	store.begin(&"fell", _thing("a"), 1.5, Vector2(1, 2))
	store.advance(1.0)
	expect_equal(store.left(_thing("a")), 0.5, "half a second to go")
	expect_equal(store.left(_thing("b")), 0.0, "nothing happens to the other")
	store.advance(0.5)
	expect(store.happenings().is_empty(), "over without anyone saying so")
	for index in 40:
		store.begin(&"fell", _thing("t%d" % index), 9.0)
	expect_equal(store.happenings().size(), HappeningStore.MAX_HAPPENINGS, "bounded")


func _what_it_is_for() -> void:
	expect_equal(Purpose.of([]), "", "no reason, no purpose")
	expect_equal(Purpose.of(_offer("a", "b").reasons), Purpose.FIND_OUT, "to find out")
	expect_equal(Purpose.of(_offer("a", "b", Rules.Term.BODILY_NEED, &"ledger", &"thirst").reasons), "need:thirst", "a need")
	expect_equal(Purpose.of(_offer("a", "b", Rules.Term.GOAL, &"project").reasons), Purpose.BUILD, "to build")
	expect_equal(Purpose.of(_offer("a", "b", Rules.Term.THREAD, &"line_of_thought").reasons), "", "going on is no purpose of its own")


func _danger_ends_the_moment() -> void:
	var store := AttentionStore.new()
	var stub := RefCounted.new()
	var service = AttentionService.new(store, HappeningStore.new(), Paced.new(stub), stub, BeliefStore.new(), Calm.new(), null, stub, stub)
	store.give([{"kind": &"joy", "left": 5.0, "subject": null}])
	expect_equal(service.settle([Gate.Trigger.PERIODIC_REVIEW], 0.5, [], false, false, false), [], "nothing is weighed while it lasts")
	expect(service.holds(), "it goes on")
	expect_equal(service.settle([Gate.Trigger.THREAT], 0.5, [], false, false, false), [Gate.Trigger.THREAT], "danger is met at once")
	expect(not service.holds(), "and the moment is over")


## The entries ExperienceRecorder would give for one try of hitting a nut.
func _try(ledger, act: StringName, outcome: StringName, gives: Array) -> Dictionary:
	var kinds := {&"target": &"nut"}
	var prior = ledger.entry(act, kinds)
	var lesson := Lesson.new()
	var times: int = 1 if prior == null else int(prior.outcomes.get(outcome, 0)) + 1
	var failures: int = 0 if prior == null else prior.total() - int(prior.outcomes.get(outcome, 0))
	var fresh: float = 1.0 if prior == null else prior.freshness()
	var is_new: bool = ledger.record(act, kinds, outcome)
	lesson.effects = ledger.teach(act, kinds, [HunchTable.BASE], {"gives": gives})
	return {"lesson": lesson, "times": times, "failures": failures, "fresh": fresh, "new": is_new}


func _only_what_is_new_earns_a_look() -> void:
	var ledger := ExperienceLedger.new()
	var looks: Array = []
	for step in [[&"unbroken", []], [&"unbroken", []], [&"split", [&"edible"]], [&"split", [&"edible"]], [&"split", [&"edible"]]]:
		looks.append(AttentionService.regard_of(_try(ledger, &"hit", step[0], step[1])) * 1.5 >= AttentionService.SHORTEST_LOOK)
	expect_equal(looks, [true, false, true, false, false], "nothing, nothing again, it splits, it splits again")
	expect_equal([AttentionService.regard_of(_try(ledger, &"shake", &"shaken", [])), AttentionService.regard_of(_try(ledger, &"shake", &"shaken", []))],
			[1.0, 0.0], "shaken twice: only the first")
	ledger.seed_hunch(&"crack", "gives:edible", HunchTable.BASE, 0.8, 0.3)
	expect_equal(AttentionService.regard_of(_try(ledger, &"crack", &"split", [&"edible"])), 0.5, "what he had guessed well earns half")
	for time in 6:
		_try(ledger, &"open", &"opened", [&"edible"])
	var known := _try(ledger, &"open", &"opened", [&"edible"])
	expect_equal(AttentionService.regard_of(known), 0.0, "and what he knows, nothing")
	known.fresh = 1.0
	known.lesson.effects = [{"effect": "hurts", "expected": 0.1, "occurred": true, "surprise": 0.9}]
	expect(absf(AttentionService.regard_of(known) - 0.8) < 0.001, "a known result that surprises him earns its share")
	var store := AttentionStore.new()
	var numbers := {"look_seconds": 1.5, "arrival_seconds": 2.0, "reaction_seconds": 3.0}
	var calm = RefCounted.new()
	var service = AttentionService.new(store, HappeningStore.new(), Paced.new(numbers), calm, BeliefStore.new(), Calm.new(), null, calm, Calm.new())
	service.settle([], 0.5, [], true, false, false)
	expect(not service.holds(), "with nothing new he goes straight on")
	service.settle([], 0.5, [], true, true, false)
	expect(store.moment().kind == AttentionStore.LOOK_AROUND, "where he arrives he still looks around")
	store.drop_moments()
	store.regard = 1.0
	service.settle([], 0.5, [], true, false, false)
	expect(store.moment().kind == AttentionStore.LOOK and store.regard == 0.0, "a look is given once")


## The jug is all new to him, the pot he sees next shares its make, and the lid all but a colour.
func _meets_what_is_unlike_all_he_knows() -> void:
	var stage := Meeting.new()
	stage.see("jug")
	expect(stage.service.notice(stage.seen) == false, "from afar it waits")
	stage.at = Vector2(9, 0)
	stage.needs = {&"thirst": 0.9}
	expect(not stage.service.notice(stage.nothing) and stage.store.encounter == null, "an urgent need has no eyes for it")
	stage.needs = {}
	expect(stage.service.notice(stage.nothing), "coming near he stops")
	stage.service.settle([], 0.5, [], false, false, true)
	expect(stage.store.moment() != null and stage.store.moment().kind == AttentionStore.NOTICE, "and looks at it")
	expect(stage.store.encounter != null, "and it stays on his mind")
	stage.store.drop_moments()
	stage.needs = {&"thirst": 0.9}
	stage.service.notice(stage.nothing)
	expect(stage.store.encounter == null, "until an urgent need cuts it")
	stage.needs = {}
	stage.see("lid")
	expect(not stage.service.notice(stage.seen), "he does not stop for one new thing after another")
	stage.store.advance(AttentionStore.ENCOUNTER_APART)
	expect(not stage.service.notice(stage.nothing), "nor ever for what is much like what he knows")
	stage.see("pot")
	expect(stage.service.notice(stage.seen) and stage.store.encounter == null, "at what is half new he only looks")

	var sniff = _offer("sniff", "jug")
	var hit = _offer("hit", "jug")
	var groups := Grouped.new({&"sniff": &"senses", &"hit": &"hit"})
	var told := func(offers): return offers.map(func(offer): return offer.intention_id.value)
	expect_equal(told.call(FirstEncounter.offers([sniff, hit, _offer("sniff", "lid")], _thing("jug"), FirstEncounter.Stage.SENSE, groups)), [&"sniff"], "senses first, on that thing alone")
	expect_equal(told.call(FirstEncounter.offers([sniff, hit], _thing("jug"), FirstEncounter.Stage.TRY, groups)), [&"sniff", &"hit"], "then whatever he thinks best")
	expect_equal(told.call(FirstEncounter.offers([hit], _thing("jug"), FirstEncounter.Stage.SENSE, groups)), [&"hit"], "a thing his senses cannot try is tried at once")
	# The stage is the service's own scene: break that cycle, or the engine reports leaked resources.
	stage.service = null


class Grouped:
	extends RefCounted
	var _groups: Dictionary
	func _init(groups: Dictionary) -> void:
		_groups = groups
	func get_action_definition(id):
		return {"group": _groups[id.value]}


## Wilson standing somewhere, with needs, things he sees and what they are like.
class Meeting:
	extends RefCounted
	const LOOKS := {
		&"jug": {&"form": "jug", &"material": "clay", &"size": "S"},
		&"lid": {&"form": "jug", &"material": "clay", &"look:shiny": "yes"},
		&"pot": {&"form": "pot", &"material": "clay"},
	}
	var at := Vector2.ZERO
	var needs := {}
	var store := AttentionStore.new()
	var beliefs := Placed.new()
	var nothing = PerceptionResult.new()
	var seen
	var service
	func _init() -> void:
		var numbers := {"look_seconds": 1.5, "arrival_seconds": 2.0, "reaction_seconds": 3.0, "nearby_metres": 9.0}
		service = AttentionService.new(store, HappeningStore.new(), Paced.new(numbers), self, beliefs, self, null, self, Calm.new(), self, self)
	func see(kind: String) -> void:
		var subject = RuntimeWorldRef.entity(DomainId.entity(StringName(kind)))
		var claim = EpistemicClaim.property_claim(subject, DomainId.property(BelievedWorld.KIND_PROPERTY), kind)
		var evidence = PerceptualEvidence.new(claim, 1.0, StringName("saw_" + kind), &"vision")
		beliefs.apply_evidence(BeliefEvidence.new(BeliefProposition.new(claim), true, 1.0, StringName("saw_" + kind), &"vision"))
		seen = PerceptionResult.new([], [evidence], [])
	func point():
		return at
	func is_acting() -> bool:
		return false
	func pause() -> void:
		pass
	func need_ids() -> Array:
		return needs.keys()
	func pressure(need_id) -> float:
		return needs[need_id]
	func signature(subject, _believed) -> Dictionary:
		return LOOKS[subject.id.value]


class Placed:
	extends BeliefStore
	func location_entry(_subject):
		return {"point": Vector2(10, 0)}


class Calm:
	extends RefCounted
	func active() -> Array:
		return []
	func need_ids() -> Array:
		return []


class Paced:
	extends RefCounted
	var attention
	var movement = null
	func _init(numbers) -> void:
		attention = numbers
	func need_set():
		return self
	func boredom_ids() -> Array:
		return []
	func definitions() -> Array:
		return []
