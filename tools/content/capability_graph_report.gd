extends SceneTree

# Read-only derived capability/interaction report for a content pack (#155, build step 18).
#
#   godot --headless --path . --script tools/content/capability_graph_report.gd -- --pack=res://path/pack.json [--strict]
#
# Prints one FLAG line per finding and a summary. Exit 0 normally; with --strict, exit 1
# when any flag is raised. A pack with composition also prints what its forms,
# materials, states, stimuli, rules and effects connect (EDGE, REACH) and what nothing
# uses (NOTICE); those never fail --strict. Exit 2 for usage errors, 3 when the pack does not load.
# Changes no simulation state.

const ContentPackLoader = preload("res://src/infrastructure/content_loading/content_pack_loader.gd")
const CompositionReport = preload("res://src/domain/composition/composition_report.gd")
const CapabilityInteractionReport = preload("res://src/domain/content/capability_interaction_report.gd")


func _init() -> void:
	var pack_path := ""
	var strict := false
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--pack="):
			pack_path = argument.trim_prefix("--pack=")
		elif argument == "--strict":
			strict = true
	if pack_path.is_empty():
		print("USAGE: -- --pack=<res:// or absolute path to content JSON> [--strict]")
		quit(2)
		return

	var text := FileAccess.get_file_as_string(pack_path)
	if text.is_empty():
		print("ERROR cannot read %s" % pack_path)
		quit(3)
		return
	var loaded = ContentPackLoader.new().load_json(text)
	if not loaded.ok:
		print("ERROR content does not load: %s %s" % [String(loaded.code), str(loaded.diagnostics)])
		quit(3)
		return

	var report: Dictionary = CapabilityInteractionReport.analyse(loaded.value)
	for flag in report.flags:
		print("FLAG %s %s: %s" % [flag.kind, flag.subject, flag.detail])
	var counts: Dictionary = report.counts
	print("SUMMARY flags=%d entities=%d transformations=%d sites=%d nodes=%d edges=%d isolated=%d reserved_awaiting_consumer=%d unanalysed_sites=%d" % [
		report.flags.size(), counts.entities, counts.transformations, counts.sites, counts.nodes, counts.edges,
		counts.isolated_entities, counts.reserved_awaiting_consumer, counts.unanalysed_sites,
	])
	var composed: Dictionary = CompositionReport.analyse(loaded.value)
	if loaded.value.composition != null:
		for edge in composed.edges:
			print("EDGE %s" % edge)
		for item in composed.reach:
			print("REACH %s: %s" % [item, ", ".join(composed.reach[item])])
		for notice in composed.notices:
			print("NOTICE %s" % notice)
		print("COMPOSITION edges=%d notices=%d form_material_pairs=%d" % [composed.edges.size(), composed.notices.size(), composed.admitted])
	print("NOT_EVALUATED %s" % ", ".join(report.not_evaluated))
	quit(1 if strict and not report.flags.is_empty() else 0)
