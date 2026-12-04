extends SceneTree

const DIORAMA := preload("res://tools/living_simulation/living_simulation.tscn")
const ID := preload("res://src/domain/core/domain_id.gd")


class FrameProbe extends Node:
	signal projected
	func _process(_delta: float) -> void:
		projected.emit()


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene = DIORAMA.instantiate()
	root.add_child(scene)
	var probe := FrameProbe.new()
	probe.process_priority = 100
	root.add_child(probe)
	var hud = scene.get_node("CalibrationOverlay")
	var projection = scene.get_node("WorldProjection")
	var body := scene.get_node("Wilson") as Node3D
	for i in range(120):
		if scene.is_live() and projection._chest_visual != null:
			break
		await probe.projected
	if not scene.is_live() or projection._chest_visual == null:
		_fail("The normal diorama must be ready")
		return
	var chest = projection._chest_visual
	var rig = projection._wilson_rig
	var parcel: Node3D = chest.get_node("RationParcel")
	var parcel_id := parcel.get_instance_id()
	var expected: Array[StringName] = [&"inspect_chest", &"withdraw_chest_item", &"deposit_chest_item"]
	var seen: Array[StringName] = []
	var arrival := Vector3.ZERO
	var saw_grasp := false
	var saw_carried_clear := false
	var previous_open := false
	var previous_held := false
	var switched_speed := false
	var saw_chest_intention := false
	var chest_intention_frames := 0
	var last: Dictionary = {}
	hud.set_speed_multiplier(16.0)
	for i in range(9500):
		await probe.projected
		var s: Dictionary = scene.observation_snapshot()
		last = s
		if s.intention_target_node == "OpaqueChestLocation":
			saw_chest_intention = true
			chest_intention_frames += 1
		if s.simulation_time >= 600.0:
			break
		if s.intention_target_node == "OpaqueChestLocation" and not switched_speed:
			hud.set_speed_multiplier(1.0)
			switched_speed = true
		var a: Dictionary = s.active_action
		var kind := StringName(a.get("kind", &""))
		if kind in expected and (seen.is_empty() or kind != seen.back()):
			if seen.is_empty():
				arrival = body.global_position
			seen.append(kind)
		if kind in expected:
			var stance: Vector3 = chest.to_local(body.global_position)
			if a.target_node != "OpaqueChestLocation" or stance.z > -0.46 or body.global_position.distance_to(arrival) > 0.04:
				_fail("Chest actions must keep the authored target while Wilson stands outside")
				return
		if not s.chest_open and (parcel.visible or not is_zero_approx(chest.lid_progress())):
			_fail("Reaching the latch must not prematurely open the chest or show its contents")
			return
		if rig != null and kind == &"inspect_chest" and not s.chest_open and a.elapsed > 1.27:
			saw_grasp = rig.chest_hand_contact().distance_to(chest.latch_position()) < 0.10
		if rig != null and s.chest_open and not previous_open:
			if rig.chest_hand_contact().distance_to(chest.latch_position()) > 0.14:
				_fail("The hand must guide the latch when World opens it")
				return
		if s.chest_item_held:
			if not parcel.visible or s.chest_item_inside or not s.spyglass_held:
				_fail("Wilson must carry the visible ration, not exchange or lose his spyglass")
				return
			if rig != null and not previous_held and parcel.global_position.distance_to(chest.parcel_position()) > 0.10:
				_fail("Withdrawal must begin at the actual parcel, not teleport to the idle hand")
				return
			if parcel.global_position.y > 0.60:
				saw_carried_clear = true
		elif s.chest_item_inside and chest.lid_progress() >= 1.0:
			if not parcel.visible or not parcel.global_position.is_equal_approx(chest.parcel_position()):
				_fail("Stored rations should remain visible in the open chest, not in Wilson's hand")
				return
			if rig != null and previous_held and rig.ration_hand_pose().origin.distance_to(chest.parcel_position()) > 0.10:
				_fail("The deposit must land as his hand reaches the chest")
				return
		previous_open = s.chest_open
		previous_held = s.chest_item_held
		if seen == expected and kind != &"deposit_chest_item":
			var receipts: Array = scene._tool_world_query.find_relations(ID.relation_type(&"chest_cycle_completed"), scene._chest_ref, scene._chest_ref)
			if receipts.size() != 1 or not s.chest_item_inside or not s.chest_contents_known or s.chest_item_held 					or parcel.get_instance_id() != parcel_id or not saw_carried_clear or (rig != null and not saw_grasp):
				_fail("The full natural cycle must use one ration prop and one authoritative receipt")
				return
			print("Visual fixture: ", "with optional rig" if rig != null else "placeholder")
			print("PASS living_simulation_chest_custody_test")
			quit(0)
			return
	_fail(
		(
			"The seed did not complete inspection, withdrawal and deposit in order " +
			"(seen=%s chest_intention=%s chest_intention_frames=%d speed_switched=%s " +
			"time=%.2f last_intention=%s target=%s motion=%s chest_open=%s " +
			"contents_known=%s inside=%s held=%s project=%d/100 meals=%d " +
			"explores=%d hunger=%.2f)"
		) % [
			str(seen),
			str(saw_chest_intention),
			chest_intention_frames,
			str(switched_speed),
			float(last.get("simulation_time", -1.0)),
			String(last.get("intention_key", "")),
			String(last.get("intention_target_node", "")),
			str(last.get("motion_status", -1)),
			str(last.get("chest_open", false)),
			str(last.get("chest_contents_known", false)),
			str(last.get("chest_item_inside", false)),
			str(last.get("chest_item_held", false)),
			int(last.get("project_contributions", -1)),
			int(last.get("grounded_consumptions", -1)),
			int(last.get("grounded_explorations", -1)),
			float(last.get("hunger", -1.0)),
		]
	)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
