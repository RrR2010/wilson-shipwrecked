extends "res://tests/headless/support/theft_case.gd"

const ObservedEvent = preload("res://src/domain/cognition/observed_event.gd")
const PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")

## A thing gone unseen is a weak hunch about who did it, "don't know" always among
## the answers. A sceptic never blames the unseen presence; a fervent one may.
## What he sees afterwards confirms or undoes it.


func _run() -> void:
	var sceptic := _causes(&"stubborn")
	var fervent := _causes(&"cautious")
	_expect(sceptic.has("unknown") and fervent.has("unknown"), "he may not know: %s %s" % [sceptic, fervent])
	_expect(not sceptic.has("unseen_presence"), "a sceptic does not blame it: %s" % sceptic)
	_expect(fervent.has("unseen_presence"), "a fervent one may: %s" % fervent)
	_expect(sceptic.has("nature"), "nature is a candidate: %s" % sceptic)
	_expect(fervent.has("known_actor"), "an actor seen there may be blamed: %s" % fervent)

	# The presence is credited at the profile's rate, and undone takes it back.
	var seed: int = fervent.get("unseen_presence", 1)
	var rig = _rig(seed, {}, &"cautious")
	var before: float = rig.owners.presence.presence_belief
	_unseen_theft(rig)
	_expect(rig.owners.suspicions.get_entry(_entity("fig_1")) != null, "opened")
	var believed: float = rig.owners.presence.presence_belief
	_expect(believed > before, "belief grows: %s -> %s" % [before, believed])
	var copy = rig.restored_copy()
	_expect(copy != null and _hunches(copy) == _hunches(rig), "suspicion persisted")
	_drop(rig, "fig_1", "grove")
	_walk(rig, "grove")
	_steps(rig, 2)
	_expect(rig.owners.suspicions.get_entry(_entity("fig_1")) == null, "found elsewhere: undone")
	_expect(rig.owners.presence.presence_belief < believed, "and believes a little less")

	# Finding it with the thief settles it, and a suspect is a place to look.
	var found = _rig(3, {}, &"stubborn")
	_unseen_theft(found)
	_walk(found, "den")
	_steps(found, 2)
	var entry = found.owners.suspicions.get_entry(_entity("fig_1"))
	_expect(entry != null and entry.confirmed and entry.actor.equals(_entity("gull_1")), "seen with it: %s" % entry)
	_expect_equal(found.owners.suspicions.suspects_for(_entity("fig_1")).map(func(who): return String(who.id.value)), ["gull_1"], "suspects")
	_nothing_is_done_to_what_he_knows_is_gone()
	_windfall()
	_completed = true


## He saw it was not there: no act on it until he sees it again, and seeing it in
## the thief's hold offers none either.
func _nothing_is_done_to_what_he_knows_is_gone() -> void:
	var rig = _rig(2, {}, &"cautious")
	_look(rig)
	_walk(rig, "grove")
	_steps(rig, 24)
	_walk(rig, "beach")
	# One step: he has just seen it is gone and has not gone after anything.
	_steps(rig, 1)
	var gone = rig.owners.beliefs.location_entry(_entity("fig_1"))
	_expect(gone != null and gone.missing, "he knows it is gone")
	var on_it: Array = _acts_on(rig, "fig_1")
	_expect(on_it.is_empty(), "nothing is offered on the missing fig: %s" % [on_it])
	_walk(rig, "den")
	_steps(rig, 3)
	var seen = rig.owners.beliefs.location_entry(_entity("fig_1"))
	_expect(seen != null and not seen.missing and seen.proposition.claim.object.equals(_entity("gull_1")), "seen with the thief")
	_expect(_acts_on(rig, "fig_1").is_empty(), "held by another, nothing is offered on it: %s" % [_acts_on(rig, "fig_1")])
	# Away from the thief, who would only take it again.
	_drop(rig, "fig_1", "grove")
	_walk(rig, "grove")
	_steps(rig, 2)
	_expect(_acts(rig).has("eat fig_1"), "seen loose, it is offered again: %s" % [_acts(rig).keys()])


func _acts_on(rig, id: String) -> Array:
	return _acts(rig).keys().filter(func(act): return id in act.split(" "))


## Food that turns up may be credited to the presence, which then grows on him.
func _windfall() -> void:
	for seed in range(1, 13):
		var rig = _rig(seed, {}, &"cautious")
		_look(rig)
		var before: float = rig.owners.presence.presence_belief
		var observed = ObservedEvent.new(
			DomainId.event_definition(&"washed_up"), null, &"windfall", {&"target": _entity("fig_1")}, [&"vision"] as Array[StringName])
		rig.suspicion.process(PerceptionResult.new([observed]), {}, [])
		var entry = rig.owners.suspicions.get_entry(_entity("fig_1"))
		_expect(entry != null and entry.anomaly == &"windfall" and entry.cause != &"known_actor", "windfall wondered about")
		if entry != null and entry.cause == &"unseen_presence":
			_expect(rig.owners.presence.presence_belief > before and rig.owners.presence.trust > 0.0, "credited")
			return
	_failures.append("the presence is never credited")


## cause -> first seed that drew it, over fresh unseen thefts.
func _causes(profile: StringName) -> Dictionary:
	var found := {}
	for seed in range(1, 13):
		var rig = _rig(seed, {}, profile)
		if rig == null:
			return found
		# He has seen this one take things before.
		rig.owners.suspicions.remember_taker(_entity("gull_1"))
		_unseen_theft(rig)
		var entry = rig.owners.suspicions.get_entry(_entity("fig_1"))
		_expect(entry != null and not entry.confirmed, "a weak hunch for seed %d" % seed)
		if entry != null and not found.has(String(entry.cause)):
			found[String(entry.cause)] = seed
		_expect(rig.owners.suspicions.get_entry(_entity("gull_1")) == null, "no wondering about an actor gone")
	return found


func _hunches(rig) -> Array:
	return rig.owners.suspicions.entries().map(func(entry): return "%s %s %s %s" % [entry.subject.sort_key(), entry.anomaly, entry.cause, entry.confirmed])


## It lies loose somewhere else.
func _drop(rig, id: String, place: String) -> void:
	for relation in rig.owners.relations.find_relations(DomainId.relation_type(&"held_by"), _entity(id)):
		rig.owners.relations.remove_relation(relation)
	rig.owners.entities.set_place(DomainId.entity(StringName(id)), DomainId.place(StringName(place)))
