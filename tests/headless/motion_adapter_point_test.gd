extends SceneTree

## The scene motion adapter tells where its walker is, in World points (scene x
## and z), and gives the target's point once it has arrived.

const GodotMotionAdapter = preload("res://src/infrastructure/spatial/godot_motion_adapter.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

var _failures: Array[String] = []


class Registry:
	var nodes: Dictionary = {}

	func resolve(ref):
		return nodes.get(ref.key())


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var registry = Registry.new()
	var motion = GodotMotionAdapter.new(registry)
	var walker = RuntimeWorldRef.wilson()
	var thing = RuntimeWorldRef.entity(DomainId.entity(&"thing_1"))
	var body := CharacterBody3D.new()
	var agent := NavigationAgent3D.new()
	var node := Node3D.new()
	body.add_child(agent)
	root.add_child(body)
	root.add_child(node)
	body.global_position = Vector3(1.0, 0.5, 2.0)
	node.global_position = Vector3(4.0, 0.0, 6.0)
	registry.nodes[thing.key()] = node

	_expect(motion.get_point(walker) == null, "an unbound walker has no point")
	_expect(motion.bind_actor(walker, body, agent), "the walker binds")
	_expect(motion.get_point(walker) == Vector2(1.0, 2.0), "the point is the body's x and z: %s" % motion.get_point(walker))
	_expect(motion.request_move(walker, thing), "the move starts")
	_expect(motion.get_point(walker) == Vector2(1.0, 2.0), "on the way it is the body's: %s" % motion.get_point(walker))
	# Arrival itself needs a navigation mesh, which the spatial scenes cover.
	motion._status_by_key[String(walker.key())] = motion.MotionStatus.ARRIVED
	_expect(motion.get_point(walker) == Vector2(4.0, 6.0), "arrived, it is the target's: %s" % motion.get_point(walker))

	if _failures.is_empty():
		print("PASS motion_adapter_point_test")
		quit(0)
		return
	for failure in _failures:
		push_error(failure)
	print("FAIL motion_adapter_point_test: %d failure(s)" % _failures.size())
	quit(1)


func _expect(condition: bool, label: String) -> void:
	if not condition:
		_failures.append(label)
