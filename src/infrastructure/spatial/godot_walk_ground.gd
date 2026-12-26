class_name GodotWalkGround
extends RefCounted

## Where one can walk: a flat ground with an edge and solid things on it, baked into a
## navigation map of its own. It needs no scene, so a run without a picture walks the
## same ways. Points are World points: x and y are the scene's x and z.
##
## The map is worked out from the solids alone; the same solids give the same ways.

## Room his body needs, a multiple of the cell.
const BODY := 0.4
const CELL := 0.2
const SIDES := 8

var _outline: PackedVector2Array
## [Vector2, radius] of what never moves.
var _fixed: Array
var _solids: Array = []
var _mesh := NavigationMesh.new()
var _map: RID
var _region: RID


func _init(outline: PackedVector2Array, fixed: Array) -> void:
	assert(outline.size() >= 3, "The ground needs an edge")
	_outline = outline
	_fixed = fixed
	_mesh.cell_size = CELL
	_mesh.cell_height = CELL
	_mesh.agent_radius = BODY
	_mesh.agent_height = 1.6
	_mesh.agent_max_climb = CELL
	_map = NavigationServer3D.map_create()
	NavigationServer3D.map_set_cell_size(_map, CELL)
	NavigationServer3D.map_set_cell_height(_map, CELL)
	# Asked in the middle of a step, the map must hold what was just baked.
	NavigationServer3D.map_set_use_async_iterations(_map, false)
	NavigationServer3D.map_set_active(_map, true)
	_region = NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(_region, false)
	NavigationServer3D.region_set_map(_region, _map)
	_bake()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _map.is_valid():
		NavigationServer3D.free_rid(_region)
		NavigationServer3D.free_rid(_map)


## [Vector2, radius] of the solid things that may change, in a stable order.
func set_solids(solids: Array) -> void:
	if solids != _solids:
		_solids = solids
		_bake()


## From one point to another; it ends at the nearest place one can stand, and starts
## there too. Empty when there is no ground at all.
func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in NavigationServer3D.map_get_path(_map, _raised(from), _raised(to), true):
		var flat := Vector2(point.x, point.z)
		if result.is_empty() or result[-1] != flat:
			result.append(flat)
	return result


func _bake() -> void:
	var source := NavigationMeshSourceGeometryData3D.new()
	var faces := PackedVector3Array()
	for index in Geometry2D.triangulate_polygon(_outline):
		faces.append(_raised(_outline[index]))
	# Recast walks on the side that faces up, clockwise in Godot.
	if (faces[1] - faces[0]).cross(faces[2] - faces[0]).y > 0.0:
		faces.reverse()
	source.add_faces(faces, Transform3D.IDENTITY)
	for solid in _fixed + _solids:
		var around := PackedVector3Array()
		for side in SIDES:
			around.append(_raised(solid[0] + Vector2.from_angle(TAU * side / SIDES) * solid[1]))
		source.add_projected_obstruction(around, -1.0, 3.0, false)
	NavigationServer3D.bake_from_source_geometry_data(_mesh, source)
	NavigationServer3D.region_set_navigation_mesh(_region, _mesh)
	NavigationServer3D.map_force_update(_map)


static func _raised(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)
