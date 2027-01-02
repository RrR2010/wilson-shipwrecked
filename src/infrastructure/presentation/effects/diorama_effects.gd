extends Node3D

## The one door between the diorama and the effects: rain, dust, and the dressing of
## things that effects.json names by kind. It only draws; it reads plain values and
## never the run.
##
## Example:
##   var effects := DioramaEffects.new()
##   add_child(effects)
##   things.built.connect(effects.dress)
##   things.landed.connect(func(at, size): effects.land(at, "sand", size))
##   effects.weather(true, 0.7, figure.position, speed)

const Spring = preload("res://src/infrastructure/presentation/effects/spring_water.gd")
const Rain = preload("res://src/infrastructure/presentation/effects/rain_fall.gd")
const Dust = preload("res://src/infrastructure/presentation/effects/impact_dust.gd")
const Air = preload("res://src/infrastructure/presentation/effects/air.gd")
const DATA := "res://src/infrastructure/presentation/effects/effects.json"

var rain := Rain.new()
var dust := Dust.new()
var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA))
var air := Air.new(data["air"])


func _init() -> void:
	add_child(rain)
	add_child(dust)
	add_child(air)


## Gives a newly built thing its effect, if its kind has one. `grown` is the scale the
## look gives the model. The "PART_FILL" name hides the water when the thing is empty.
func dress(node: Node3D, kind: String, grown: float) -> void:
	var entry: Dictionary = data["things"].get(kind, {})
	if entry.is_empty():
		return
	var water := Spring.new(_vector(entry["spout"]), _vector(entry["pool"]), Color(entry["water"]))
	water.scale = Vector3.ONE * grown
	water.set_meta("part", "PART_FILL_EFFECT")
	node.add_child(water)


## Something came down at `at` on this kind of ground.
func land(at: Vector3, surface: String, size := 1.0) -> void:
	dust.burst(at, Color(data["dust"].get(surface, data["dust"]["other"])), size)


## Every frame: the rain and the pace of what is in the air (0 while paused).
func weather(raining: bool, gloom: float, watched: Vector3, pace: float) -> void:
	rain.follow(watched)
	rain.fall(raining, clampf((gloom - 0.7) / 0.3, 0.0, 1.0))
	var rate := 0.0 if pace == 0.0 else 1.0
	air.follow(watched, raining, gloom, rate)
	rain.set_time(rate)
	dust.set_time(rate)
	for water in get_tree().get_nodes_in_group(&"water_effects") if is_inside_tree() else []:
		for node in water.get_children():
			node.speed_scale = rate


static func _vector(values: Array) -> Vector3:
	return Vector3(values[0], values[1], values[2])
