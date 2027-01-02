extends SceneTree

## Footprints and leftovers: soft ground takes a print, stone none, rain wears them
## sooner, an act that ends leaves its kind behind, and the strewing rules take spots.
##
## Run: godot --headless --path . --script res://tests/headless/diorama_marks_test.gd

const Marks = preload("res://src/infrastructure/presentation/diorama/diorama_marks.gd")
const Ground = preload("res://src/infrastructure/presentation/diorama/diorama_ground.gd")

var _failed := 0


func _check(truth: bool, what: String) -> void:
	if not truth:
		_failed += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var marks := Marks.new()
	get_root().add_child(marks)
	marks.print_at(Vector3.ZERO, 0.0, "sand")
	marks.print_at(Vector3.ZERO, 0.0, "rock")
	marks.print_at(Vector3.ZERO, 0.0, "wet")
	_check(marks.count().x == 2, "sand and wet take a print, rock takes none")
	marks.advance(10.0, true)
	_check(marks.count().x == 1, "rain washes the wet one first")
	marks.advance(100.0, false)
	_check(marks.count().x == 0, "all fade")
	var made: Array[String] = []
	var make := func(kind: String) -> Node3D:
		made.append(kind)
		return Node3D.new()
	var leaves := {"a": "scrap"}
	for act in ["", "a", "a", "", "b", ""]:
		marks.acting(act, Vector3.ONE, leaves, make)
	_check(made == ["scrap"] and marks.count().y == 1, "one leftover, when the act ends")
	marks.advance(Marks.LEFT_FOR + 1.0, false)
	_check(marks.count().y == 0, "the leftover goes")
	# Hand placed scenery comes out where the rule says.
	var look: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/diorama_look.json"))
	var by_hand := 0
	for rule in look.scatter:
		_check(look.kinds.has(rule.kind), "a kind for %s" % rule.kind)
		by_hand += rule.get("spots", []).size()
	for kind in look.kinds.values():
		for path in kind.get("models", []):
			_check(ResourceLoader.exists(path), path)
	_check(by_hand > 20, "spots are there")
	print(("PASS" if _failed == 0 else "FAIL") + " diorama_marks_test")
	quit(mini(_failed, 1))
