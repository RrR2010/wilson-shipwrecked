class_name LivingSimulationWorldProjection
extends Node

## Presentation-only projection for the primitive living-island diorama.
## All inputs come from observation_snapshot(); mesh visibility, poses, lighting and
## communication bubbles never feed back into navigation or semantic authority.

const MOTION_ARRIVED := 2
const GRAB_FRUIT_SECONDS := 1.42
const GRAB_SPYGLASS_SECONDS := 1.04
const RigDriver = preload("res://tools/living_simulation/living_simulation_wilson_rig.gd")
const ShelterVisual = preload("res://tools/living_simulation/living_simulation_shelter_visual.gd")
const SpyglassVisual = preload("res://tools/living_simulation/living_simulation_spyglass_visual.gd")
const WreckVisual = preload("res://tools/living_simulation/living_simulation_wreck_visual.gd")
const GeraldVisual = preload("res://tools/living_simulation/living_simulation_gerald_visual.gd")
const BedVisual = preload("res://tools/living_simulation/living_simulation_bed_visual.gd")
const ConstructionVisual = preload("res://tools/living_simulation/living_simulation_construction_visual.gd")
const ChestVisual = preload("res://tools/living_simulation/living_simulation_chest_visual.gd")

const DebugLabels = preload("res://tools/living_simulation/living_simulation_debug_labels.gd")
const Atmosphere = preload("res://tools/living_simulation/living_simulation_atmosphere.gd")
const IslandArt = preload("res://tools/living_simulation/living_simulation_island_visual.gd")

var _simulation
var _render_life := false
var _atmosphere: Atmosphere
var _island_art: IslandArt
var _gerald_art: Node3D
var _build_art: Node3D
var _work_contact: Marker3D
var _rest_pose: Marker3D
var _shelter_anchor: Node3D
var _wilson_visual: Node3D
var _wilson_rig: Node3D
var _wilson_bubble: Label3D
var _gerald_bubble: Label3D
var _spatial_debug_labels: Dictionary = {}
var _shelter_visual: Node3D
var _chest_visual: Node3D
var _spyglass_visual: Node3D
var _diagnostics_visible := true
var _meal_id: StringName = &""
var _meal_source: MeshInstance3D
var _meal_prop: MeshInstance3D
var _meal_initial_quantity := 0
var _meal_consumed := false
var _gesture: StringName = &""


func _ready() -> void:
	_simulation = get_parent()
	_render_life = DisplayServer.get_name() != "headless"
	_atmosphere = _simulation.get_node("DioramaAtmosphere")
	_island_art = _simulation.get_node("IslandArt")
	_island_art.mount_life(_simulation.get_node("Palm"), _simulation.get_node("RockCluster"))
	_island_art.set_roof_bounds(Vector2(Atmosphere.ROOF_WEST, Atmosphere.ROOF_BACK),
		Vector2(Atmosphere.ROOF_EAST, Atmosphere.ROOF_FRONT))
	_atmosphere.mount(_simulation.get_node("WorldEnvironment"), _simulation.get_node("DirectionalLight3D"))
	_wilson_visual = _simulation.get_node_or_null("Wilson/VisualRoot") as Node3D
	var wilson := _simulation.get_node_or_null("Wilson") as CharacterBody3D
	if _wilson_visual != null and wilson != null:
		var driver := RigDriver.new()
		if driver.mount(_wilson_visual, wilson):
			driver.name = "WilsonRigDriver"
			add_child(driver)
			_wilson_rig = driver
		else:
			driver.free()
	_wilson_bubble = _simulation.get_node_or_null("Wilson/ThoughtBubble") as Label3D
	_gerald_bubble = _simulation.get_node_or_null("Gerald/StateBubble") as Label3D
	_shelter_visual = ShelterVisual.new()
	_shelter_visual.name = "ShelterArt"
	_shelter_anchor = _simulation.get_node("Shelter")
	_shelter_anchor.add_child(_shelter_visual)
	_work_contact = _shelter_anchor.get_node_or_null("WorkContact") as Marker3D
	_rest_pose = _simulation.get_node_or_null("RestSpot/PoseCenter") as Marker3D
	if _work_contact != null:
		_build_art = ConstructionVisual.new()
		_build_art.name = "ConstructionArt"
		_shelter_anchor.add_child(_build_art)
		_build_art.mount(_work_contact)
	_gerald_art = GeraldVisual.new()
	_gerald_art.name = "GeraldArt"
	_simulation.get_node("Gerald").add_child(_gerald_art)
	var bed_art := BedVisual.new()
	bed_art.name = "BedArt"
	_simulation.get_node("RestSpot").add_child(bed_art)

	var wreck_art := WreckVisual.new()
	wreck_art.name = "WreckArt"
	_simulation.get_node("CuriositySpot").add_child(wreck_art)

	# Keep visible props honest: the campfire has no authored affordance yet, so it
	# should not read like an interactable object in this calibration scene.
	var campfire = _simulation.get_node_or_null("Campfire")
	if campfire != null:
		campfire.visible = false

	# The in-world bubble is the primary player-facing communication layer. Make it
	# readable at the default camera scale rather than relying on the debug overlay.
	if _wilson_bubble != null:
		_wilson_bubble.font_size = 48
		_wilson_bubble.outline_size = 12
		_wilson_bubble.position.y = 2.65
	if _gerald_bubble != null:
		_gerald_bubble.font_size = 34
		_gerald_bubble.outline_size = 9


func _process(delta: float) -> void:
	if _simulation == null or not _simulation.has_method("observation_snapshot"):
		return
	var snapshot: Dictionary = _simulation.observation_snapshot()
	if _atmosphere.is_inside_tree():
		_atmosphere.project(snapshot, delta, _shelter_anchor.global_position, _simulation.SHELTER_REQUIRED_CONTRIBUTIONS)
		var has_roof: bool = int(snapshot.get("project_contributions", 0)) >= _simulation.SHELTER_REQUIRED_CONTRIBUTIONS
		var visual_delta := delta / maxf(1.0, Engine.time_scale)
		var rain := _atmosphere.rain_strength()
		_island_art.project_surface(rain, visual_delta, _shelter_anchor.global_position, has_roof)
		if _render_life:
			_island_art.project_life(rain, visual_delta)
	_project_shelter(int(snapshot.get("project_contributions", 0)))
	_project_chest(bool(snapshot.get("chest_open", false)), delta)
	_mount_spyglass()
	_project_action(snapshot, delta)
	if _build_art != null:
		var working := _gesture == &"build"
		var mallet: Transform3D = _wilson_rig.mallet_pose() if working else Transform3D.IDENTITY
		_build_art.project(mallet, working, int(snapshot.get("project_contributions", 0)),
			_simulation.SHELTER_REQUIRED_CONTRIBUTIONS, delta)
	_project_exposed_food("FoodPatch", int(snapshot.get("near_food_quantity", 0)), float(snapshot.get("near_food_regrowth_progress", 0.0)))
	_project_exposed_food("FoodPatchFar", int(snapshot.get("far_food_quantity", 0)), float(snapshot.get("far_food_regrowth_progress", 0.0)), StringName(snapshot.get("far_food_visual_variant", &"")))
	_project_wilson(snapshot)
	_project_chest_parcel(snapshot)
	_project_spyglass(bool(snapshot.get("spyglass_held", false)), bool(snapshot.get("chest_item_held", false)))
	_project_gerald(snapshot, delta)
	if _spatial_debug_labels.is_empty():
		_project_spatial_diagnostics()
		_project_wilson_diagnostics()
		set_diagnostics_visible(_diagnostics_visible)


func set_diagnostics_visible(show: bool) -> void:
	_diagnostics_visible = show
	for key in _spatial_debug_labels:
		var label: Label3D = _spatial_debug_labels[key]
		label.visible = show and (key != "SpyglassLocation" or not bool(_simulation.observation_snapshot().get("spyglass_held", false)))


func _mount_spyglass() -> void:
	if _spyglass_visual == null:
		var wreck := _simulation.get_node_or_null("CuriositySpot") as Node3D
		var pickup_marker := _simulation.get_node_or_null("SpyglassLocation") as Node3D
		if wreck == null or pickup_marker == null or _wilson_visual == null:
			return
		_spyglass_visual = SpyglassVisual.new()
		add_child(_spyglass_visual)
		_spyglass_visual.mount(wreck, pickup_marker, _wilson_visual)


func _project_spyglass(is_held: bool, parcel_held := false) -> void:
	if _spyglass_visual == null:
		return
	if _wilson_rig != null and _wilson_rig.has_grip():
		if _gesture == &"sleep" and _rest_pose != null:
			# Still owned by Wilson; keep the visible tool next to his bed
			# instead of letting it follow the tucked sleeping hand.
			var cot_side := _rest_pose.get_parent() as Node3D
			_spyglass_visual.project_grip(Transform3D(cot_side.global_basis,
				cot_side.to_global(Vector3(0.39, 0.43, 0.30))))
		elif _gesture == &"spyglass":
			_spyglass_visual.project_scope_pose(_wilson_rig.scope_pose())
		elif parcel_held or _gesture in [&"eat", &"build", &"scan", &"chest_open", &"chest_transfer"]:
			_spyglass_visual.project_stowed(_wilson_rig.belt_position(), _wilson_visual.global_basis)
		else:
			_spyglass_visual.project_grip(_wilson_rig.spyglass_grip())
	_spyglass_visual.project_possession(is_held, _gesture == &"pickup")
	# When carried, don't leave a diagnostic label at the empty pickup location.
	if _spatial_debug_labels.has("SpyglassLocation"):
		_spatial_debug_labels["SpyglassLocation"].visible = _diagnostics_visible and not is_held


func _project_action(snapshot: Dictionary, delta: float) -> void:
	if _wilson_rig == null:
		return
	var action: Dictionary = snapshot.get("active_action", {})
	var target = _simulation.get_node_or_null(NodePath(action.target_node)) if not action.is_empty() and action.target_node != "" else null
	_gesture = &""
	if target != null:
		match action.kind:
			&"consume_food":
				if target.has_method("contact_fruit") and _wilson_rig.has_grip():
					var stock := int(snapshot.get("near_food_quantity" if action.target_node == "FoodPatch" else "far_food_quantity", 0))
					if _project_meal(action, target, stock, delta):
						_gesture = &"eat"
			&"pick_up_tool":
				if _spyglass_visual != null and _wilson_rig.project_gesture(action, &"pickup_waist", _spyglass_visual.home_position(), delta, GRAB_SPYGLASS_SECONDS, 2.25, true):
					_gesture = &"pickup"
			&"contribute_shelter":
				if _work_contact != null and _wilson_rig.project_construction(action, _work_contact.global_position, delta):
					_gesture = &"build"
			&"rest":
				if _rest_pose != null and _wilson_rig.project_rest(action, _rest_pose, delta):
					_gesture = &"sleep"
			&"use_spyglass":
				var focus := target.get_node_or_null("SightFocus") as Marker3D
				if _spyglass_visual != null and focus != null and bool(snapshot.get("spyglass_held", false)) \
						and _wilson_rig.project_spyglass_scan(action, focus.global_position, _spyglass_visual.grip_offset(),
						_spyglass_visual.eyepiece_offset(), delta):
					_gesture = &"spyglass"
			&"inspect_chest", &"withdraw_chest_item", &"deposit_chest_item":
				if _chest_visual != null and _wilson_rig.project_chest_gesture(action, _chest_visual, delta):
					_gesture = &"chest_open" if action.kind == &"inspect_chest" else &"chest_transfer"
			&"inspect_curiosity":
				if _wilson_rig.project_gesture(action, &"scan", target.global_position, delta):
					_gesture = &"scan"
	if _gesture != &"eat":
		_clear_meal()
	if _gesture == &"":
		_wilson_rig.advance_pose(delta)


func _project_meal(action: Dictionary, patch: Node3D, stock: int, delta: float) -> bool:
	if _meal_id != action.id:
		_clear_meal()
		_meal_id = action.id
		_meal_initial_quantity = stock
		if not action.committed:
			_meal_source = patch.contact_fruit(stock, _wilson_visual.global_position)
	if _meal_source == null:
		return false
	if not _wilson_rig.project_gesture(action, &"forage_eat", _meal_source.global_position, delta, GRAB_FRUIT_SECONDS, 4.52, true):
		return false
	# A pose crossing alone cannot create fruit. Require the authoritative
	# stock change; the original mesh is hidden by project_quantity this frame.
	if action.committed and stock < _meal_initial_quantity:
		_meal_consumed = true
	var clip_time: float = _wilson_rig.gesture_time()
	if _meal_consumed and clip_time < 2.57:
		if _meal_prop == null:
			_meal_prop = MeshInstance3D.new()
			_meal_prop.name = "FruitInHand"
			_meal_prop.mesh = _meal_source.mesh
			_wilson_visual.add_child(_meal_prop)
		_meal_prop.global_position = _wilson_rig.fruit_grip_position(GRAB_FRUIT_SECONDS)
		_meal_prop.scale = _meal_source.scale * (1.0 - smoothstep(2.22, 2.57, clip_time))
	elif _meal_prop != null:
		_meal_prop.hide()
		_meal_prop.queue_free()
		_meal_prop = null
	return true


func _clear_meal() -> void:
	if _meal_prop != null:
		_meal_prop.hide()
		_meal_prop.queue_free()
	_meal_prop = null
	_meal_source = null
	_meal_id = &""
	_meal_consumed = false


func _project_chest(is_open: bool, delta: float) -> void:
	if _chest_visual == null:
		# The simulation owns and creates this marker during its bootstrap.
		var anchor := _simulation.get_node_or_null("OpaqueChestLocation") as Node3D
		if anchor == null:
			return
		_chest_visual = ChestVisual.new()
		_chest_visual.name = "SalvageChestVisual"
		anchor.add_child(_chest_visual)
	_chest_visual.project_open_state(is_open, delta)


func _project_chest_parcel(snapshot: Dictionary) -> void:
	if _chest_visual == null or _wilson_visual == null:
		return
	var carry := Transform3D(_wilson_visual.global_basis.orthonormalized(),
		_wilson_visual.to_global(Vector3(-0.43, 0.69, 0.30)))
	if _wilson_rig != null and _wilson_rig.has_grip():
		if _gesture == &"chest_transfer" or _gesture == &"":
			carry = _wilson_rig.ration_hand_pose()
		else:
			var hip: Vector3 = _wilson_rig.belt_position()
			carry.origin = hip - _wilson_visual.global_basis.x.normalized() * 0.62
	_chest_visual.project_parcel(bool(snapshot.get("chest_item_inside", false)),
		bool(snapshot.get("chest_item_held", false)), carry)


## Visual only: the fruit props reflect World quantity but never grant perception.
## Wilson learns through passive spatial evidence, not this mesh projection.
func _project_exposed_food(patch_name: String, quantity: int, progress: float, variant: StringName = &"") -> void:
	var patch = _simulation.get_node_or_null(patch_name)
	if patch != null:
		patch.project_variant(variant)
		patch.project_quantity(quantity, clampf(progress, 0.0, 0.999999) if progress >= 0.0 else 0.0)


func _project_shelter(contributions: int) -> void:
	_shelter_visual.project_contributions(contributions)


func _project_wilson(snapshot: Dictionary) -> void:
	var intention := String(snapshot.get("intention_key", ""))
	var raining := String(snapshot.get("weather", &"")) == "rain"
	var arrived := int(snapshot.get("motion_status", -1)) == MOTION_ARRIVED
	if _wilson_bubble != null:
		_wilson_bubble.position = Vector3(0.0, 2.65, 0.0)
		match intention:
			"SemanticIntentionId:seek_food":
				_wilson_bubble.text = "🌧  🍖" if raining else "🍖"
			"SemanticIntentionId:seek_rest":
				_wilson_bubble.text = "💤"
			"SemanticIntentionId:seek_stimulation":
				_wilson_bubble.text = "🔎"
			"SemanticIntentionId:continue_shelter_project":
				_wilson_bubble.text = "🔨"
			"SemanticIntentionId:seek_safer_cover":
				_wilson_bubble.text = "🌧 🏠"
			_:
				_wilson_bubble.text = "🌧 ?" if raining else ""

	if _wilson_bubble != null and snapshot.get("active_action", {}).get("kind", &"") == &"use_spyglass":
		_wilson_bubble.text = "🔭"

	if _wilson_rig != null:
		if _gesture == &"sleep" and _wilson_bubble != null:
			_wilson_bubble.text = "💤"
			_wilson_bubble.global_position = _wilson_rig.sleep_bubble_position()
		return
	if _wilson_visual == null:
		return
	_wilson_visual.position = Vector3.ZERO
	_wilson_visual.rotation_degrees = Vector3.ZERO
	_wilson_visual.scale = Vector3.ONE
	if snapshot.get("active_action", {}).get("kind", &"") == &"rest" and _rest_pose != null:
		var cot := _rest_pose.get_parent() as Node3D
		_wilson_visual.global_position = cot.to_global(Vector3(0.62, 0.58, 0.0))
		_wilson_visual.rotation_degrees.z = 90.0
		_wilson_visual.scale = Vector3(0.82, 0.92, 0.82)
	elif snapshot.get("active_action", {}).get("target_node", "") == "OpaqueChestLocation" and _chest_visual != null:
		var direction := _chest_visual.global_position - _wilson_visual.global_position
		var action: Dictionary = snapshot.active_action
		var progress := clampf(float(action.elapsed) / float(action.duration), 0.0, 1.0)
		_wilson_visual.rotation = Vector3(-sin(PI * progress) * 0.25, atan2(-direction.x, -direction.z), 0.0)
	elif intention.contains("continue_shelter_project") and arrived:
		_wilson_visual.rotation_degrees = Vector3(0.0, 0.0, 8.0)
	elif intention.contains("seek_stimulation") and arrived:
		_wilson_visual.scale = Vector3(1.0, 1.06, 1.0)


func _project_gerald(snapshot: Dictionary, delta: float) -> void:
	var mode := String(snapshot.get("gerald_mode", &""))
	if _gerald_art != null:
		_gerald_art.project_pose(mode, delta)
	if _gerald_bubble == null:
		return
	match mode:
		"roost":
			_gerald_bubble.text = "🐦"
		"beach":
			_gerald_bubble.text = "🐟"
		"camp":
			_gerald_bubble.text = "👀"
		"lookout":
			_gerald_bubble.text = "👀"
		_:
			_gerald_bubble.text = "🐦"


## Labels mark inspectable scene anchors, without exposing World or belief state.
func _project_spatial_diagnostics() -> void:
	for node_name in DebugLabels.TARGETS:
		if node_name == "Wilson":
			continue
		var anchor = _simulation.get_node_or_null(node_name) as Node3D
		if anchor == null:
			continue
		var label := Label3D.new()
		label.name = "DebugObjectLabel"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.fixed_size = true
		label.font_size = 14
		label.outline_size = 4
		label.pixel_size = 0.002
		label.position = Vector3(0, 1.55, 0)
		label.modulate = Color(0.94, 0.96, 1.0)
		label.text = DebugLabels.target(node_name)
		anchor.add_child(label)
		_spatial_debug_labels[node_name] = label

func _project_wilson_diagnostics() -> void:
	if not _simulation.has_method("debug_wilson_snapshot"):
		return
	var anchor = _simulation.get_node_or_null("Wilson") as Node3D
	if anchor == null:
		return
	if not _spatial_debug_labels.has("Wilson"):
		var label := Label3D.new()
		label.name = "DebugWilsonLabel"
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.fixed_size = true
		label.font_size = 14
		label.outline_size = 4
		label.pixel_size = 0.002
		label.position = Vector3(0, 2.55, 0)
		anchor.add_child(label)
		_spatial_debug_labels["Wilson"] = label
	var label: Label3D = _spatial_debug_labels["Wilson"]
	label.text = "Wilson"


func _compact_debug_text(value: String, limit: int) -> String:
	if value.length() <= limit:
		return value
	return value.substr(0, limit - 1) + "…"
