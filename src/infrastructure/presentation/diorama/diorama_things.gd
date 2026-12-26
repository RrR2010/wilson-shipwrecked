class_name DioramaThings
extends Node3D

## The things of a RunView as nodes, kept in step with it. A thing stands on the
## ground, in his hand, on another thing, or does not show; what moves by itself is
## drawn between where it was and where it is.

const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
## A thing that moved farther than this in one step was put there, not walking.
const WALKED := 3.0

var _look
var _plan
var _hand: Node3D
## id -> {"node", "kind", "from", "to", "shows"}
var _held: Dictionary = {}


func build(look, plan, hand: Node3D) -> void:
	_look = look
	_plan = plan
	_hand = hand


func show_view(view: Dictionary) -> void:
	for id in _held.keys():
		if not view.things.has(id):
			_held[id].node.queue_free()
			_held.erase(id)
	var perched := {}
	var in_hand := 0
	for id in view.things:
		var thing: Dictionary = view.things[id]
		var held = _held.get(id)
		if held == null or held.kind != thing.kind:
			if held != null:
				held.node.queue_free()
			held = {"node": _look.build(thing.kind, _variant(id)), "kind": thing.kind, "from": thing.at, "to": thing.at, "shows": &"", "facing": hash(id) % 360 / 360.0 * TAU}
			_held[id] = held
			add_child(held.node)
			if _look.of(thing.kind).has("facing"):
				held.facing = deg_to_rad(_look.of(thing.kind)["facing"])
		held.from = held.to if held.shows == thing.shows and held.to.distance_to(thing.at) < WALKED else thing.at
		held.to = thing.at
		held.shows = thing.shows
		held.node.visible = thing.shows != RunView.HIDDEN
		Look.show_quantity(held.node, thing.quantity)
		var parent: Node3D = _hand if thing.shows == RunView.HAND else self
		if held.node.get_parent() != parent:
			held.node.reparent(parent, false)
		match thing.shows:
			RunView.HAND:
				# A second thing goes under the arm.
				var extent: float = _look.top_of(thing.kind, _variant(id))
				held.node.transform = Transform3D(Basis.IDENTITY, Vector3(-0.25 * in_hand, -extent * 0.3, 0.05 + 0.1 * in_hand))
				in_hand += 1
			RunView.PERCHED:
				var index: int = perched.get(thing.host, 0)
				perched[thing.host] = index + 1
				held["host"] = thing.host
				held["perch"] = index


## `share` of the way from the view before to this one.
func show_between(share: float, delta: float) -> void:
	for id in _held:
		var held: Dictionary = _held[id]
		if held.shows == RunView.GROUND:
			var at: Vector2 = held.from.lerp(held.to, share)
			var moved: Vector2 = held.to - held.from
			if moved.length_squared() > 0.0001:
				held.facing = lerp_angle(held.facing, atan2(moved.x, moved.y), minf(1.0, delta * 10.0))
			held.node.position = _on_ground(at)
			held.node.rotation = Vector3(0, held.facing, 0)
		elif held.shows == RunView.PERCHED:
			var host = _held.get(held.host)
			if host != null:
				held.node.position = host.node.transform * _look.perch(host.kind, _variant(held.host), held.perch)
				if host.shows != RunView.GROUND:
					held.node.visible = host.node.visible and host.shows != RunView.HIDDEN
				held.node.rotation = Vector3(0, host.facing + held.perch, 0)


## Where he sits on this thing, or null.
func seat_of(id: String):
	var held = _held.get(id)
	var seat = null if held == null or held.shows != RunView.GROUND else _look.seat(held.kind, _variant(id))
	return null if seat == null else held.node.transform * seat


func facing_of(id: String) -> float:
	return _held[id].facing


func point_of(id: String):
	return null if not _held.has(id) else _held[id].to


func node_of(id: String) -> Node3D:
	return null if not _held.has(id) else _held[id].node


func _on_ground(at: Vector2) -> Vector3:
	return Vector3(at.x, _plan.height_at(at), at.y)


static func _variant(id: String) -> int:
	return hash(id) & 0xffff
