extends "res://tests/headless/support/composition_case.gd"

## Shared body of the memory and thought tests: a small beach where touching some
## things hurts, all of it data that exists only here.

const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const DecisionSelectionResult = preload("res://src/domain/cognition/decision_selection_result.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")

## The things of these tests, and the thoughts the stories must come to: what the
## preview tool draws is what the simulation says.
const STORIES := "res://tools/thought_preview/stories.json"
const TWO := ["actor", "target"]

var _stories: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(STORIES))


static func act(id: String, extra: Dictionary = {}) -> Dictionary:
	return {"id": id, "roles": TWO, "requirements": {"kind": "all_of"}}.merged(extra, true)


static func done(id: String, event: String) -> Dictionary:
	return {"id": id + "_default", "action": id, "duration": 1.0, "commit_fraction": 0.5, "event": event, "effects": []}


func memory_pack(kinds: Array = []) -> Dictionary:
	var objects: Array = _stories.objects.filter(func(object): return kinds.is_empty() or kinds.has(object.id))
	var pack := pack_of(objects, {"forms": _stories.forms.duplicate(true)})
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json"))["profiles"]
	pack["properties"] = _stories.properties.duplicate(true)
	pack["events"] = ["patted", "stung", "drank", "looked_closer", "kept_away", "lingered", "danced"].map(func(id):
		return {"id": id, "perceptible_roles": TWO, "modalities": ["vision"]})
	pack["actions"] = [
		act("pat"), act("drink", {"requirements": {"kind": "has_capability", "role": "target", "capability": "drinkable"}}),
		act("look_closer", {"responses": ["examine"], "expressive": true, "pose": "lean_in"}), act("keep_away", {"responses": ["avoid"], "at_range": true}),
		act("linger", {"responses": ["dwell"], "at_range": true}), act("dance", {"responses": ["celebrate"], "at_range": true})]
	pack["resolutions"] = [done("drink", "drank"), done("look_closer", "looked_closer"), done("keep_away", "kept_away"), done("linger", "lingered"), done("dance", "danced"), {
		"id": "pat_default", "action": "pat", "duration": 1.0, "commit_fraction": 0.5, "outcomes": [
			{"id": "hurt", "when": {"kind": "property_compare", "role": "target", "property": "stings", "op": ">=", "value": 0.5}, "effects": [], "event": "stung"},
			{"id": "fine", "effects": [], "event": "patted"}]}]
	pack["weakenings"] = [{"action": "pat", "event": "stung", "amount": 0.5}]
	pack["need_reliefs"] = [{"need": "thirst", "action": "drink", "event": "drank", "property": "hydration_relief", "role": "target"}]
	pack["emotions"] = [
		{"id": "fear", "fade_seconds": 60, "appraisals": [{"appraisal": "harm_expected", "intensity": 0.8}],
			"responses": [{"response": "avoid", "from": 0.4}, {"response": "examine", "from": 0.1, "until": 0.4}]},
		{"id": "joy", "fade_seconds": 60, "appraisals": [{"appraisal": "better_than_expected", "intensity": 0.8}],
			"responses": [{"response": "celebrate", "from": 0.3}]}]
	return pack


## `placed`: id -> type; `overrides`: id -> {property: value} of that individual.
func rig_on(pack: Dictionary, placed: Dictionary, drives: Dictionary = {}, profile := "explorer"):
	pack.scenario.placements = placed.keys().map(func(id): return {"id": id, "type": placed[id], "place": "beach"})
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok or not layout.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(StringName(profile)), drives)
	expect(failure.is_empty(), "the run starts: %s" % failure)
	return rig if failure.is_empty() else null


## Something new on the beach.
func washes_up(rig, id: String, type: String) -> void:
	expect(rig.owners.entities.add_entity(EntityInstance.new(DomainId.entity(StringName(id)), DomainId.entity_type(StringName(type)), DomainId.place(&"beach"))).ok, "%s washes up" % id)


## Steps without a periodic review: he does not take anything up by himself.
func quiet_steps(rig, steps: int = 1) -> void:
	for index in steps:
		rig.owners.current_intention.clear(&"test")
		rig.clock = 1
		rig.step()


## Time passes with nothing going on, once what he was at is over.
func time_passes(rig, seconds: float) -> void:
	rig.emotions.clear()
	quiet_steps(rig, 10)
	rig.emotions.clear()
	rig.owners.episodes.advance(seconds)
	quiet_steps(rig, 21)
	rig.emotions.clear()


func offered(rig) -> Dictionary:
	var found := {}
	for candidate in rig.offers(rig.source.generate()):
		var words: Array = [String(candidate.intention_id.value)]
		for role in [&"target", &"component"]:
			if candidate.bindings.has(role):
				words.append(String(candidate.bindings.get_subject(role).id.value))
		found[" ".join(words)] = candidate
	return found


func emotional_worth(rig, act_name: String) -> float:
	var candidate = offered(rig).get(act_name)
	var total := 0.0
	for reason in [] if candidate == null else candidate.reasons:
		if reason.term == preload("res://src/domain/cognition/decision_rules.gd").Term.EMOTION:
			total += reason.value
	return total


## Has him do it, to the end. Returns the thoughts he had, one per change.
func does(rig, act_name: String) -> Array:
	var choice = offered(rig).get(act_name)
	expect(choice != null, "%s is offered: %s" % [act_name, offered(rig).keys()])
	if choice == null:
		return []
	rig.commit.apply(DecisionSelectionResult.new(choice, &"test"), &"step")
	var taken = rig.owners.current_intention.current()
	var thoughts: Array = []
	for index in 40:
		rig.clock = 1
		rig.step()
		var thought = rig.composition.thoughts.current
		if thought != null and (thoughts.is_empty() or thoughts.back() != thought.to_record()):
			thoughts.append(thought.to_record())
		var now = rig.owners.current_intention.current()
		if now == null or now.selected_step_id != taken.selected_step_id:
			return thoughts
	expect(false, "%s came to an end" % act_name)
	return thoughts


func feels(rig, emotion: String, id: String):
	for state in rig.emotions.active():
		if state.emotion == StringName(emotion) and state.subject != null and state.subject.equals(ref(id)):
			return state
	return null


func memory_of(rig, emotion: String):
	for entry in rig.owners.episodes.memories():
		if entry["memory"].emotion == StringName(emotion):
			return entry["memory"]
	return null


## The thought is the one told in the stories, whatever its id.
func expect_told(thought, story: String, index: int) -> void:
	var record: Dictionary = {} if thought == null else (thought if thought is Dictionary else thought.to_record()).duplicate()
	record.erase("thought_id")
	expect_equal(record, _stories.stories[story][index], "%s, %d" % [story, index])
