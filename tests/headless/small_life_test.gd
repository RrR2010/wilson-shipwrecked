extends SceneTree

## Fireflies, butterflies and fish without a renderer: each comes out at its own hour,
## fireflies only at night and one by one, falling water hides what flies, a paused game
## holds still and nobody crowds him.

const SmallLife = preload("res://src/infrastructure/presentation/effects/small_life.gd")

var _failures: Array[String] = []


func _initialize() -> void:
	await process_frame
	var life := SmallLife.new()
	root.add_child(life)
	for x in 8:
		life.perches.append(Vector3(x - 4.0, 0.5, 2.0))
		life.shallows.append(Vector3(x - 4.0, -0.18, 9.0))
	life.tick(0.1, Vector3.ZERO, Vector3.ZERO, &"night", false)
	_expect(_out(life) <= 1, "the night begins with next to none")
	for step in 140:
		life.tick(0.1, Vector3.ZERO, Vector3.ZERO, &"night", false)
	_expect(_out(life) > 4 and _out(life) < life._flies.size(), "halfway, only some are out")
	_run(life, &"night", false)
	_expect(_out(life) == life._flies.size() and life.presence.butterflies == 0.0, "then all of them, and fireflies only")
	_expect(life._lamps.all(func(lamp): return lamp.visible), "and they light the ground")
	for step in 16:
		life.tick(0.1, Vector3.ZERO, Vector3.ZERO, &"night", true)
	_expect(_out(life) == 0, "falling water puts them out at once")
	for hour: StringName in [&"dusk", &"dawn"]:
		_run(life, hour, false)
		_expect(_out(life) == 0, "none at %s" % hour)
	_run(life, &"day", false)
	_expect(life.presence.fireflies == 0.0 and life.presence.butterflies == 1.0, "day brings butterflies only")
	_expect(life._wings.all(func(wing): return wing.node.visible), "all of them show")
	_expect(life._wings.all(func(wing): return Vector2(wing.node.position.x, wing.node.position.z).length() > SmallLife.PERSONAL - 0.01), "none inside his space")
	_run(life, &"day", true)
	_expect(life.presence.butterflies == 0.0, "falling water hides them")
	var held: Vector3 = life._wings[0].node.position
	life.tick(0.0, Vector3.ZERO, Vector3.ZERO, &"day", true)
	_expect(life._wings[0].node.position == held, "a paused game holds them")
	_expect(life._schools.all(func(school): return school.home != Vector3.INF), "every school finds water")
	life.tick(0.1, Vector3(500, 0, 500), Vector3(500, 0, 500), &"night", false)
	_expect(life._flies.all(func(fly): return fly.home.distance_to(Vector3(500, 0, 500)) < 20.0), "they move home with the eye")
	for failure in _failures:
		push_error(failure)
	print("PASS small_life_test" if _failures.is_empty() else "FAIL small_life_test: %d failure(s)" % _failures.size())
	quit(0 if _failures.is_empty() else 1)


## Fireflies that show.
func _out(life) -> int:
	return life._flies.filter(func(fly): return fly.shown > 0.0).size()


## Forty seconds in small steps, enough for any fade to finish.
func _run(life, daylight: StringName, falls: bool) -> void:
	for step in 400:
		life.tick(0.1, Vector3.ZERO, Vector3.ZERO, daylight, falls)


func _expect(condition: bool, what: String) -> void:
	if not condition:
		_failures.append(what)
