extends SceneTree

## Checks what Godot made of the content pack GLBs against the files themselves.
##   <godot> --headless --path . --script res://tools/content_pack/check_import.gd
## Exit code 1 when any model fails.

# 1. The GLB's own JSON is the reference: node names, parents, positions, triangles and materials.
# 2. The imported scene is walked and compared node by node; a renamed, retyped or missing node fails.
# 3. Physics or navigation nodes mean a forbidden name suffix slipped through.
# 4. The origin must sit on the ground, within 3 cm of the middle of what one sees from above.

const Assembly = preload("res://tools/content_pack/work_assembly.gd")
const FOLDER := "res://assets/models/drafts/content_pack/"


func _initialize() -> void:
	var failed := 0
	var files := Array(DirAccess.get_files_at(FOLDER)).filter(func(f: String) -> bool: return f.ends_with(".glb"))
	for file in files:
		var problems := _check(FOLDER + file)
		failed += int(not problems.is_empty())
		if not problems.is_empty():
			print(file, ": ", "; ".join(problems))
	print("%d models, %d with problems" % [files.size(), failed])
	quit(1 if failed or files.size() != 39 else 0)


## The problems of one model; empty when it imported as written.
func _check(path: String) -> PackedStringArray:
	var out := PackedStringArray()
	var packed := load(path) as PackedScene
	if packed == null:
		return PackedStringArray(["does not load"])
	var bytes := FileAccess.get_file_as_bytes(path)
	var gltf: Dictionary = JSON.parse_string(bytes.slice(20, 20 + bytes.decode_u32(12)).get_string_from_utf8())
	var scene: Node = packed.instantiate()
	var nodes: Array = gltf.nodes
	var parents := {}
	for i in nodes.size():
		for child in nodes[i].get("children", []):
			parents[int(child)] = i
	var expected_triangles := 0
	var seen_materials := {}
	for i in nodes.size():
		var spec: Dictionary = nodes[i]
		# A GLB with one root imports with that node as the scene's only child or as the scene itself.
		var found: Node = scene if scene.name == spec.name else scene.find_child(spec.name, true, false)
		if found == null or not found is Node3D:
			out.append("node %s missing" % spec.name)
			continue
		if parents.has(i) and found.get_parent().name != nodes[parents[i]].name:
			out.append("node %s under %s" % [spec.name, found.get_parent().name])
		var at: Array = spec.get("translation", [0, 0, 0])
		if (found as Node3D).position.distance_to(Vector3(at[0], at[1], at[2])) > 0.001:
			out.append("node %s moved" % spec.name)
		var turned: Array = spec.get("rotation", [0, 0, 0, 1])
		if absf((found as Node3D).quaternion.dot(Quaternion(turned[0], turned[1], turned[2], turned[3]).normalized())) < 0.999:
			out.append("node %s turned" % spec.name)
		if spec.has("mesh"):
			if not found is MeshInstance3D:
				out.append("node %s is %s" % [spec.name, found.get_class()])
				continue
			var surfaces: Array = gltf.meshes[int(spec.mesh)].primitives
			var mesh: Mesh = (found as MeshInstance3D).mesh
			for primitive in surfaces:
				expected_triangles += int(gltf.accessors[int(primitive.indices)]["count"]) / 3
			for s in mesh.get_surface_count():
				expected_triangles -= (mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
				var material := mesh.surface_get_material(s) as BaseMaterial3D
				seen_materials[material.resource_name] = material
	if expected_triangles != 0:
		out.append("triangle count differs by %d" % expected_triangles)
	for spec in gltf.get("materials", []):
		var material: BaseMaterial3D = seen_materials.get(spec.name)
		if material == null:
			out.append("material %s missing" % spec.name)
			continue
		var colour: Array = spec.pbrMetallicRoughness.get("baseColorFactor", [1, 1, 1, 1])
		var linear: Color = material.albedo_color.srgb_to_linear()
		if absf(linear.r - colour[0]) + absf(linear.g - colour[1]) + absf(linear.b - colour[2]) > 0.02:
			out.append("material %s colour differs" % spec.name)
		if (spec.get("alphaMode", "OPAQUE") == "BLEND") != (material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED):
			out.append("material %s transparency differs" % spec.name)
		if material.cull_mode != BaseMaterial3D.CULL_BACK and not spec.get("doubleSided", false):
			out.append("material %s cull differs" % spec.name)
	for kind in ["CollisionObject3D", "CollisionShape3D", "NavigationRegion3D", "OccluderInstance3D", "AnimationPlayer"]:
		if not scene.find_children("*", kind, true, false).is_empty():
			out.append("has %s" % kind)
	var box: AABB = Assembly.bounds(scene)
	if maxf(absf(box.get_center().x), absf(box.get_center().z)) > 0.031 or absf(box.position.y) > 0.001:
		out.append("origin %s from the middle of its footprint" % box.get_center())
	scene.free()
	return out
