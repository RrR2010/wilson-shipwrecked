extends SceneTree

## The asset check reads every object once, finds attachment points in a GLB and filters.
##
## Run: godot --headless --path . --script res://tests/headless/asset_check_test.gd

const Check = preload("res://tools/asset_check/asset_check.gd")

var _failed := 0


func _check(truth: bool, what: String) -> void:
	if not truth:
		_failed += 1
		printerr("FAIL: ", what)


func _init() -> void:
	_run()


func _run() -> void:
	var rows := Check.collect()
	var by_id := {}
	for row in rows:
		by_id[row.group + "/" + row.id] = row
	_check(by_id.size() == rows.size(), "no object twice in a group")
	_check(by_id.has("no jogo/crate") and not by_id["no jogo/crate"].anchors.is_empty(), "the crate has attachment points")
	_check(Check.anchors_of("res://nothing.glb").is_empty(), "no file, no points")
	var screen = load("res://tools/asset_check/asset_check.tscn").instantiate()
	get_root().add_child(screen)
	await process_frame
	screen.show_missing("model")
	var without: int = rows.filter(func(row): return row.model == "").size()
	_check(screen._tree.get_root().get_child_count() == without, "the filter lists what lacks a model")
	for group in ["no jogo", "content pack"]:
		var mine := rows.filter(func(row): return row.group == group)
		print(group, ": ", mine.size(), " objects, without model ", mine.filter(func(row): return row.model == "").size(),
			", icon ", mine.filter(func(row): return row.icon == "").size(), ", attachment ", mine.filter(func(row): return row.anchors.is_empty()).size())
	print(("PASS" if _failed == 0 else "FAIL") + " asset_check_test")
	quit(mini(_failed, 1))
