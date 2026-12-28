extends SceneTree

## Motions without a skeleton, without a renderer: a gait fades the idle joints into the
## walking ones, a flyer leaves the ground and comes back, a leaf falls swinging and
## lands flat, a floating thing rides the sea, and the wind reaches every paint.

const Things = preload("res://src/infrastructure/presentation/diorama/diorama_things.gd")
const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const Rig = preload("res://src/infrastructure/presentation/diorama/diorama_rig.gd")
const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const DATA := {"colours": {}, "perches": [], "kinds": {
	"flyer": {"rig": true, "models": ["res://assets/models/drafts/animals/gull.glb"],
		"flight": {"lift": 1.0, "open": ["PART_WING_OPEN_L"], "folded": ["PART_WING_L"]}},
	"leaf": {"flutter": true, "models": ["res://assets/models/drafts/coconut/palm_frond_a.glb"]},
	"cork": {"floats": true, "models": ["res://assets/models/drafts/coconut/green_coconut_a.glb"]}}}

var _failures: Array[String] = []


class Flat:
	func height_at(_point: Vector2) -> float:
		return 0.0


func _initialize() -> void:
	await process_frame
	_gait_fades_between_the_two_lists()
	_things_fly_flutter_and_float()
	for failure in _failures:
		push_error(failure)
	print("PASS skeletonless_motion_test" if _failures.is_empty() else "FAIL skeletonless_motion_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _gait_fades_between_the_two_lists() -> void:
	var node := Node3D.new()
	var joints := {"leg": {"node": node, "rest": Basis.IDENTITY, "extras": {}}}
	var moving := [{"nodes": ["leg"], "move": "wave", "deg": 0.0, "base": 40.0, "every": 1.0, "axis": "x"}]
	Rig.pose(joints, [], 0.2, moving, 0.0)
	_expect(node.basis.is_equal_approx(Basis.IDENTITY), "at rest the walking moves do nothing")
	Rig.pose(joints, [], 0.2, moving, 0.5)
	_expect(is_equal_approx(rad_to_deg(node.basis.get_euler().x), 20.0), "half way into the stride")
	node.free()


func _things_fly_flutter_and_float() -> void:
	var things := Things.new()
	things.build(Look.new(DATA, null), Flat.new(), [Node3D.new(), Node3D.new()] as Array[Node3D])
	things.surface = func(point: Vector2) -> String: return "sea" if point.x > 5.0 else "sand"
	root.add_child(things)
	var view := func(at: float, falling: float) -> Dictionary:
		return {"doing": {}, "happenings": {"leaf": {"from": Vector2.ZERO, "share": falling, "seconds": 3.0}} if falling < 1.0 else {},
			"things": {"flyer": _thing("flyer", Vector2(at, 0)), "leaf": _thing("leaf", Vector2(1, 0)), "cork": _thing("cork", Vector2(9, 0))}}
	things.show_view(view.call(0.0, 0.3), view.call(1.0, 0.5))
	things.show_between(0.0, 1.0)
	var flyer: Node3D = things.node_of("flyer")
	var joints: Dictionary = flyer.get_meta("joints")
	_expect(is_equal_approx(flyer.position.y, 1.0), "on its way it is up")
	_expect(joints["PART_WING_OPEN_L"].node.visible and not joints["PART_WING_L"].node.visible, "with the open wings")
	_expect(things.node_of("leaf").position.y > 1.0, "the leaf is still in the air")
	_expect(things.node_of("cork").position.y < 0.0, "the cork sits in the sea")
	things.show_view(view.call(1.0, 1.0), view.call(1.0, 1.0))
	things.show_between(0.0, 1.0)
	_expect(is_zero_approx(flyer.position.y) and joints["PART_WING_L"].node.visible, "stopped, it is down and folded")
	_expect(things.node_of("leaf").rotation.is_equal_approx(Vector3(0, things.facing_of("leaf"), 0)), "the leaf lies flat")
	things.free()


func _thing(kind: String, at: Vector2) -> Dictionary:
	return {"kind": kind, "at": at, "quantity": null, "shows": RunView.GROUND, "host": ""}


func _expect(held: bool, what: String) -> void:
	if not held:
		_failures.append(what)
