extends SceneTree

## Presentation-only check of the food bush projection: quantity and regrowth
## progress from World select what is visible; no timer or gameplay state here.

const FRUIT_VISUAL := preload("res://tools/living_simulation/living_simulation_fruit_visual.gd")

var _failures: Array[String] = []


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var near = _bush(3)
	var far = _bush(8)
	# The variant is authored content, independent of how many units the bush holds.
	far.project_variant(&"large_crimson")
	var roomy = _bush(8)
	_check_ripe_material(roomy, "e79739", "a large capacity alone does not change the fruit variant")
	_check_radius(roomy, 0.11, "a large capacity alone does not change the fruit size")
	_check_visible(near, 0, 0.1, 0, 0, "near empty bush shows no fruit before the first bud threshold")
	_check_visible(near, 0, 0.5, 0, 2, "near unripe bush shows two green buds")
	_check_green_growth(near, 0, 0.5, "the next bud grows with progress while the others stay small")
	_check_visible(near, 2, 0.3, 2, 1, "near partly regrown bush shows ripe fruit plus the next bud")
	_check_visible(near, 3, 0.0, 3, 0, "full near bush shows exactly capacity ripe fruit and no buds")
	_check_ripe_material(near, "e79739", "near ripe fruit keeps the orange colour")
	_check_radius(near, 0.11, "near ripe fruit radius")
	_check_visible(far, 0, 0.5, 0, 3, "far unripe bush shows up to three green buds")
	_check_visible(far, 8, 0.0, 8, 0, "full far bush shows every ripe fruit and no buds")
	_check_ripe_material(far, "b8433a", "far ripe fruit is crimson")
	_check_radius(far, 0.14, "far ripe fruit radius")
	_check_contact(near)
	_check_stateless(near)
	_finish()


func _bush(capacity: int):
	var bush = FRUIT_VISUAL.new()
	bush.capacity = capacity
	root.add_child(bush)
	return bush


func _fruits(bush) -> Array:
	return bush.get("_fruits")


func _visible_fruits(bush) -> Array:
	var result: Array = []
	for fruit in _fruits(bush):
		if fruit.visible:
			result.append(fruit)
	return result


func _is_green(fruit) -> bool:
	return fruit.material_override != null and fruit.material_override.albedo_color.is_equal_approx(Color.html("b5cc4a"))


func _check_visible(bush, quantity: int, progress: float, ripe: int, green: int, message: String) -> void:
	bush.project_quantity(quantity, progress)
	var visible: Array = _visible_fruits(bush)
	var green_count := 0
	for fruit in visible:
		if _is_green(fruit):
			green_count += 1
	_expect(visible.size() == ripe + green, "%s (visible %d)" % [message, visible.size()])
	_expect(green_count == green, "%s: green buds %d, expected %d" % [message, green_count, green])


func _check_green_growth(bush, quantity: int, progress: float, message: String) -> void:
	bush.project_quantity(quantity, progress)
	var fruits := _fruits(bush)
	var grown: float = fruits[quantity].scale.x
	var small: float = fruits[quantity + 1].scale.x
	_expect(grown > small, "%s: grown %.3f vs small %.3f" % [message, grown, small])
	_expect(is_equal_approx(grown, 0.45 + 0.30 * progress), "%s: growing bud scale follows progress" % message)
	_expect(is_equal_approx(small, 0.45), "%s: other buds keep 0.45 scale" % message)


func _check_ripe_material(bush, hex: String, message: String) -> void:
	bush.project_quantity(bush.capacity, 0.0)
	var first = _visible_fruits(bush)[0]
	_expect(first.material_override.albedo_color.is_equal_approx(Color.html(hex)) or _colour_in_pair(first, hex), message)


func _colour_in_pair(fruit, hex: String) -> bool:
	# Near and far bushes alternate between two shades; accept the pair's first member.
	var pair := {"e79739": "d77b30", "b8433a": "9e3038"}
	var colour: Color = fruit.material_override.albedo_color
	return colour.is_equal_approx(Color.html(hex)) or colour.is_equal_approx(Color.html(pair.get(hex, hex)))


func _check_radius(bush, radius: float, message: String) -> void:
	var sphere = _fruits(bush)[0].mesh
	_expect(is_equal_approx(float(sphere.radius), radius), "%s: %.3f" % [message, float(sphere.radius)])


func _check_contact(bush) -> void:
	bush.project_quantity(2, 0.0)
	_expect(bush.contact_fruit(0, Vector3.ZERO) == null, "no fruit can be reserved from an empty stock")
	var reserved = bush.contact_fruit(2, Vector3.ZERO)
	_expect(reserved != null and not _is_green(reserved), "contact reserves a ripe fruit")


func _check_stateless(bush) -> void:
	bush.project_quantity(1, 0.6)
	var first: int = _visible_fruits(bush).size()
	bush.project_quantity(5, 0.1)
	bush.project_quantity(1, 0.6)
	_expect(_visible_fruits(bush).size() == first, "projection depends only on its inputs")


func _expect(ok: bool, message: String) -> void:
	if not ok:
		_failures.append(message)


func _finish() -> void:
	if _failures.is_empty():
		print("PASS living_simulation_regrowth_visual_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL living_simulation_regrowth_visual_test: %d failure(s)" % _failures.size())
	quit(1)
