extends SceneTree

## The air of the island without a renderer: the shore and the crowns are laid, waves,
## leaves and breeze come and go within their limit, a pause holds them, and each moment
## leaves its mark.

const Effects = preload("res://src/infrastructure/presentation/effects/diorama_effects.gd")
const Flecks = preload("res://src/infrastructure/presentation/effects/flecks.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	var effects := Effects.new()
	var air = effects.air
	root.add_child(effects)
	air.set_process(false)
	var square := PackedVector2Array([Vector2(-6, -6), Vector2(6, -6), Vector2(6, 6), Vector2(-6, 6)])
	air.lay(square, [{"kind": "tree", "point": Vector2.ZERO, "size": 1.0}, {"kind": "no_such_kind", "point": Vector2.ZERO, "size": 1.0}], -0.2)
	_expect(air.shore.size() > 20 and air.crowns.size() == 1, "shore and one crown are laid")
	_expect(Array(air.shore).all(func(point): return absf(point.x) > 6.0 or absf(point.z) > 6.0), "waves break out at sea")
	effects.weather(false, 0.0, Vector3.ZERO, 1.0)
	for step in 600:
		air.tick(0.05)
		if air.count() > Flecks.MOST:
			break
	var busy: int = air.count()
	_expect(busy > 0 and busy <= Flecks.MOST, "the air is busy, within its limit: %d" % busy)
	air.tick(0.0)
	_expect(air.count() == busy, "a pause holds everything")
	for kind in ["wonder", "idea", "surprise"]:
		var before: int = air.count()
		air.moment(kind, Vector3(0, 2, 0))
		_expect(air.count() > before, "%s leaves a mark" % kind)
	var marks: int = air.count()
	air.moment("watch", Vector3.ZERO)
	_expect(air.count() == marks, "an ordinary moment leaves none")
	air.moment("fear", Vector3.ZERO)
	air.tick(0.02)
	_expect(air.tremor() != 0.0, "a fright shakes him")
	air.tick(1.0)
	_expect(air.tremor() == 0.0, "and it passes")
	_marks_what_became_of_things(air)
	effects.free()
	for failure in _failures:
		push_error(failure)
	print("PASS island_air_test" if _failures.is_empty() else "FAIL island_air_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


func _marks_what_became_of_things(air) -> void:
	var ground := func(point: Vector2) -> Vector3: return Vector3(point.x, 0.0, point.y)
	var thing := func(kind: String, wet := false, quantity = null) -> Dictionary:
		return {"kind": kind, "at": Vector2.ZERO, "shows": &"ground", "wet": wet, "quantity": quantity}
	var cases := {
		"a thing left in pieces": [{"a": thing.call("whole")}, {"b": thing.call("half"), "c": thing.call("half")}],
		"a thing turned into another": [{"a": thing.call("whole")}, {"a": thing.call("half")}],
		"a wet thing dried": [{"a": thing.call("cloth", true)}, {"a": thing.call("cloth")}],
		"a mushroom sprouted": [{"a": thing.call("cloth")}, {"a": thing.call("cloth"), "b": thing.call("mushroom")}],
		"roots came back": [{"a": thing.call("root_patch", false, 0)}, {"a": thing.call("root_patch", false, 2)}],
	}
	for what in cases:
		air.tick(5.0)
		var before: int = air.count()
		air.changes(cases[what][0], cases[what][1], ground)
		_expect(air.count() > before, "%s leaves a mark" % what)
	air.tick(5.0)
	var quiet: int = air.count()
	air.changes({}, {"a": thing.call("mushroom")}, ground)
	air.changes({"a": thing.call("cloth")}, {"a": thing.call("cloth")}, ground)
	_expect(air.count() == quiet, "the first picture and an unchanged one leave none")


func _expect(held: bool, what: String) -> void:
	if not held:
		_failures.append(what)
