class_name DioramaRig
extends RefCounted

## Small movements of a model's named joints while it does nothing in particular, as
## the look file says. A joint never goes past what the model says of itself. Only for
## the eye: it says nothing of what the creature does in the simulation.

## Seconds a blink and a burst take.
const BLINK := 0.18
const BURST := 0.9
const TEETER := 1.8
const AXES := {"x": Vector3.RIGHT, "y": Vector3.UP, "z": Vector3.BACK}
## Which range of a ball joint limits a turn about an axis.
const RANGES := {"x": "pitch_deg", "y": "yaw_deg", "z": "roll_deg"}


## `joints` is name -> {"node", "rest", "extras"}; `moves` the "idle" of a look and
## `moving` its "moving" moves; `gait` 0..1 fades from the first to the second.
static func pose(joints: Dictionary, moves: Array, time: float, moving: Array = [], gait: float = 0.0) -> void:
	var turns := {}
	for index in moves.size() + moving.size():
		var move: Dictionary = moves[index] if index < moves.size() else moving[index - moves.size()]
		# Eyes go on blinking on the way; the rest of the idling fades out.
		var share: float = gait if index >= moves.size() else (1.0 if move["move"] == "blink" else 1.0 - gait)
		for name in move["nodes"]:
			if not joints.has(name):
				continue
			var extras: Dictionary = joints[name].extras
			var axis: String = move.get("axis", extras.get("axis", "x"))
			var degrees := _within(extras, axis, angle(move, extras, time) * share)
			var held: Basis = turns.get(name, joints[name].rest)
			turns[name] = held * Basis(AXES[axis], deg_to_rad(degrees))
	for name in turns:
		joints[name].node.basis = turns[name]


## Degrees from rest at `time`.
static func angle(move: Dictionary, extras: Dictionary, time: float) -> float:
	var every: float = move["every"]
	var into := fposmod(time, every)
	match move["move"]:
		"wave":
			# To and fro about "base"; "phase" is a share of the beat, for legs that take turns.
			return float(move.get("base", 0.0)) + float(move["deg"]) * sin((time / every + float(move.get("phase", 0.0))) * TAU)
		"dips":
			# Two quick pecks, then nothing until the next turn.
			return float(move["deg"]) * (absf(sin(into / BURST * TAU)) if into < BURST else 0.0)
		"teeter":
			# Loses its balance and finds it again, dying out.
			return float(move["deg"]) * sin(into * TAU * 1.6) * maxf(0.0, 1.0 - into / TEETER)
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
