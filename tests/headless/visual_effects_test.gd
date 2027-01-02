extends SceneTree

## The effects without a renderer: the spring is dressed and dries with the thing, a
## fall raises dust once, the fire goes out, and the particle budget holds.

const Effects = preload("res://src/infrastructure/presentation/effects/diorama_effects.gd")
const Fire = preload("res://src/infrastructure/presentation/effects/fire.tscn")
const Things = preload("res://src/infrastructure/presentation/diorama/diorama_things.gd")
const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	_spring_dries_with_its_thing()
	_a_fall_lands_once()
	_what_falls_on_him_hits_his_head()
	_fire_goes_out_and_budget_holds()
	for failure in _failures:
		push_error(failure)
	print("PASS visual_effects_test" if _failures.is_empty() else "FAIL visual_effects_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _spring_dries_with_its_thing() -> void:
	var effects := Effects.new()
	var thing := Node3D.new()
	effects.dress(thing, "spring", 1.9)
	effects.dress(thing, "no_such_kind", 1.0)
	_expect(thing.get_child_count() == 1, "only the spring is dressed")
	Look.show_quantity(thing, 0)
	_expect(not thing.get_child(0).visible, "an empty spring shows no water")
	Look.show_quantity(thing, 5)
	_expect(thing.get_child(0).visible, "and a full one does")
	thing.free()
	effects.free()


func _a_fall_lands_once() -> void:
	var things := Things.new()
	things._plan = preload("res://src/infrastructure/spatial/ground_plan.gd").new()
	var landings: Array[float] = []
	things.landed.connect(func(_at: Vector3, size: float): landings.append(size))
	var held := {"node": Node3D.new(), "from": Vector2(1, 0), "facing": 0.0}
	for share in [0.0, 0.2, 0.3, 0.4, 0.7, 1.0]:
		things._unfold(held, {"from": Vector2.ZERO, "share": share, "seconds": 2.0}, 0.0)
	_expect(landings.size() == 1 and landings[0] == 1.0, "one landing per fall: %s" % [landings])
	held.node.free()
	things.free()


func _what_falls_on_him_hits_his_head() -> void:
	var things := Things.new()
	things._plan = preload("res://src/infrastructure/spatial/ground_plan.gd").new()
	var head := Node3D.new()
	root.add_child(head)
	head.position = Vector3(0.3, 1.6, 0.2)
	things._head = head
	var landings: Array[float] = []
	things.landed.connect(func(at: Vector3, _size: float): landings.append(at.y))
	var held := {"node": Node3D.new(), "from": Vector2(1.1, 0.2), "facing": 0.0}
	var fall := {"from": Vector2.ZERO, "share": 0.0, "seconds": 2.0, "on_him": true}
	var heights := {}
	for share in [0.0, 0.2, Things.FALLING, 0.5, 0.8, 1.0]:
		fall.share = share
		things._unfold(held, fall, 0.0)
		heights[share] = held.node.position
	_expect(heights[Things.FALLING].distance_to(head.position) < 0.01, "it meets his head: %s" % heights[Things.FALLING])
	_expect(heights[1.0].distance_to(Vector3(1.1, 0, 0.2)) < 0.01, "and ends where it lies: %s" % heights[1.0])
	_expect(landings.size() == 1 and absf(landings[0]) < 0.01, "dust only once, on the ground: %s" % [landings])
	held.node.free()
	head.free()
	things.free()


func _fire_goes_out_and_budget_holds() -> void:
	var fire := Fire.instantiate()
	var effects := Effects.new()
	root.add_child(fire)
	root.add_child(effects)
	var total := 0
	for node in fire.find_children("*", "CPUParticles3D", true, false) + effects.find_children("*", "CPUParticles3D", true, false):
		total += node.amount
	_expect(total <= 700, "no more particles than the old rain alone: %d" % total)
	fire.set_lit(false)
	_expect(fire.find_children("*", "CPUParticles3D", true, false).all(func(node): return not node.emitting), "the fire goes out")
	effects.weather(true, 1.0, Vector3.ZERO, 1.0)
	_expect(effects.rain.get_child(0).emitting, "it rains when told")
	fire.free()
	effects.free()


func _expect(condition: bool, message: String) -> void:
	if not condition:
		_failures.append(message)
