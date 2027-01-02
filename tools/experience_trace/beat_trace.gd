extends SceneTree

## What a viewer of a scene sees, beat by beat: each act, walk, moment and reaction drawn,
## with the feelings behind it, what he holds and how far he is from what it is about.
## Needs no renderer.
##   <godot> --headless --path . --script res://tools/experience_trace/beat_trace.gd -- --scene=<scene.tscn> [--seconds=180] [--seed=1] [--pack=...] [--variant=...]


func _initialize() -> void:
	var options := {"scene": "", "seconds": "180"}
	for argument in OS.get_cmdline_user_args():
		var pair := argument.trim_prefix("--").split("=")
		if pair.size() == 2:
			options[pair[0]] = pair[1]
	_trace(options)


func _trace(options: Dictionary) -> void:
	await process_frame
	var scene = load(options.scene).instantiate()
	root.add_child(scene)
	scene.set_process(false)
	var last := ""
	while scene.view.seconds < float(options.seconds):
		scene.step_now()
		var view: Dictionary = scene.view
		var beat := beat_of(view)
		var events: Array = view.events.filter(func(one): return one.own or one.upon_him).map(func(one): return one.event)
		if beat != last or not events.is_empty():
			print("%6.1f  %-34s %-22s events %s  holds %s  feels %s  why %s" % [view.seconds, beat, scene.figure.playing, events, held(view), felt(view), why(view)])
		last = beat
	quit(0)


static func beat_of(view: Dictionary) -> String:
	if not view.doing.is_empty():
		return "act %s %s%s" % [view.doing.act, view.doing.target, distance(view, view.doing.target)]
	if not view.moment.is_empty():
		return "moment %s %s" % [view.moment.kind, view.moment.target]
	if view.way.size() > 1:
		return "walk to %s %s" % [view.why.get("act", ""), view.why.get("about", []).map(func(one): return one.values()[0])]
	return "stands"


static func distance(view: Dictionary, target: String) -> String:
	return "" if not view.things.has(target) else " at %.1f m" % view.things[target].at.distance_to(view.at)


static func held(view: Dictionary) -> Array:
	return view.things.keys().filter(func(id): return view.things[id].shows == &"hand")


static func felt(view: Dictionary) -> String:
	var parts: Array = []
	for name in view.feelings:
		if view.affect.get(name, 0.0) > 0.1:
			parts.append("%s %.2f (%s)" % [name, view.affect[name], view.feelings[name].about])
	return ", ".join(parts)


static func why(view: Dictionary) -> String:
	return ", ".join(view.why.get("reasons", []).map(func(one): return "%s:%s %.2f" % [one.term, one.key, one.value]))
