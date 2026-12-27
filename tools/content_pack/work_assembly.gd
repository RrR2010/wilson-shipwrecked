class_name ContentPackWorkAssembly
extends RefCounted

## Puts the parts of one work on its mould, for the pictures of the content pack.
##
## A part goes on the mould's socket of its slot role (`SOCKET_<ROLE>_NN`, numbered in the order of the slots), its
## origin on the socket and its longest horizontal axis along the socket +X. Where that single arrangement per mould
## reads badly, `work_layouts.json` places the slot by hand instead, in the mould's Godot space (front is -Z):
##   {work: {slot: [{"at": [x, y, z], "rot": [x, y, z], "size": m or [x, y, z]}, ...]}}
## `at` is the middle of the part's bottom after turning, `rot` is in degrees on the part laid with its long side
## along X, and `size` is its longest side, or three sides to stretch it to (posts, strings, sheets). Both are
## optional and hold for any model that meets the slot. A slot not listed stays on the mould's sockets.
##
## Example:
##   var node := ContentPackWorkAssembly.assemble(sheet, layouts, build_part, models_of_slot)

# 1. Mould sockets are read from the built mould; a hand placed slot never touches them.
# 2. A part is measured from its own meshes, so no table of model sizes is kept.

const ROLES := {"support": "SUPPORT", "covering": "COVER", "decoration": "DECOR", "vessel": "VESSEL", "binding": "BINDING"}


## `build` turns a model name into a Node3D; `pick` gives [model, scale] for (slot, index).
static func assemble(work: Dictionary, layouts: Dictionary, build: Callable, pick: Callable) -> Node3D:
	var whole := Node3D.new()
	var mould: Node3D = build.call("work_%s" % work.structure)
	whole.add_child(mould)
	var by_hand: Dictionary = layouts.get(work.id, {})
	var used := {}
	for slot: Dictionary in work.slots:
		var role: String = ROLES.get(slot.role, String(slot.role).to_upper())
		for index in int(slot.count):
			used[role] = used.get(role, 0) + 1
			var chosen: Array = pick.call(slot, index)
			var part: Node3D = build.call(chosen[0])
			var box := bounds(part)
			var long_x := Basis(Vector3.UP, -PI / 2) if box.size.z > box.size.x * 1.15 else Basis.IDENTITY
			if by_hand.has(slot.id):
				var spot: Dictionary = by_hand[slot.id][index]
				var turn: Array = spot.get("rot", [0, 0, 0])
				# One number scales evenly; three numbers stretch the laid part to those metres.
				var size = spot.get("size")
				var scale := Vector3.ONE * float(chosen[1])
				if size is Array:
					scale = Vector3(size[0], size[1], size[2]) / (Transform3D(long_x, Vector3.ZERO) * box).size
				elif size != null:
					scale = Vector3.ONE * float(size) / box.get_longest_axis_size()
				var basis := Basis.from_euler(Vector3(turn[0], turn[1], turn[2]) * PI / 180.0) * Basis.from_scale(scale) * long_x
				var turned := Transform3D(basis, Vector3.ZERO) * box
				var foot := Vector3(turned.get_center().x, turned.position.y, turned.get_center().z)
				part.transform = Transform3D(basis, Vector3(spot.at[0], spot.at[1], spot.at[2]) - foot)
			else:
				var name := "SOCKET_%s_%02d" % [role, used[role]]
				var socket: Node3D = mould.get_node_or_null(NodePath(name))
				# A missing socket means the sheet asks for more than the mould offers.
				assert(socket != null, "%s has no %s" % [work.id, name])
				part.transform = socket.transform * Transform3D(long_x * Basis.from_scale(Vector3.ONE * float(chosen[1])), Vector3.ZERO)
			whole.add_child(part)
	return whole


## The box of every mesh under `node`, in the node's own space.
static func bounds(node: Node3D) -> AABB:
	var found: Array[AABB] = []
	_boxes(node, Transform3D.IDENTITY, found)
	var box: AABB = found[0] if not found.is_empty() else AABB()
	for other in found:
		box = box.merge(other)
	return box


static func _boxes(node: Node, at: Transform3D, found: Array[AABB]) -> void:
	for child in node.get_children():
		var here: Transform3D = at * child.transform if child is Node3D else at
		if child is MeshInstance3D:
			found.append(here * child.mesh.get_aabb())
		_boxes(child, here, found)
