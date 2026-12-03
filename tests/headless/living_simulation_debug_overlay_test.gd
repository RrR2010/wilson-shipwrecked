extends SceneTree

const SCENE := preload("res://tools/living_simulation/living_simulation.tscn")
const Overlay = preload("res://tools/living_simulation/living_simulation_calibration_overlay.gd")
const Labels = preload("res://tools/living_simulation/living_simulation_debug_labels.gd")
const Motion = preload("res://src/application/simulation/motion_port.gd")


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var scene := SCENE.instantiate()
	root.add_child(scene)
	var overlay := scene.get_node("CalibrationOverlay") as Overlay
	overlay.set_speed_multiplier(4.0)
	var decision: Dictionary = {}
	for frame in 360:
		await process_frame
		decision = scene.debug_decision_snapshot()
		if not decision.is_empty():
			break
	if not scene.is_live() or decision.is_empty() or not decision.has("source") or not decision.has("score"):
		_fail("The real diorama must expose a decision matching the committed intent")
		return
	overlay.set_speed_multiplier(0.0)
	var snapshot: Dictionary = scene.observation_snapshot()
	var labels := scene.find_children("DebugObjectLabel", "Label3D", true, false)
	if labels.is_empty() or labels.any(func(label): return label.visible):
		_fail("The default summary must not add object labels in the scene")
		return

	var view := snapshot.duplicate(true)
	view["intention_key"] = "semantic_intention:seek_food"
	view["intention_target_node"] = "FoodPatchFar"
	view["motion_status"] = Motion.MotionStatus.MOVING
	var recorded := {"source":"drive_backed_belief", "drive":"hunger", "drive_value":0.61}
	overlay._render_now(view, {}, recorded)
	if overlay._action_title.text != "Indo até: Arbusto distante" or not overlay._reason_label.text.contains("61% na decisão"):
		_fail("The summary must separate a movement from a reason recorded at selection time")
		return
	var action := {"kind": &"consume_food", "elapsed": 0.4, "duration": 2.0, "commit_fraction": 0.6, "committed": false}
	overlay._render_now(view, action, {})
	if overlay._action_title.text != "Comendo" or not overlay._phase_label.text.contains("Efeito previsto") 			or not overlay._reason_label.text.contains("Sem motivo registrado"):
		_fail("The UI must not claim a cause when none was recorded, or confuse route and action")
		return
	action["elapsed"] = 1.2
	action["committed"] = true
	overlay._render_now(view, action, recorded)
	if not overlay._phase_label.text.contains("Efeito aplicado") or not is_equal_approx(overlay._phase_meter.value, 0.6):
		_fail("The applied state and meter must follow the semantic checkpoint")
		return

	var f4 := InputEventKey.new()
	f4.keycode = KEY_F4
	f4.pressed = true
	overlay._input(f4)
	if overlay._pane != Overlay.Pane.INSPECT or not overlay._pages[Overlay.Pane.INSPECT].visible 			or not labels.any(func(label): return label.visible):
		_fail("Inspection must open with object labels and only one page visible")
		return
	overlay._inspector_picker.select(overlay._inspector_keys.find("OpaqueChestLocation") + 2)
	view["chest_contents_known"] = false
	view["chest_open"] = false
	overlay._render_inspector(view)
	if not overlay._object_world.text.contains("fechado") or not overlay._object_belief.text.contains("não conhece o conteúdo"):
		_fail("Chest inspection must distinguish simulation facts from Wilson's knowledge")
		return
	overlay._input(f4)
	if overlay._pane != Overlay.Pane.TRACE or labels.any(func(label): return label.visible):
		_fail("The trace must not clutter the scene with object labels")
		return
	var f3 := InputEventKey.new()
	f3.keycode = KEY_F3
	f3.pressed = true
	overlay._input(f3)
	if overlay.visible:
		_fail("F3 must leave an unobstructed scene")
		return
	overlay._input(f3)
	if not overlay.visible or overlay._pane != Overlay.Pane.TRACE:
		_fail("F3 must restore the page the user left open")
		return
	if int(scene.observation_snapshot()["semantic_step"]) != int(snapshot["semantic_step"]):
		_fail("Debug pages and reads must not step a paused simulation")
		return
	if Labels.intent("semantic_intention:collect_spyglass") != "Recolher a luneta":
		_fail("Known intent IDs must have reader-friendly names")
		return
	overlay.set_speed_multiplier(1.0)
	print("PASS living_simulation_debug_overlay_test")
	quit(0)


func _fail(reason: String) -> void:
	push_error(reason)
	quit(1)
