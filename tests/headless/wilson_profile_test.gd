extends SceneTree

const DomainId = preload("res://src/domain/core/domain_id.gd")
const DecisionRules = preload("res://src/domain/cognition/decision_rules.gd")
const DecisionMind = preload("res://src/domain/cognition/decision_mind.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ProductWorldGenerationProfile = preload("res://src/application/bootstrap/product_world_generation_profile.gd")
const ProductNewRunParameters = preload("res://src/application/bootstrap/product_new_run_parameters.gd")
const ProductNewRunGenerator = preload("res://src/application/bootstrap/product_new_run_generator.gd")
const NewRunBootstrapService = preload("res://src/application/bootstrap/new_run_bootstrap_service.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")

const PROFILES_PATH := "res://content/wilson_profiles.json"
## profile: curiosity, risk tolerance, independence (BEHAVIORAL_MODEL.md §4.4)
const EXPECTED := {
	&"explorer": [0.85, 0.65, 0.50],
	&"cautious": [0.60, 0.30, 0.40],
	&"stubborn": [0.62, 0.55, 0.85],
}

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS wilson_profile_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL wilson_profile_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var loaded = ContentPackLoader.new().load_json(FileAccess.get_file_as_string(PROFILES_PATH))
	_expect_true(loaded.ok, "profile content loads: %s" % str(loaded.diagnostics))
	if not loaded.ok:
		return
	var content = loaded.value
	_expect_equal(content.wilson_profile_ids(), ["cautious", "explorer", "stubborn"] as Array[String], "three profiles are authored")
	var traits := {}
	for profile_id in EXPECTED:
		traits[profile_id] = _bootstrap_profile(content, profile_id)
		if traits[profile_id] == null:
			return
	_test_profiles_change_behaviour(traits)
	_test_unchosen_and_unknown_profiles(content)
	_test_loader_rejects_invalid_profiles()
	_completed = true


func _bootstrap_profile(content, profile_id: StringName):
	var definition = content.get_wilson_profile_definition(profile_id)
	_expect_true(not definition.pros.is_empty() and not definition.cons.is_empty(), "%s shows pros and cons" % profile_id)
	var boot = _new_run(content, profile_id)
	_expect_true(boot != null and boot.ok, "%s bootstraps" % profile_id)
	if boot == null or not boot.ok:
		return null
	var chosen = boot.owners.traits
	_expect_equal(chosen.profile_id, profile_id, "profile identity is durable")
	_expect_equal([chosen.curiosity, chosen.risk_tolerance, chosen.independence], EXPECTED[profile_id], "%s trait values" % profile_id)

	var snapshot: Dictionary = SimulationSnapshotService.new().capture(
		boot.owners.entities, boot.owners.relations, boot.owners.wilson_world_state,
		boot.owners.beliefs, boot.owners.current_intention, boot.owners.drives,
		null, null, null, null, null, null, null, null, null, null, boot.owners.run_random, chosen
	)
	var restored = SimulationSnapshotService.new().restore(JSON.parse_string(JSON.stringify(snapshot)), content.need_set())
	_expect_equal(restored.traits.to_record(), chosen.to_record(), "%s traits survive the round trip" % profile_id)
	return chosen


func _test_profiles_change_behaviour(traits: Dictionary) -> void:
	var reach := {}
	var danger := {}
	var suggestion := {}
	for profile_id in traits:
		var chosen = traits[profile_id]
		reach[profile_id] = DecisionMind.derive({&"stimulation": 1.0}, chosen.curiosity, 0.0, []).reach
		danger[profile_id] = DecisionRules.danger_value(0.6, chosen.risk_tolerance, 0.0)
		suggestion[profile_id] = DecisionRules.suggestion_value(chosen.independence, 1.0)
	_expect_true(reach[&"explorer"] > reach[&"stubborn"] and reach[&"stubborn"] > reach[&"cautious"], "curiosity widens reach")
	_expect_true(DecisionRules.rung_open(DecisionRules.Rung.WHIM, reach[&"explorer"]), "a restless explorer can fool around")
	_expect_true(danger[&"cautious"] > danger[&"stubborn"] and danger[&"stubborn"] > danger[&"explorer"], "risk tolerance weakens perceived danger")
	_expect_true(suggestion[&"cautious"] > suggestion[&"explorer"] and suggestion[&"explorer"] > suggestion[&"stubborn"], "independence weakens suggestions")


func _test_unchosen_and_unknown_profiles(content) -> void:
	var unchosen = _new_run(content, &"")
	_expect_true(unchosen != null and unchosen.ok, "a run without a chosen profile still bootstraps")
	if unchosen != null and unchosen.ok:
		_expect_true(unchosen.owners.traits == null, "no profile is silently chosen")
	_expect_true(_new_run(content, &"reckless") == null, "an unknown profile is rejected")


func _test_loader_rejects_invalid_profiles() -> void:
	var valid := {"id": "probe", "curiosity": 0.5, "risk_tolerance": 0.5, "independence": 0.5, "pros": ["a"], "cons": ["b"]}
	_expect_true(_load_profile(valid).ok, "a complete profile loads")
	var missing := valid.duplicate()
	missing.erase("independence")
	_expect_false(_load_profile(missing).ok, "missing trait is rejected")
	_expect_false(_load_profile(valid.merged({"curiosity": 1.5}, true)).ok, "trait outside [0,1] is rejected")
	_expect_false(_load_profile(valid.merged({"persistence": 0.5})).ok, "a profile only sets the three traits")
	_expect_false(_load_profile(valid.merged({"pros": []}, true)).ok, "pros text is required")


func _load_profile(record: Dictionary):
	return ContentPackLoader.new().load_dictionary({"schema_version": 1, "profiles": [record]})


func _new_run(content, profile_id: StringName):
	var world = ProductWorldGenerationProfile.new(&"empty", [DomainId.place(&"beach")])
	var parameters = ProductNewRunParameters.new(&"run", 7, &"empty", 0.0, [], profile_id)
	var generated = ProductNewRunGenerator.new().generate(parameters, world, content)
	if not generated.ok:
		return null
	return NewRunBootstrapService.new().bootstrap(generated.definition, content)


func _expect_true(actual: bool, label: String) -> void:
	if not actual:
		_failures.append("Expected true: %s" % label)


func _expect_false(actual: bool, label: String) -> void:
	if actual:
		_failures.append("Expected false: %s" % label)


func _expect_equal(actual: Variant, expected: Variant, label: String) -> void:
	if actual != expected:
		_failures.append("%s | expected=%s actual=%s" % [label, expected, actual])
