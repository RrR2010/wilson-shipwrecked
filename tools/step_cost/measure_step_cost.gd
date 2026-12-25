extends SceneTree

## Prints the work per simulation step of one content pack:
##   godot --headless --path . --script res://tools/step_cost/measure_step_cost.gd -- <pack> [steps] [seed]
## The counts repeat exactly; the wall time depends on the machine.

const Probe = preload("res://tools/step_cost/step_cost_probe.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("Usage: -- <content pack path> [steps] [seed]")
		quit(1)
		return
	var steps := int(args[1]) if args.size() > 1 else 100
	var run_seed := int(args[2]) if args.size() > 2 else 1
	var result: Dictionary = Probe.measure(args[0], run_seed, steps)
	if result.is_empty():
		push_error("Could not run %s" % args[0])
		quit(1)
		return
	print("entities %d, beliefs %d, steps %d, seed %d" % [result.entities, result.beliefs, steps, run_seed])
	var names: Array = result.counts.keys()
	names.sort_custom(func(a, b): return String(a) < String(b))
	for name in names:
		print("%-20s %10d  %10.1f per step" % [name, result.counts[name], result.counts[name] / float(steps)])
	print("wall %.1f ms per step (this machine)" % result.msec_per_step)
	quit()
