extends "res://tests/headless/support/composition_case.gd"

## What Wilson makes of the states of things: he sees the band and never the
## number, a state at rest says nothing, and what a state takes away is no longer
## there for him to find.

const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")


func _run() -> void:
	_he_sees_the_band_and_forgets_it_when_it_is_gone()
	_what_he_handles_shows_what_it_no_longer_does()
	_what_he_does_not_see_he_does_not_know()
	_completed = true


func _rig(conditions: Dictionary):
	var pack := pack_of([thing("rag", "sheet", "cloth", "M"), thing("note", "sheet", "paper", "S")], {}, conditions)
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string("res://content/wilson_profiles.json"))["profiles"]
	pack.scenario.placements = [{"id": "rag_1", "type": "rag", "place": "beach"}, {"id": "note_1", "type": "note", "place": "cave"}]
	var content = load_pack(pack)
	var layout = ScenarioLayoutLoader.new().load_dictionary(pack)
	expect(content.ok and layout.ok, "the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
	if not content.ok:
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"explorer"))
	expect(failure.is_empty(), "the run starts: %s" % failure)
	return rig if failure.is_empty() else null


func _set(rig, id: String, value: float) -> void:
	rig.owners.entities.set_state(DomainId.entity(StringName(id)), rig.content.composition.axis(&"moisture"), value)


func _held(rig, id: String, name: StringName) -> Variant:
	return rig.believed().property_value(ref(id), name)


func _he_sees_the_band_and_forgets_it_when_it_is_gone() -> void:
	var rig = _rig({})
	if rig == null:
		return
	rig.step()
	expect_equal(_held(rig, "rag_1", &"moisture"), null, "a dry cloth is just a cloth")
	expect(_held(rig, "rag_1", &"covering") == true, "that covers")
	_set(rig, "rag_1", 0.95)
	rig.step()
	expect(FeatureCues.labels(&"target", {&"moisture": _held(rig, "rag_1", &"moisture")}, rig.content) == ["target.moisture=soaked"], "he sees it soaked")
	expect(_held(rig, "rag_1", &"moisture") != 0.95, "and not how much")
	_set(rig, "rag_1", 0.5)
	rig.step()
	expect(FeatureCues.labels(&"target", {&"moisture": _held(rig, "rag_1", &"moisture")}, rig.content) == ["target.moisture=damp"], "then damp, and only that")
	_set(rig, "rag_1", 0.0)
	rig.step()
	expect_equal(_held(rig, "rag_1", &"moisture"), null, "and then dry again, which is nothing to note")


func _what_he_handles_shows_what_it_no_longer_does() -> void:
	var rig = _rig({})
	if rig == null:
		return
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), ref("rag_1"), RuntimeWorldRef.wilson()))
	rig.step()
	expect(_held(rig, "rag_1", &"absorbent") == true, "in his hand he feels that it takes up water")
	_set(rig, "rag_1", 1.0)
	rig.step()
	expect_equal(_held(rig, "rag_1", &"absorbent"), false, "soaked, he feels that it does not")
	_set(rig, "rag_1", 0.0)
	rig.step()
	expect(_held(rig, "rag_1", &"absorbent") == true, "and dry, that it does again")


func _what_he_does_not_see_he_does_not_know() -> void:
	var rig = _rig({"rain": 1.0})
	if rig == null:
		return
	for step in 120:
		rig.step()
	expect(not rig.runtime.world_query.is_live_subject(ref("note_1")), "the paper elsewhere fell apart in the rain")
	expect(rig.owners.beliefs.entries_about(ref("note_1")).is_empty(), "and he knows nothing of it")
