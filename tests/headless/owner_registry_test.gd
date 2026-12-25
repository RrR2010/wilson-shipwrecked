extends SceneTree

## Every state owner is registered for the simulation snapshot
## (SimulationOwnerSections): a new owner that is not registered fails here, and
## a registered one survives a save and a load.

const SimulationOwnerSections = preload("res://src/infrastructure/persistence/simulation_owner_sections.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const SimulationOwnerSet = preload("res://src/application/bootstrap/simulation_owner_set.gd")
const RestoredSimulationState = preload("res://src/infrastructure/persistence/restored_simulation_state.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")

const PACK := "res://tests/headless/fixtures/theft_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const STATE_OWNER := "res://src/domain/core/state_owner.gd"
const STEPS := 30

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS owner_registry_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL owner_registry_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	var sections: Array = SimulationOwnerSections.all()
	var registered: Array = sections.map(func(section): return String(section.owner))
	var carried: Array = _variables(SimulationOwnerSet)
	for name in carried:
		_expect(registered.count(name) == 1, "owner '%s' of SimulationOwnerSet is registered once" % name)
	for name in registered:
		_expect(carried.has(name), "registered owner '%s' is in SimulationOwnerSet" % name)
	var restored_names: Array = _variables(RestoredSimulationState)
	for section in sections:
		_expect(restored_names.has(String(section.restored_as)), "RestoredSimulationState holds '%s'" % section.restored_as)

	var rig = _rig()
	if rig == null:
		return
	for step in STEPS:
		rig.step()

	# Every store under src is one of the registered owners, or saved elsewhere.
	var held: Dictionary = {}
	for name in carried:
		var owner = rig.owners.get(name)
		if owner is Object and owner.get_script() != null:
			held[owner.get_script().resource_path] = true
	for path in _scripts("res://src"):
		var base = load(path).get_base_script()
		if base != null and base.resource_path == STATE_OWNER:
			_expect(held.has(path) or SimulationOwnerSections.PERSISTED_ELSEWHERE.has(path),
				"%s is a state owner that no snapshot registers" % path)

	var service = SimulationSnapshotService.new()
	var snapshot: Dictionary = service.capture_owners(rig.owners)
	var keys: Array = ["schema_version"]
	for section in sections:
		keys.append_array(section.keys)
	for key in keys:
		_expect(keys.count(key) == 1, "snapshot key '%s' has one owner" % key)
	keys.sort()
	var written: Array = snapshot.keys()
	written.sort()
	_expect(written == keys, "a snapshot holds the registered keys: %s / %s" % [written, keys])

	var restored = service.restore(JSON.parse_string(JSON.stringify(snapshot)), rig.content.need_set())
	for section in sections:
		var alone: Dictionary = section.capture.call(restored.get(section.restored_as), service._codec)
		for key in section.keys:
			_expect(JSON.stringify(alone[key]) == JSON.stringify(snapshot[key]), "'%s' survives a load" % key)
	_completed = true


func _variables(script: GDScript) -> Array:
	return script.get_script_property_list() \
			.filter(func(property): return property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) \
			.map(func(property): return String(property.name))


func _scripts(folder: String) -> Array:
	var result: Array = []
	for name in DirAccess.get_files_at(folder):
		if name.ends_with(".gd"):
			result.append(folder.path_join(name))
	for name in DirAccess.get_directories_at(folder):
		result.append_array(_scripts(folder.path_join(name)))
	return result


func _rig():
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	if not (content.ok and layout.ok):
		_failures.append("%s does not load" % PACK)
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 5, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), failure)
	return rig if failure.is_empty() else null


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
