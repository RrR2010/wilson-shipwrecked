extends "res://tests/headless/support/memory_case.gd"

## The thought record (composition design, block 4): what is on his mind, in ids he
## believes and none of how they look. The keepers and the lamp exist only here.

const Thought = preload("res://src/domain/cognition/thought.gd")
const CLOSURE := {"id": "closure", "min": 0, "max": 1, "initial": 0, "applies_when": {"form": {"cavity": {"min": 0.4}}},
	"bands": [{"id": "open", "from": 0}, {"id": "locked", "from": 0.9}], "perceived_by": ["open"], "on_split": "reset", "changes_over_time": false}
const KEEPS := {"id": "keeps_things", "perceived_by": "look", "when": {"form": {"cavity": {"min": 0.4}, "mouth": "wide"}, "size": {"min": "M"}},
	"blocked_by": {"closure": ["locked"]}}


func _run() -> void:
	_the_lamp_and_the_locked("cupboard", "lamp_and_cupboard")
	_the_lamp_and_the_locked("sea_chest", "lamp_and_chest")
	_what_he_found_locked_he_leaves_until_it_is_not()
	_a_thing_without_art_is_still_said()
	_what_he_did_not_find_is_not_in_it()
	_he_does_not_know_what_he_did_not_find_out()
	_a_need_and_a_feeling()
	_nothing_the_domain_says_is_art()
	_completed = true


func _rig(kind: String, locked: bool):
	var pack := memory_pack([kind, "lantern", "milk_nut"])
	pack.composition["state_axes"] = [CLOSURE]
	pack.composition["affordances"] = [KEEPS]
	pack.profiles.map(func(profile): profile.erase("memories"))
	pack.events.append({"id": "stored", "perceptible_roles": ["actor", "component", "target"], "modalities": ["vision"]})
	pack.actions.append({"id": "store", "roles": ["actor", "component", "target"], "requirements": {"kind": "all_of", "children": [
		{"kind": "has_capability", "role": "component", "capability": "graspable"}, {"kind": "has_capability", "role": "target", "capability": "keeps_things"}]}})
	pack.resolutions.append({"id": "store_default", "action": "store", "duration": 1.0, "commit_fraction": 0.5, "event": "stored",
		"effects": [{"kind": "create_relation", "subject_role": "component", "relation": "inside", "object_role": "target"}]})
	var rig = rig_on(pack, {"keeper_1": kind, "lamp_1": "lantern"}, {&"thirst": 0.9})
	if rig == null:
		return null
	if locked:
		set_amount({"owners": rig.owners, "content": rig.content}, "keeper_1", 1.0, "closure")
	quiet_steps(rig, 2)
	return rig


func _store(rig) -> Array:
	for name in offered(rig):
		if name.begins_with("store ") and name.contains("keeper_1") and name.contains("lamp_1"):
			return does(rig, name)
	expect(false, "he could put the lamp away: %s" % [offered(rig).keys()])
	return []


func _the_lamp_and_the_locked(kind: String, story: String) -> void:
	var rig = _rig(kind, true)
	if rig == null:
		return
	var thoughts: Array = _store(rig)
	expect_equal(thoughts.size(), 2, "%s: one thought and then one thing more: %s" % [kind, thoughts])
	if thoughts.size() != 2:
		return
	for index in 2:
		expect_told(thoughts[index], story, index)
	expect(thoughts[0].thought_id == thoughts[1].thought_id, "it is still the same thought")


## He believes it locked: nothing is put in it, neither the lamp nor another thing.
func _what_he_found_locked_he_leaves_until_it_is_not() -> void:
	var rig = _rig("cupboard", true)
	if rig == null:
		return
	washes_up(rig, "lamp_2", "lantern")
	quiet_steps(rig, 1)
	expect(_stores(rig).size() == 2, "both lamps could go in it: %s" % [_stores(rig)])
	_store(rig)
	quiet_steps(rig, 1)
	expect_equal(_stores(rig), [], "found locked, neither")
	set_amount({"owners": rig.owners, "content": rig.content}, "keeper_1", 0.0, "closure")
	quiet_steps(rig, 1)
	expect_equal(_stores(rig), [], "unlocked behind his back, he does not know")
	does(rig, "pat keeper_1")
	quiet_steps(rig, 1)
	expect_equal(rig.believed().property_value(ref("keeper_1"), &"closure"), null, "with his hands on it he finds it is not")
	expect(_stores(rig).size() == 2, "so he can try again: %s" % [_stores(rig)])
	set_amount({"owners": rig.owners, "content": rig.content}, "keeper_1", 1.0, "closure")
	# Whatever he took up of his own accord comes to its end.
	quiet_steps(rig, 10)
	_store(rig)
	quiet_steps(rig, 1)
	expect_equal(_stores(rig), [], "locked once more")
	quiet_steps(rig, int(200.0 / STEP_SECONDS))
	expect(not _stores(rig).is_empty(), "no ban: in time he would try again")


func _stores(rig) -> Array:
	return offered(rig).keys().filter(func(name): return name.begins_with("store ") and name.contains("keeper_1"))


func _a_thing_without_art_is_still_said() -> void:
	var rig = _rig("gloomp", false)
	if rig != null:
		var thoughts: Array = _store(rig)
		expect(not thoughts.is_empty() and thoughts[0].target == {"object": "gloomp", "category": "container"}, "a thing only this test knows: %s" % [thoughts])
		expect(thoughts.all(func(thought): return not thought.has("obstacle") and not thought.has("emotion")), "nothing is in the way of an open one")


## It is locked, and he has no way to know until he tries.
func _what_he_did_not_find_is_not_in_it() -> void:
	var rig = _rig("cupboard", true)
	if rig == null:
		return
	quiet_steps(rig, 5)
	expect(rig.believed().property_value(ref("keeper_1"), &"closure") == null, "from outside he does not know it is locked")
	for name in offered(rig):
		if name.begins_with("store "):
			rig.commit.apply(DecisionSelectionResult.new(offered(rig)[name], &"test"), &"step")
			break
	rig.clock = 1
	var thought = rig.composition.thoughts.update(preload("res://src/domain/cognition/perception_result.gd").new(), null, [], null, 0.5)
	expect(thought != null and not thought.to_record().has("obstacle"), "so his thought does not tell")


## Refused, and nothing he perceives says why.
func _he_does_not_know_what_he_did_not_find_out() -> void:
	var rig = _rig("cupboard", true)
	if rig == null:
		return
	var believed = rig.believed()
	expect(believed.property_value(ref("keeper_1"), &"keeps_things") == true or not offered(rig).keys().any(func(name): return name.begins_with("store ")), "he goes by what he believes")
	var ObservedEvent = preload("res://src/domain/cognition/observed_event.gd")
	var PerceptionResult = preload("res://src/domain/cognition/perception_result.gd")
	var modalities: Array[StringName] = [&"vision"]
	var refused_act = ObservedEvent.new(DomainId.event_definition(&"attempt_rejected"), DomainId.action(&"pat"), &"x",
		{&"actor": RuntimeWorldRef.wilson(), &"target": ref("lamp_1")}, modalities)
	var record: Dictionary = rig.composition.thoughts.update(PerceptionResult.new([refused_act]), null, [], null, 0.5).to_record()
	expect(record.emotion == "confusion" and not record.has("obstacle"), "he only wonders: %s" % record)


func _a_need_and_a_feeling() -> void:
	var rig = _rig("cupboard", false)
	if rig == null:
		return
	washes_up(rig, "nut_1", "milk_nut")
	quiet_steps(rig, 1)
	var thoughts: Array = does(rig, "drink nut_1")
	expect(not thoughts.is_empty() and thoughts[0].intent == "drink", "he thinks of drinking: %s" % [thoughts])
	expect(thoughts.any(func(thought): return thought.mode == "feeling" and thought.emotion == "joy" and thought.target.object == "milk_nut"), "and it makes him glad")
	expect(rig.composition.thoughts.current.id != "", "a thought has an id")


## The domain names no picture, colour or file.
func _nothing_the_domain_says_is_art() -> void:
	var art := RegEx.create_from_string("(?i)\\b(icons?|sprites?|textures?|glb|png|svg)\\b")
	for path in ["res://src/domain/cognition/thought.gd", "res://src/application/simulation/thought_service.gd", "res://content/core_mind.json", "res://content/core_composition.json"]:
		expect(art.search(FileAccess.get_file_as_string(path)) == null, "%s says nothing of art" % path)
