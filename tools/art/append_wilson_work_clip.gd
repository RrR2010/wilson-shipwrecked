extends SceneTree
## Transfer a local Mixamo motion export to the existing skinned, packed scene.
## godot --headless --path . --script tools/art/append_wilson_work_clip.gd -- BASE.scn MOTION.glb OUTPUT.scn


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3:
		_fail("Pass the base scene, animation-only GLB and output scene after --")
		return
	var base := load(args[0]) as PackedScene
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if base == null or document.append_from_file(args[1], state) != OK:
		_fail("Could not load the base rig or motion")
		return
	var source := document.generate_scene(state)
	var target := base.instantiate()
	var result := _attach(source, target)
	source.free()
	if not result.is_empty():
		target.free()
		_fail(result)
		return
	var scene := PackedScene.new()
	var packed := scene.pack(target)
	target.free()
	if packed != OK or ResourceSaver.save(scene, args[2],
			ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS) != OK:
		_fail("Could not save the local packed scene")
		return
	if not ResourceLoader.get_dependencies(args[2]).is_empty():
		_fail("The packed rig must not depend on unshared source assets")
		return
	print("PASS append_wilson_work_clip")
	quit(0)


func _attach(source: Node, target: Node) -> String:
	var src_player := source.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var dst_player := target.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var src_skeleton := source.find_child("Skeleton3D", true, false) as Skeleton3D
	var dst_skeleton := target.find_child("Skeleton3D", true, false) as Skeleton3D
	if src_player == null or dst_player == null or src_skeleton == null or dst_skeleton == null:
		return "Expected an AnimationPlayer and Skeleton3D in both inputs"
	var names := src_player.get_animation_list()
	if names.size() != 1:
		return "The motion GLB should contain exactly one clip"
	var animation := src_player.get_animation(names[0]).duplicate() as Animation
	if animation.length < 3.4:
		return "The construction motion is shorter than the authored strike window"
	var dst_root := dst_player.get_node(dst_player.root_node)
	var prefix := String(dst_root.get_path_to(dst_skeleton))
	for i in range(animation.get_track_count()):
		var path := animation.track_get_path(i)
		var bone := path.get_subname(0) if path.get_subname_count() == 1 else &""
		var src_idx := src_skeleton.find_bone(bone)
		var dst_idx := dst_skeleton.find_bone(bone)
		if bone == &"" or src_idx < 0 or dst_idx < 0:
			return "Animation track cannot be mapped on the Wilson rig: %s" % path
		animation.track_set_path(i, NodePath(prefix + ":" + String(bone)))
		var src_rest := src_skeleton.get_bone_rest(src_idx)
		var dst_rest := dst_skeleton.get_bone_rest(dst_idx)
		for key in range(animation.track_get_key_count(i)):
			var value = animation.track_get_key_value(i, key)
			match animation.track_get_type(i):
				Animation.TYPE_POSITION_3D:
					value = dst_rest * (src_rest.affine_inverse() * value)
				Animation.TYPE_ROTATION_3D:
					var conversion := dst_rest.basis.get_rotation_quaternion() * src_rest.basis.get_rotation_quaternion().inverse()
					value = (conversion * value).normalized()
				Animation.TYPE_SCALE_3D:
					pass
				_:
					return "Unsupported skeletal track type"
			animation.track_set_key_value(i, key, value)
	var library := dst_player.get_animation_library(&"")
	if library.has_animation(&"construct"):
		library.remove_animation(&"construct")
	animation.resource_name = "construct"
	return "" if library.add_animation(&"construct", animation) == OK else "Could not install construct clip"


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
