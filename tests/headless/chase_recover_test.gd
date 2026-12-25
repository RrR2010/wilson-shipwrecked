extends "res://tests/headless/support/theft_case.gd"

## Nothing another actor holds can be used. An act content gives the release effect
## makes its target drop what it holds, where it is, and Wilson can get it back.

const RoleBinding = preload("res://src/domain/actions/role_binding.gd")
const WorldRelation = preload("res://src/domain/world/world_relation.gd")


func _run() -> void:
	var rig = _rig()
	if rig == null:
		return
	_look(rig)
	_steps(rig, 12)
	_walk(rig, "den")
	_steps(rig, 2)
	_expect_equal(_holder(rig, "fig_1"), "gull_1", "it has the fig")
	for act in ["eat", "take"]:
		_expect(not _acts(rig).has(act + " fig_1"), "%s is not offered while it holds it" % act)
		_expect(not _start(rig, act), "%s cannot be started" % act)

	_choose(rig, "shout_at gull_1")
	_finish(rig)
	_expect_equal(_holder(rig, "fig_1"), "gull_1", "shouting takes nothing back")

	_choose(rig, "chase gull_1")
	_finish(rig)
	_expect_equal(_holder(rig, "fig_1"), "", "chased, it drops it")
	_expect_equal(_place_of(rig, "fig_1"), _place_of(rig, "gull_1"), "where it is")
	_expect(_acts(rig).has("take fig_1"), "he can get it back: %s" % [_acts(rig).keys()])
	_choose(rig, "take fig_1")
	_finish(rig)
	_expect_equal(_holder(rig, "fig_1"), "wilson", "got back")

	_taken_before_commit()
	_completed = true


## Taken between start and commit: the World refuses.
func _taken_before_commit() -> void:
	var rig = _rig()
	_look(rig)
	_expect(_start(rig, "eat"), "eats a loose fig")
	rig.owners.relations.add_relation(WorldRelation.new(DomainId.relation_type(&"held_by"), _entity("fig_1"), _entity("gull_1")))
	var progress = rig.runtime.action_execution.advance(&"try_eat", 2.0)
	_expect(not rig.runtime.world_commands.apply_outcome(progress.new_outcome).ok, "commit refused")


func _start(rig, act: String) -> bool:
	var resolution = rig.content.get_action_resolution_definition(StringName(act + "_default"))
	var bindings = RoleBinding.new()
	bindings.bind(&"actor", RuntimeWorldRef.wilson())
	bindings.bind(&"target", _entity("fig_1"))
	return rig.runtime.action_execution.start(
		StringName("try_" + act), rig.content.get_action_definition(resolution.action_id), resolution, bindings) != null
