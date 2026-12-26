extends SceneTree

## Every "recompute only what changed" shortcut gives exactly the full result.
## Two equal runs, one with the shortcuts and one without, go through the same
## seeded random changes to the World and the same loads, and must hold the same
## saved state after every step.

const RecomputeShortcuts = preload("res://src/domain/core/recompute_shortcuts.gd")
const WorkMeter = preload("res://src/domain/core/work_meter.gd")
const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const EntityInstance = preload("res://src/domain/world/entity_instance.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")
const RelationTypes = preload("res://src/domain/content/relation_types.gd")
const RelationType = preload("res://src/domain/content/relation_type_definition.gd")

const PROFILES := "res://content/wilson_profiles.json"
const FIXTURES := "res://tests/headless/fixtures/"
const NEEDS := {&"hunger": 0.6, &"thirst": 0.75, &"stimulation": 0.55}
## Packs with growth, renewal, assemblies, sites, other actors and points, and a
## crowded one.
const PACKS := [
	FIXTURES + "experience_island.json", FIXTURES + "transformation_island.json", FIXTURES + "assembly_island.json",
	FIXTURES + "project_site_island.json", FIXTURES + "theft_island.json", FIXTURES + "distance_island.json",
	FIXTURES + "runtime_island.json", "res://tools/decision_study/content/study_island.json",
]
const PROFILE_NAMES: Array[StringName] = [&"explorer", &"cautious", &"stubborn"]
const SITUATIONS_PER_PACK := 4
const STEPS := 40
## The crowded pack costs more per step.
const CROWDED_SITUATIONS := 2

var _failures: Array[String] = []
var _completed := false
var _changes := 0
var _full_work := 0
var _short_work := 0


func _init() -> void:
	_run()
	RecomputeShortcuts.enabled = true
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS recompute_shortcuts_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL recompute_shortcuts_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	for pack_index in PACKS.size():
		var path: String = PACKS[pack_index]
		var count: int = CROWDED_SITUATIONS if path.begins_with("res://tools/") else SITUATIONS_PER_PACK
		for situation in count:
			_compare(path, pack_index * 100 + situation, PROFILE_NAMES[situation % PROFILE_NAMES.size()])
			if not _failures.is_empty():
				return
	_expect(_changes > 200, "the World was changed often enough: %d" % _changes)
	_expect(_short_work * 2 < _full_work, "the shortcuts skip work: %d of %d" % [_short_work, _full_work])
	_completed = true


func _compare(path: String, run_seed: int, profile: StringName) -> void:
	var short = _start(path, run_seed, profile)
	var full = _start(path, run_seed, profile)
	if short == null or full == null:
		return
	var random := RandomNumberGenerator.new()
	random.seed = run_seed + 1
	for index in STEPS:
		if random.randf() < 0.5:
			var chance := random.randi()
			_change(short, chance)
			_change(full, chance)
		if random.randf() < 0.06:
			short = short.restored_copy()
			full = full.restored_copy()
			if short == null or full == null:
				_failures.append("%s seed %d does not load again" % [path, run_seed])
				return
		_short_work += _step(short, true)
		_full_work += _step(full, false)
		var with_shortcuts := _saved(short)
		var without := _saved(full)
		if with_shortcuts != without:
			_failures.append("%s seed %d differs at step %d: %s" % [path, run_seed, index, _difference(with_shortcuts, without)])
			return


func _step(rig, shortcuts: bool) -> int:
	RecomputeShortcuts.enabled = shortcuts
	WorkMeter.start()
	rig.step()
	var work := 0
	for amount in WorkMeter.stop().values():
		work += amount
	return work


func _saved(rig) -> String:
	return JSON.stringify(SimulationSnapshotService.new().capture_owners(rig.owners))


func _difference(a: String, b: String) -> String:
	var at := 0
	while at < mini(a.length(), b.length()) and a[at] == b[at]:
		at += 1
	return "%s / %s" % [a.substr(maxi(0, at - 120), 200), b.substr(maxi(0, at - 120), 200)]


func _start(path: String, run_seed: int, profile: StringName):
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	if not (content.ok and layout.ok):
		_failures.append("%s does not load: %s %s" % [path, content.diagnostics, layout.diagnostics])
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, run_seed, content.value.get_wilson_profile_definition(profile), NEEDS)
	_expect(failure.is_empty(), "%s starts: %s" % [path, failure])
	return rig if failure.is_empty() else null


## One change to the World through its stores, the same for the same `chance`.
func _change(rig, chance: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = chance
	var entities: Array = rig.owners.entities.entities().filter(
		func(entity): return entity.lifecycle == EntityInstance.Lifecycle.ACTIVE)
	if entities.size() < 2:
		return
	var entity = entities[random.randi_range(0, entities.size() - 1)]
	var other = entities[random.randi_range(0, entities.size() - 1)]
	var subject = RuntimeWorldRef.entity(entity.id)
	var relations: Array = rig.owners.relations.relations()
	var done := true
	match random.randi_range(0, 7):
		0:
			done = rig.owners.entities.set_place(entity.id, other.place_id, other.point).ok
		1:
			done = random.randf() < 0.3 and rig.owners.entities.destroy(entity.id).ok
		2:
			done = entity.quantity is int and rig.owners.entities.change_quantity(entity.id, 1 if entity.quantity == 0 else -1).ok
		3:
			# A thing conceals another, then or later shows it again.
			done = entity != other and rig.owners.relations.add_relation(WorldRelation.new(
				DomainId.relation_type(RelationTypes.with_trait(RelationType.CONCEALS)[0]),
				RuntimeWorldRef.entity(other.id), subject)).ok
		4:
			done = not relations.is_empty() and rig.owners.relations.remove_relation(
				relations[random.randi_range(0, relations.size() - 1)]).ok
		5:
			var definition = rig.content.get_entity_definition(entity.type_id)
			var tags: Array = definition.perceivable_tags().filter(func(tag): return not tag.is_capability())
			done = false
			if not tags.is_empty():
				var tag = tags[random.randi_range(0, tags.size() - 1)]
				var donor: Variant = rig.runtime.world_query.get_instance_property(RuntimeWorldRef.entity(other.id), tag.target)
				# A state moves only as the World moves it.
				var axis = null if rig.content.composition == null else rig.content.composition.axis_of_property(tag.target)
				if donor != null and axis != null:
					done = rig.owners.entities.set_state(entity.id, axis, float(donor)).ok
				elif donor != null:
					done = rig.owners.entities.set_property_override(entity.id, tag.target, donor).ok
		6:
			done = rig.owners.entities.clear_property_override(entity.id, _any_override(entity)).ok if _any_override(entity) != null else false
		7:
			done = random.randf() < 0.4 and entity.type_id.value != other.type_id.value \
					and rig.content.hosted_assembly(entity.type_id) == null and rig.content.hosted_assembly(other.type_id) == null \
					and rig.owners.entities.transform(entity.id, other.type_id, {}, other.quantity).ok
	if done:
		_changes += 1


func _any_override(entity):
	var keys: Array = entity.state_overrides().keys()
	keys.sort_custom(func(a, b): return String(a) < String(b))
	for key in keys:
		var name := String(key).get_slice(":", String(key).get_slice_count(":") - 1)
		return DomainId.property(StringName(name))
	return null


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
