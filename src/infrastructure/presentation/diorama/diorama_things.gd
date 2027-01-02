class_name DioramaThings
extends Node3D

## The things of a RunView as nodes, kept in step with it. A thing stands on the
## ground, in his hand, on another thing, or does not show; what moves by itself is
## drawn between where it was and where it is.

## A thing's node was made; `scale` is the one its look gives the model.
signal built(node: Node3D, kind: String, scale: float)
## Something hit the ground at `at`; `size` 1 is a fall, less for a hop.
signal landed(at: Vector3, size: float)

const RunView = preload("res://src/infrastructure/presentation/diorama/run_view.gd")
const Look = preload("res://src/infrastructure/presentation/diorama/diorama_look.gd")
const Rig = preload("res://src/infrastructure/presentation/diorama/diorama_rig.gd")
const Working = preload("res://src/infrastructure/presentation/diorama/diorama_working.gd")
const Surface = preload("res://src/infrastructure/presentation/diorama/surface_state.gd")
## A thing that moved farther than this in one step was put there, not walking.
const WALKED := 3.0
## Shown on his head; only this picture knows of it.
const WORN: StringName = &"worn"
const STEP := preload("res://src/infrastructure/runtime/autonomous_run.gd").STEP_SECONDS
## A fall takes this share of its time, from this many metres up; the rest is rolling.
const FALLING := 0.35
const FALL_HEIGHT := 3.4
## What hit him takes this share of the time left to get from his head to the ground.
const OFF_HEAD := 0.3
## How fast a creature gets into its stride and out of it, per second.
const GAIT_EASE := 4.0
## Where the sea lies, and how far a floating thing sinks into it.
const SEA_LEVEL := preload("res://src/infrastructure/presentation/diorama/diorama_ground.gd").SEA_LEVEL
const DRAUGHT := 0.08

var _look
var _plan
var _hands: Array[Node3D]
var _head: Node3D
## Vector2 -> the kind of ground there; without it nothing floats.
var surface := Callable()
## thing -> what is happening to it (RunView), as the view shown has it.
var _happenings: Dictionary = {}
## Seconds seen, for what moves on its own; still while time is.
var _time := 0.0
## What Wilson is at, for the things whose parts work.
var _busy := {"target": "", "act": "", "pose": &"stand", "walking": false, "raining": false}
## id -> {"node", "kind", "from", "to", "shows"}
var _held: Dictionary = {}


func build(look, plan, hands: Array[Node3D], head: Node3D = null) -> void:
	_look = look
	_plan = plan
	_hands = hands
	_head = head


## Shows `view` as it stands; what goes on moving moves towards where `next` has it.
func show_view(view: Dictionary, next: Dictionary) -> void:
	_happenings = view.happenings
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
			if _look.of(thing.kind).get("works", false) and held.node.has_meta("joints"):
				held["works"] = Working.new(held.node.get_meta("joints"), held.node)
			built.emit(held.node, thing.kind, float(_look.of(thing.kind).get("scale", 1.0)))
			if _look.of(thing.kind).has("facing"):
				held.facing = deg_to_rad(_look.of(thing.kind)["facing"])
		var later = next.things.get(id)
		held.from = thing.at
		held.to = later.at if later != null and later.shows == thing.shows and later.at.distance_to(thing.at) < WALKED else thing.at
		held.shows = thing.shows
		held.node.visible = thing.shows != RunView.HIDDEN
		Look.show_quantity(held.node, thing.quantity)
		var surface: Array = view.get("surfaces", {}).get(id, [&"", 0.0])
		if surface != held.get("surface", [&"", 0.0]):
			Surface.lay(held.node, surface[0], surface[1])
			held["surface"] = surface
		# Some acts have what they are aimed at on his head, while they last.
		var worn: bool = _head != null and view.get("doing", {}).get("target", "") == id \
				and _look.data.get("on_head", []).has(view.doing.act) and thing.shows != RunView.HIDDEN
		if worn:
			held.shows = WORN
		var parent: Node3D = _head if worn else (_hands[in_hand % _hands.size()] if thing.shows == RunView.HAND else self)
		if held.node.get_parent() != parent:
			held.node.reparent(parent, false)
		match held.shows:
			RunView.HAND:
				var extent: float = _look.top_of(thing.kind, _variant(id))
				held.node.transform = Transform3D(Basis.IDENTITY, Vector3(0, -extent * 0.3, 0.05))
				in_hand += 1
			WORN:
				held.node.transform = Transform3D.IDENTITY
			RunView.PERCHED:
				var index: int = perched.get(thing.host, 0)
				perched[thing.host] = index + 1
				held["host"] = thing.host
				held["perch"] = index


## `share` of the way from the view before to this one.
func show_between(share: float, delta: float) -> void:
	_time += delta
	for id in _held:
		var held: Dictionary = _held[id]
		var moved: Vector2 = held.to - held.from
		var going: bool = held.shows == RunView.GROUND and moved.length_squared() > 0.0001
		held["gait"] = move_toward(held.get("gait", 0.0), 1.0 if going else 0.0, delta * GAIT_EASE)
		if held.node.has_meta("joints"):
			var look: Dictionary = _look.of(held.kind)
			Rig.pose(held.node.get_meta("joints"), look.get("idle", []), _time + _variant(id) % 97 * 0.31, look.get("moving", []), held.gait)
		if held.has("works"):
			held.works.drive(id == _busy.target, _busy.act, _busy.pose, held.shows == RunView.HAND, _busy.walking, _busy.raining, _happenings.has(id))
			held.works.advance(delta)
		if held.shows == WORN:
			# It teeters but stays on.
			held.node.rotation = Vector3(sin(_time * 3.1) * 0.08, 0, sin(_time * 4.4 + 1.0) * 0.14)
		elif held.shows == RunView.GROUND:
			var at: Vector2 = held.from.lerp(held.to, share)
			var look: Dictionary = _look.of(held.kind)
			if going:
				# "sidle" degrees turn it away from the way it goes: a crab walks sideways.
				held.facing = lerp_angle(held.facing, atan2(moved.x, moved.y) + deg_to_rad(look.get("sidle", 0.0)), minf(1.0, delta * 10.0))
			held.node.position = _on_ground(at)
			held.node.rotation = Vector3(0, held.facing, 0)
			if look.has("flight"):
				_fly(held, look["flight"])
			if look.get("floats", false) and surface.is_valid() and surface.call(at) == "sea":
				_bob(held.node, _time + _variant(id) % 61 * 0.2)
			elif _happenings.has(id):
				_unfold(held, _happenings[id], share)
			else:
				held.erase("done")
				held.erase("on_him")
				held.erase("met")
		elif held.shows == RunView.PERCHED:
			var host = _held.get(held.host)
			if host != null:
				held.node.position = host.node.transform * _look.perch(host.kind, _variant(held.host), held.perch)
				if host.shows != RunView.GROUND:
					held.node.visible = host.node.visible and host.shows != RunView.HIDDEN
				held.node.rotation = Vector3(0, host.facing + held.perch, 0)


## Something is happening to it: it comes down from where it hung, knocks and rolls
## to where it lies, or it jumps apart where it is. The simulation says how long this
## takes and where it ends; only the way between is drawn here.
func _unfold(held: Dictionary, happening: Dictionary, share: float) -> void:
	var done: float = clampf(happening.share + share * STEP / happening.seconds, 0.0, 1.0)
	# How much was over at the last picture: -1 before the first.
	var was: float = held.get("done", -1.0)
	held["done"] = done
	if happening.from == null:
		if was < 0.0:
			landed.emit(held.node.position, 0.6)
		held.node.position.y += absf(sin(done * PI * 2.0)) * 0.22 * (1.0 - done)
		held.node.rotation.z = sin(done * 38.0) * 0.2 * (1.0 - done)
		return
	# Only the step of the blow says so: it is kept while the fall lasts.
	if happening.get("on_him", false) and _head != null:
		held["on_him"] = true
	var way: Vector2 = held.from - happening.from
	if held.get("on_him", false):
		_onto_his_head(held, happening.from, done, was)
		held.node.rotation = Vector3((1.0 - done) * way.length() * 4.0, held.facing, 0)
		return
	if _look != null and _look.of(held.get("kind", "")).get("flutter", false):
		_flutter(held, happening.from, way, done)
		return
	var rolled: float = done * (2.0 - done)
	held.node.position = _on_ground(happening.from + way * rolled)
	if was < FALLING and done >= FALLING:
		landed.emit(held.node.position, 1.0)
	if done < FALLING:
		held.node.position.y += FALL_HEIGHT * (1.0 - pow(done / FALLING, 2.0))
	else:
		var after := (done - FALLING) / (1.0 - FALLING)
		held.node.position.y += absf(sin(after * PI * 2.0)) * 0.35 * pow(1.0 - after, 2.0)
	held.node.rotation = Vector3((1.0 - done) * way.length() * 4.0, held.facing, 0)


## It comes down on his head, follows him there until it arrives, and drops off to
## where it lies.
func _onto_his_head(held: Dictionary, from: Vector2, done: float, was: float) -> void:
	if done < FALLING or not held.has("met"):
		held["met"] = _head.global_position
	var met: Vector3 = held.met
	if done < FALLING:
		var share := done / FALLING
		var at := _on_ground(from) + Vector3(0, FALL_HEIGHT, 0)
		held.node.position = Vector3(lerpf(at.x, met.x, share), lerpf(at.y, met.y, share * share), lerpf(at.z, met.z, share))
		return
	var grounded := FALLING + (1.0 - FALLING) * OFF_HEAD
	var drop := clampf((done - FALLING) / (grounded - FALLING), 0.0, 1.0)
	var end := _on_ground(held.from)
	held.node.position = Vector3(lerpf(met.x, end.x, drop), lerpf(met.y, end.y, drop * drop), lerpf(met.z, end.z, drop))
	if was < grounded and done >= grounded:
		landed.emit(held.node.position, 1.0)
	if done >= grounded:
		var after := (done - grounded) / (1.0 - grounded)
		held.node.position.y += absf(sin(after * PI * 2.0)) * 0.2 * pow(1.0 - after, 2.0)


## A leaf does not drop: it swings from side to side on the way down and settles flat.
func _flutter(held: Dictionary, from: Vector2, way: Vector2, done: float) -> void:
	var left := 1.0 - done
	var swing := sin(done * TAU * 2.5) * left
	held.node.position = _on_ground(from + way * done) + Vector3(swing * 0.5, FALL_HEIGHT * left * left, 0)
	held.node.rotation = Vector3(cos(done * TAU * 2.5) * 0.4 * left, held.facing + swing, swing * 0.9)


## Up off the ground while it is on its way, with the other pair of wings out.
func _fly(held: Dictionary, flight: Dictionary) -> void:
	var up: float = smoothstep(0.0, 1.0, held.gait)
	held.node.position.y += up * float(flight["lift"])
	var joints: Dictionary = held.node.get_meta("joints", {})
	for name in flight["open"] + flight["folded"]:
		if joints.has(name):
			joints[name].node.visible = flight["open"].has(name) == (up > 0.3)


## Afloat: it rides the water and rocks.
static func _bob(node: Node3D, time: float) -> void:
	node.position.y = SEA_LEVEL - DRAUGHT + sin(time * 1.9) * 0.06
	node.rotation += Vector3(sin(time * 1.3) * 0.12, 0, cos(time * 1.7) * 0.16)


## What Wilson does now and to which thing, and whether it rains on him.
func tend(target: String, act: String, pose: StringName, walking: bool, raining: bool) -> void:
	_busy = {"target": target, "act": act, "pose": pose, "walking": walking, "raining": raining}


## The middle of a thing that gives under weight, at the height it has gone down to, or null.
func hollow_of(id: String):
	var held = _held.get(id)
	var seat = seat_of(id) if held != null and held.has("works") and held.works.bears() else null
	return null if seat == null else Vector3(held.node.position.x, seat.y, held.node.position.z)


## Where he sits on this thing, or null.
func seat_of(id: String):
	var held = _held.get(id)
	var seat = null if held == null or held.shows != RunView.GROUND else _look.seat(held.kind, _variant(id))
	if seat != null and held.has("works"):
		seat.y -= held.works.seat_drop(seat.y)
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
