extends "res://tests/headless/support/emotion_case.gd"

## A gradual state he can see is one belief about one band (DOMAIN_CATALOGS.md):
## the World keeps the number, and a new band takes the place of the old one.

const DomainId = preload("res://src/domain/core/domain_id.gd")
const FeatureCues = preload("res://src/domain/cognition/feature_cues.gd")

const BANDS := [{"id": "dry", "from": 0.0}, {"id": "damp", "from": 0.2}, {"id": "soaked", "from": 0.7}]
const STEPS := 40


func _run() -> void:
	_a_new_band_replaces_the_old_one()
	_bands_must_cover_the_range_in_order()
	_completed = true


func _fixture() -> String:
	return "res://tests/headless/fixtures/experience_island.json"


## The experience island in the rain, with a stone that shows how wet it is.
func _wet_pack(bands) -> Dictionary:
	var pack := _pack()
	var property := {"id": "moisture", "family": "number", "min": 0.0, "max": 1.0}
	if bands != null:
		property["bands"] = bands
	pack.properties.append(property)
	for entity in pack.entities:
		if entity.id == "stone":
			entity.capabilities.append("absorbent")
			entity.get_or_add("base_properties", {})["moisture"] = 0.0
			entity.perceivable.append({"property": "moisture", "how": "look"})
	pack["weather"] = [{"id": "clear", "min_duration": 600, "max_duration": 600, "conditions": {"rain": 1.0}}]
	pack["weather_transitions"] = [{"from": "clear", "to": "clear", "weight": 1.0}]
	pack["environmental_responses"] = [{"id": "rain_wets", "condition": "rain", "target_property": "moisture", "rate": 0.05, "required_capability": "absorbent"}]
	return pack


func _a_new_band_replaces_the_old_one() -> void:
	var rig = _rig_from(_wet_pack(BANDS))
	if rig == null:
		return
	_look(rig)
	var stone = _ref(rig, "stone_1")
	var seen := {}
	var first_count: int = rig.owners.beliefs.entry_count()
	for index in range(STEPS):
		rig.clock = 1
		rig.step()
		var held: Array = rig.owners.beliefs.entries_about(stone).filter(
			func(entry): return entry.proposition.claim.semantic_id.value == &"moisture")
		_expect_equal(held.size(), 1, "one belief of how wet it is, step %d" % index)
		if held.size() != 1:
			return
		seen[held[0].proposition.claim.value] = true
		_expect(held[0].confidence > 0.0, "and he holds it")
	_expect(rig.owners.entities.get_entity(stone.id) != null, "the stone is there")
	var actual: float = rig.runtime.world_query.get_instance_property(stone, DomainId.property(&"moisture"))
	_expect(actual > 0.7, "the World keeps the number: %s" % actual)
	var values: Array = seen.keys()
	values.sort()
	_expect_equal(values.size(), 3, "he saw three bands: %s" % [values])
	_expect_equal(rig.believed().property_value(stone, &"moisture"), values.back(), "and holds the last")
	_expect(rig.owners.beliefs.entry_count() <= first_count + 8, "beliefs do not grow with the number: %d then %d" % [first_count, rig.owners.beliefs.entry_count()])
	_expect_equal(FeatureCues.labels(&"target", {&"moisture": values.back()}, rig.content), ["target.moisture=soaked"], "a try is seen by the band")


func _bands_must_cover_the_range_in_order() -> void:
	for bad in [[{"id": "a", "from": 0.5}], [{"id": "a", "from": 0.0}, {"id": "b", "from": 0.0}], [{"id": "a", "from": 0.0}, {"id": "a", "from": 0.5}], [{"id": "a", "from": 0.0}, {"id": "b", "from": 1.0}]]:
		var loaded = ContentPackLoader.new().load_dictionary(_wet_pack(bad))
		_expect(not loaded.ok, "refused: %s" % [bad])
