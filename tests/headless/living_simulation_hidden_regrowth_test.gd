extends SceneTree

## Scene-level belief check: regrowth that happens while the near patch is out of
## Wilson's view must leave his quantity belief unchanged, and the belief must be
## updated once he perceives the regrown patch again.

const SCENE_PATH := "res://tools/living_simulation/living_simulation.tscn"
const MAX_BOOT_FRAMES := 180
const MAX_OBSERVATION_FRAMES := 9000
const HIDDEN_DISTANCE := 5.0
const SEEN_DISTANCE := 3.0
const REQUIRED_HIDDEN_FRAMES := 3

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var packed: PackedScene = load(SCENE_PATH)
	if packed == null:
		_failures.append("Living simulation scene failed to load")
		_finish(null)
		return
	var scene = packed.instantiate()
	root.add_child(scene)

	var live := false
	for _frame in range(MAX_BOOT_FRAMES):
		if scene.boot_error() != "":
			_failures.append("Bootstrap failed: %s" % scene.boot_error())
			break
		if scene.is_live():
			live = true
			break
		await physics_frame
	if not live:
		if _failures.is_empty():
			_failures.append("Scene did not become live")
		_finish(scene)
		return

	var overlay = scene.get_node("CalibrationOverlay")
	if not overlay.set_speed_multiplier(16.0):
		_failures.append("16x calibration speed rejected")
		_finish(scene)
		return

	var patch = scene.get_node("FoodPatch")
	var hidden_regrowth_frames := 0
	var seen_after_regrowth := false
	var prev: Dictionary = scene.observation_snapshot()
	var prev_hidden := _distance(prev, patch) > HIDDEN_DISTANCE
	for _frame in range(MAX_OBSERVATION_FRAMES):
		await physics_frame
		var now: Dictionary = scene.observation_snapshot()
		var regrew := int(now.get("food_regrown_units", 0)) > int(prev.get("food_regrown_units", 0))
		var now_hidden := _distance(now, patch) > HIDDEN_DISTANCE
		var now_seen := _distance(now, patch) < SEEN_DISTANCE
		if regrew and prev_hidden and now_hidden and float(now.get("observed_food_empty_confidence", 0.0)) > 0.5:
			hidden_regrowth_frames += 1
			if not is_equal_approx(float(now["observed_food_empty_confidence"]), float(prev["observed_food_empty_confidence"])):
				_failures.append("Hidden regrowth changed Wilson's empty-patch belief")
				break
		if hidden_regrowth_frames >= REQUIRED_HIDDEN_FRAMES and now_seen and int(now.get("near_food_quantity", 0)) >= 1:
			if float(now.get("observed_near_food_quantity_confidence", 0.0)) > 0.0:
				seen_after_regrowth = true
				break
		prev = now
		prev_hidden = now_hidden

	if hidden_regrowth_frames < REQUIRED_HIDDEN_FRAMES:
		_failures.append("Never observed regrowth while Wilson was away with an empty-patch belief (%d frames)" % hidden_regrowth_frames)
	elif not seen_after_regrowth and _failures.is_empty():
		_failures.append("Wilson's quantity belief did not update after perceiving the regrown patch")
	_finish(scene)


func _distance(snapshot: Dictionary, patch: Node3D) -> float:
	var position: Vector3 = snapshot.get("wilson_position", Vector3.ZERO)
	var flat := Vector3(position.x - patch.global_position.x, 0.0, position.z - patch.global_position.z)
	return flat.length()


func _finish(scene) -> void:
	Engine.time_scale = 1.0
	if scene != null and is_instance_valid(scene):
		scene.queue_free()
		await process_frame
	if _failures.is_empty():
		print("PASS living_simulation_hidden_regrowth_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL living_simulation_hidden_regrowth_test: %d failure(s)" % _failures.size())
	quit(1)
