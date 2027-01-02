extends SceneTree

## The parts that work: each of the four things moves its joint when driven, returns when
## let be, and a sling lowers its seat.

const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const Working = preload("res://src/infrastructure/presentation/diorama/diorama_working.gd")

## kind -> [joint that must move, act, pose, in hand, walking, raining]
const CASES := {
	"suitcase_luggage": ["SOCKET_LID", "look_into", &"lean_in", false, false, false],
	"umbrella_found": ["SOCKET_RIB_01", "", &"stand", true, false, true],
	"bucket": ["SOCKET_HANDLE", "", &"stand", true, true, false],
	"hammock": ["SOCKET_BED", "sleep", &"lie", false, false, false],
}

var _failures: Array[String] = []


func _initialize() -> void:
	var look := Look.new(JSON.parse_string(FileAccess.get_file_as_string("res://content/diorama_look.json")), null)
	for kind in CASES:
		_check(look, kind, CASES[kind])
	for failure in _failures:
		push_error(failure)
	print("PASS working_parts_test" if _failures.is_empty() else "FAIL working_parts_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _check(look, kind: String, case: Array) -> void:
	var node: Node3D = look.build(kind, 0)
	root.add_child(node)
	var joints: Dictionary = node.get_meta("joints", {})
	_expect(joints.has(case[0]), "%s keeps the joint %s" % [kind, case[0]])
	if not joints.has(case[0]):
		return
	var works = Working.new(joints, node)
	var moved: Node3D = joints[case[0]].node
	var still: Transform3D = moved.transform
	var furthest := 0.0
	for _i in 120:
		works.drive(true, case[1], case[2], case[3], case[4], case[5], false)
		works.advance(1.0 / 60.0)
		furthest = maxf(furthest, _apart(moved.transform, still))
	_expect(furthest > 0.05, "%s moves %s" % [kind, case[0]])
	if kind == "hammock":
		var drop: float = works.seat_drop((look.seat(kind, 0) as Vector3).y)
		_expect(drop > 0.08 and drop < 0.2, "the seat goes down with the sling (%.3f)" % drop)
	for _i in 600:
		works.drive(false, "", &"stand", false, false, false, false)
		works.advance(1.0 / 60.0)
	_expect(_apart(moved.transform, still) < 0.02, "%s comes to rest again" % kind)
	Look.show_quantity(node, 0)
	if kind == "bucket":
		_expect(not joints["PART_FILL_WATER"].node.visible, "an empty bucket shows no water")
	node.free()


func _apart(a: Transform3D, b: Transform3D) -> float:
	return a.basis.x.distance_to(b.basis.x) + a.basis.y.distance_to(b.basis.y) + a.basis.z.distance_to(b.basis.z)


func _expect(truth: bool, what: String) -> void:
	if not truth:
		_failures.append(what)
