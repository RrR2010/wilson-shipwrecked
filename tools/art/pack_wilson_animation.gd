extends SceneTree
## Package a local, skinned export with named clips into a self-contained scene.
## godot --headless --path . --script tools/art/pack_wilson_animation.gd -- /absolute/model.glb

const OUTPUT := "res://assets/models/characters/wilson_animated.scn"
const NAMES: Array[StringName] = [&"idle", &"walk", &"celebrate", &"pickup_waist", &"forage_eat", &"stand_up", &"scan"]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		_fail("Pass the local, skinned GLB after --")
		return
	var loader := GLTFDocument.new()
	var state := GLTFState.new()
	if loader.append_from_file(args[0], state) != OK:
		_fail("Could not open the GLB")
		return
	var model := loader.generate_scene(state)
	if model == null:
		_fail("Could not generate Wilson's scene")
		return
	var players := model.find_children("*", "AnimationPlayer", true, false)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if players.size() != 1 or skeletons.size() != 1:
		model.free()
		_fail("Expected one player and one skeleton")
		return
	var player := players[0] as AnimationPlayer
	for clip in NAMES:
		if not player.has_animation(clip):
			model.free()
			_fail("Missing clip: " + clip)
			return
	player.get_animation(&"idle").loop_mode = Animation.LOOP_LINEAR
	player.get_animation(&"walk").loop_mode = Animation.LOOP_LINEAR
	var scene := PackedScene.new()
	var result := scene.pack(model)
	model.free()
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT.get_base_dir())) != OK:
		_fail("Could not create the local characters directory")
		return
	if result != OK or ResourceSaver.save(scene, OUTPUT, ResourceSaver.FLAG_BUNDLE_RESOURCES | ResourceSaver.FLAG_COMPRESS) != OK:
		_fail("Could not save Wilson's packed scene")
		return
	if not ResourceLoader.get_dependencies(OUTPUT).is_empty():
		_fail("Wilson's packed scene must work without the editor's import cache")
		return
	print("PASS pack_wilson_animation")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
