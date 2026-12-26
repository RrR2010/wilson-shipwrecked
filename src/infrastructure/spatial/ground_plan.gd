class_name GroundPlan
extends RefCounted

## The ground of a map from its file (written by tools/scenery/scatter.py): its edge,
## coloured patches, trails, scenery and how solid each kind of thing is. Scenery is
## for the eye and the way around it; the simulation knows none of it.

const GodotWalkGround = preload("res://src/infrastructure/spatial/godot_walk_ground.gd")
const GodotRouteMotion = preload("res://src/infrastructure/spatial/godot_route_motion.gd")

var outline: PackedVector2Array
## [{ground: String, points: PackedVector2Array}], later ones over earlier ones.
var patches: Array = []
## [{width: float, points: PackedVector2Array}]
var trails: Array = []
## [{kind: String, point: Vector2, turn: float (radians), size: float}]
var scenery: Array = []
## kind -> radius of what blocks the way, for scenery at size 1 and for things.
var solid: Dictionary = {}


## Null when the file is not one.
static func read(path: String):
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (data is Dictionary) or not data.has_all(["outline", "patches", "trails", "scenery", "solid"]):
		return null
	var plan = new()
	plan.outline = _points(data["outline"])
	plan.patches = data["patches"].map(func(record): return {"ground": record["ground"], "points": _points(record["points"])})
	plan.trails = data["trails"].map(func(record): return {"width": float(record["width"]), "points": _points(record["points"])})
	plan.scenery = data["scenery"].map(func(record): return {
		"kind": record[0], "point": Vector2(record[1], record[2]), "turn": deg_to_rad(record[3]), "size": float(record[4]),
	})
	plan.solid = data["solid"]
	return plan


func walk_ground() -> GodotWalkGround:
	var fixed: Array = []
	for item in scenery:
		var radius: float = solid.get(item.kind, 0.0) * item.size
		if radius > 0.0 and Geometry2D.is_point_in_polygon(item.point, outline):
			fixed.append([item.point, radius])
	return GodotWalkGround.new(outline, fixed)


## For AutonomousRun: every run of this plan walks the same ground.
func motion_maker() -> Callable:
	var ground := walk_ground()
	return func(world_query, entities): return GodotRouteMotion.new(world_query, entities, ground, solid)


## The height of the ground. Everything that is drawn stands on this, so relief is a
## change here alone.
func height_at(_point: Vector2) -> float:
	return 0.0


static func _points(records: Array) -> PackedVector2Array:
	return PackedVector2Array(records.map(func(pair): return Vector2(pair[0], pair[1])))
