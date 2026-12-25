extends SceneTree

## Where content gives points, another actor walks to what it takes and walks off
## with it, as Wilson does; it takes nothing from a distance. A walk survives a
## save and a load. Content without points is covered by the theft tests.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const ScenarioLayoutLoader = preload("res://src/infrastructure/content_loading/scenario_layout_loader.gd")
const ExperienceRig = preload("res://tools/experience_trace/experience_rig.gd")
const ActorActService = preload("res://src/application/simulation/actor_act_service.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

const PACK := "res://tests/headless/fixtures/theft_island.json"
const PROFILES := "res://content/wilson_profiles.json"
const STEP := 0.5
## Metres per second of the test's actors.
const SPEED := 4.0
const MOST_STEPS := 120

var _failures: Array[String] = []
var _completed := false


func _init() -> void:
	_run()
	if not _completed:
		_failures.append("Test body did not complete; check runtime errors above")
	if _failures.is_empty():
		print("PASS actor_walk_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL actor_walk_test: %d failure(s)" % _failures.size())
	quit(1)


func _run() -> void:
	_takes_after_walking()
	_gives_up_on_what_is_gone()
	_walk_survives_a_load()
	_completed = true


func _takes_after_walking() -> void:
	var rig = _rig()
	if rig == null:
		return
	var acts = _acts(rig)
	var gull = _entity(rig, "gull_1")
	var start: Vector2 = gull.point
	var taken := ""
	var walked := 0
	var carried := false
	for index in MOST_STEPS:
		var before: Vector2 = gull.point
		acts.advance(STEP)
		_expect(before.distance_to(gull.point) <= SPEED * STEP + 0.001, "it never moves faster than it walks: %s to %s" % [before, gull.point])
		var held: Array = _held(rig)
		if taken == "" and held.is_empty() and gull.point != start:
			walked += 1
		if taken == "" and not held.is_empty():
			taken = held[0]
			_expect(gull.point == _entity(rig, taken).point, "it takes what it has walked to")
		if taken != "":
			_expect(_entity(rig, taken).point == gull.point, "what it holds goes with it")
			carried = carried or (gull.point != start and gull.place_id.value == &"beach")
			if gull.point == Vector2(30, 0):
				break
	_expect(walked >= 5, "it walks several steps to what it takes: %d" % walked)
	_expect(taken != "", "it takes a thing")
	_expect(carried, "it walks on its way to the den")
	_expect(gull.place_id.value == &"den" and gull.point == Vector2(30, 0), "it arrives at the den: %s %s" % [gull.place_id.value, gull.point])


func _gives_up_on_what_is_gone() -> void:
	var rig = _rig()
	if rig == null:
		return
	var acts = _acts(rig)
	var state = rig.owners.actors.get_state(RuntimeWorldRef.entity(DomainId.entity(&"gull_1")))
	acts.advance(STEP)
	_expect(state.walk_target != null, "it sets off")
	rig.owners.entities.destroy(state.walk_target.id)
	var gone = state.walk_target
	acts.advance(STEP)
	_expect(state.walk_target == null or not state.walk_target.equals(gone), "it gives up on what is gone")


func _walk_survives_a_load() -> void:
	var rig = _rig()
	if rig == null:
		return
	var acts = _acts(rig)
	for index in 3:
		acts.advance(STEP)
	var copy = rig.restored_copy()
	_expect(copy != null, "it loads")
	if copy == null:
		return
	var again = _acts(copy)
	for index in 40:
		acts.advance(STEP)
		again.advance(STEP)
		var a = _entity(rig, "gull_1")
		var b = _entity(copy, "gull_1")
		_expect(a.point == b.point and a.place_id.equals(b.place_id), "the loaded walk goes on the same: step %d %s / %s" % [index, a.point, b.point])
		_expect(_held(rig) == _held(copy), "and takes the same: %s / %s" % [_held(rig), _held(copy)])
		if not _failures.is_empty():
			return


func _acts(rig):
	return ActorActService.new(
		rig.owners.actors, rig.owners.entities, rig.runtime.world_query, rig.content, rig.runtime.action_execution,
		rig.runtime.world_commands, rig.owners.run_random.run_seed
	)


func _entity(rig, name: String):
	return rig.owners.entities.get_entity(DomainId.entity(StringName(name)))


## Names of the things the gull holds.
func _held(rig) -> Array:
	var gull = RuntimeWorldRef.entity(DomainId.entity(&"gull_1"))
	return rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), null, gull).map(
		func(relation): return String(relation.subject.id.value))


## The theft pack with points: the things lie 12 m from the actor, its den 30 m.
func _rig():
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	pack["profiles"] = JSON.parse_string(FileAccess.get_file_as_string(PROFILES))["profiles"]
	pack["places"] = [
		{"id": "beach", "point": [0.0, 0.0], "neighbours": ["den"]}, {"id": "den", "point": [30.0, 0.0]},
	]
	pack["scenario"]["wilson_point"] = [0.0, 14.0]
	var points := {"gull_1": [0.0, 0.0], "fig_1": [0.0, 12.0], "stone_1": [-12.0, 0.0]}
	for placement in pack["scenario"]["placements"]:
		placement["point"] = points[placement["id"]]
	for actor in pack["actors"]:
		actor["walk_speed"] = SPEED
	var content = ContentPackLoader.new().load_dictionary(pack)
	var layout = ScenarioLayoutLoader.new().load_json(JSON.stringify(pack))
	if not (content.ok and layout.ok):
		_failures.append("the pack loads: %s %s" % [content.diagnostics, layout.diagnostics])
		return null
	var rig = ExperienceRig.new()
	var failure: String = rig.start(content.value, layout.value, 3, content.value.get_wilson_profile_definition(&"explorer"))
	_expect(failure.is_empty(), failure)
	return rig if failure.is_empty() else null


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
