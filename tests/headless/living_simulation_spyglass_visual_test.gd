extends SceneTree

const SCENE := preload("res://tools/living_simulation/living_simulation.tscn")
const Id = preload("res://src/domain/core/domain_id.gd")
const Outcome = preload("res://src/domain/actions/action_outcome.gd")
const Effect = preload("res://src/domain/actions/action_effect.gd")
const Binding = preload("res://src/domain/actions/role_binding.gd")
const Command = preload("res://src/domain/world/default_world_command_port.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var island = SCENE.instantiate()
	root.add_child(island)
	for i in range(8):
		await process_frame
	var stand := island.get_node_or_null("SpyglassLocation/SpyglassRestAnchor") as Marker3D
	var carry := island.get_node_or_null("Wilson/VisualRoot/SpyglassCarryAnchor") as Marker3D
	var crate := island.get_node_or_null("CuriositySpot/WreckCrateVisual") as Node3D
	if stand == null or carry == null or crate == null:
		_fail("The scene did not mount the wreck, rest anchor and carry anchor")
		return
	var model := stand.get_node_or_null("SpyglassModel") as Node3D
	if model == null or not _has_mesh(model) or not _has_mesh(crate) or carry.get_child_count() != 0:
		_fail("The spyglass must start visible at the wreck, with no second copy on Wilson")
		return
	var id := model.get_instance_id()
	var owners = island._owners
	var command = Command.new(owners.entities, owners.relations)
	var bind = Binding.new()
	bind.bind(&"actor", island._wilson_ref)
	bind.bind(&"tool", island._food_ref)
	var held = Id.relation_type(&"held_by")
	var pick_up = Id.action(&"pick_up")
	var put_down = Id.action(&"put_down")
	var add = Effect.new(Effect.Kind.CREATE_RELATION, &"tool", held, null, &"actor")
	var drop = Effect.new(Effect.Kind.REMOVE_RELATION, &"tool", held, null, &"actor")
	if not command.apply_outcome(Outcome.new(&"fixture_food_pickup", pick_up, bind, [add], Id.event_definition(&"fixture_food_picked"))).ok:
		_fail("Fixture could not commit another item")
		return
	await process_frame
	await process_frame
	if island.observation_snapshot()["spyglass_held"] or model.get_parent() != stand:
		_fail("Holding a different item must not move the spyglass")
		return
	bind = Binding.new()
	bind.bind(&"actor", island._wilson_ref)
	bind.bind(&"tool", island._spyglass_ref)
	var picked_event = Id.event_definition(&"tool_picked_up")
	if not command.apply_outcome(Outcome.new(&"fixture_spyglass_pickup", pick_up, bind, [add], picked_event)).ok:
		_fail("Fixture could not commit pickup")
		return
	await process_frame
	await process_frame
	if not island.observation_snapshot()["spyglass_held"] or model.get_parent() != carry or model.get_instance_id() != id:
		_fail("The committed pickup must move the same visual instance into Wilson's carry pose")
		return
	if stand.get_node_or_null("SpyglassModel") != null:
		_fail("Pickup left a duplicate at the wreck")
		return
	var overlay = island.get_node("CalibrationOverlay")
	var key := InputEventKey.new()
	key.keycode = KEY_F3
	key.pressed = true
	overlay._input(key)
	var labels := island.find_children("DebugObjectLabel", "Label3D", true, false)
	if overlay.visible or labels.is_empty() or labels.any(func(label): return label.visible):
		_fail("The clean view must hide debug UI and floating diagnostic labels")
		return
	if not model.is_visible_in_tree() or not crate.is_visible_in_tree():
		_fail("Hiding debug must leave the props visible")
		return
	overlay._input(key)
	if not overlay.visible:
		_fail("F3 must restore the debug UI")
		return
	if not command.apply_outcome(Outcome.new(&"fixture_spyglass_release", put_down, bind, [drop], Id.event_definition(&"fixture_spyglass_released"))).ok:
		_fail("Fixture could not clear the held relation")
		return
	await process_frame
	await process_frame
	if island.observation_snapshot()["spyglass_held"] or model.get_parent() != stand or model.get_instance_id() != id:
		_fail("An unheld spyglass must project at its original fixture anchor again")
		return
	print("PASS living_simulation_spyglass_visual_test")
	quit(0)


func _has_mesh(node: Node3D) -> bool:
	for child in node.find_children("*", "MeshInstance3D", true, false):
		if child.mesh != null and child.mesh.get_surface_count() > 0 and child.is_visible_in_tree():
			return true
	return false


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
