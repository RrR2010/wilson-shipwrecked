class_name DioramaRig
extends RefCounted

## Small movements of a model's named joints while it does nothing in particular, as
## the look file says. A joint never goes past what the model says of itself. Only for
## the eye: it says nothing of what the creature does in the simulation.

## Seconds a blink and a burst take.
const BLINK := 0.18
const BURST := 0.9
const AXES := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}
## Which range of a ball joint limits a turn about an axis.
const RANGES := {"x": "pitch_deg", "y": "yaw_deg", "z": "roll_deg"}


## `joints` is name -> {"node", "rest", "extras"}; `moves` the "idle" of a look.
static func pose(joints: Dictionary, moves: Array, time: float) -> void:
	var turns := {}
	for move in moves:
		for name in move["nodes"]:
			if not joints.has(name):
				continue
			var extras: Dictionary = joints[name].extras
			var axis: String = move.get("axis", extras.get("axis", "x"))
			var degrees := _within(extras, axis, angle(move, extras, time))
			var held: Basis = turns.get(name, joints[name].rest)
			turns[name] = held * Basis(AXES[axis], deg_to_rad(degrees))
	for name in turns:
		joints[name].node.basis = turns[name]


## Degrees from rest at `time`.
static func angle(move: Dictionary, extras: Dictionary, time: float) -> float:
	var every: float = move["every"]
	var into := fposmod(time, every)
	match move["move"]:
		"blink":
			return float(extras.get("closed_deg", 0.0)) * (sin(into / BLINK * PI) if into < BLINK else 0.0)
		"burst":
			return float(move["deg"]) * (sin(into / BURST * PI) if into < BURST else 0.0)
		"beat":
			return float(move["deg"]) * maxf(0.0, sin(into / every * TAU))
		_:
			# Looks somewhere, stays, then looks somewhere else.
			var turn := floorf(time / every)
			var from := sin((turn - 1.0) * 12.9898)
			var to := sin(turn * 12.9898)
			return float(move["deg"]) * lerpf(from, to, smoothstep(0.0, 0.5, into))


static func _within(extras: Dictionary, axis: String, degrees: float) -> float:
	if extras.get("motion", "") == "ball" and extras.has(RANGES[axis]):
		var limits: Array = extras[RANGES[axis]]
		return clampf(degrees, float(limits[0]), float(limits[1]))
	if extras.get("motion", "") == "hinge" and String(extras.get("axis", "x")) == axis:
		return clampf(degrees, float(extras.get("min_deg", -180.0)), float(extras.get("max_deg", 180.0)))
	return degrees
