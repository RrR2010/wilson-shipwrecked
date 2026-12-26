class_name RunSaveService
extends RefCounted

## A current run as the text of a save, and back. The text holds the owners, the
## action executions and the session (AutonomyComposition.session_state), so the
## loaded run goes on exactly as the saved one would have. Any save writer uses
## this; the text itself is SaveTextCodec's.
##
## Loading takes two calls, because the host builds the composition with its own
## ports in between: read(), then resume() on the new composition.

const SaveTextCodec = preload("res://src/infrastructure/persistence/save_text_codec.gd")
const SimulationSnapshotService = preload("res://src/infrastructure/persistence/simulation_snapshot_service.gd")
const ActionExecutionSnapshotService = preload("res://src/infrastructure/persistence/action_execution_snapshot_service.gd")
const RunRuntimeRestoreService = preload("res://src/infrastructure/persistence/run_runtime_restore_service.gd")
const DomainValueCodec = preload("res://src/infrastructure/persistence/domain_value_codec.gd")

const VERSION := 1

var _codec = DomainValueCodec.new()


## `run_profile_snapshot` and `director_player_snapshot` come from their own
## services and are kept together or not at all.
func write(owners, action_execution, composition, run_profile_snapshot: Dictionary = {}, director_player_snapshot: Dictionary = {}) -> String:
	var session: Dictionary = composition.session_state()
	var motion: Dictionary = session["motion"]
	session["motion"] = {
		"status": motion["status"],
		"target": null if motion["target"] == null else _codec.encode(motion["target"]),
		"point": _pair(motion["point"]),
	}
	# Only a port that walks around things has a route.
	if motion.has("route"):
		session["motion"]["route"] = Array(motion["route"]).map(_pair)
		session["motion"]["goal"] = _pair(motion["goal"])
	return SaveTextCodec.encode({
		"version": VERSION,
		"simulation": SimulationSnapshotService.new().capture_owners(owners),
		"actions": ActionExecutionSnapshotService.new().capture(action_execution),
		"session": session,
		"run_profile": run_profile_snapshot,
		"director_player": director_player_snapshot,
	})


## {result (RunRuntimeRestoreResult), session (for resume)}.
func read(text: String, content) -> Dictionary:
	var document = SaveTextCodec.decode(text)
	assert(document is Dictionary and document.get("version") == VERSION, "Unsupported run save")
	return {
		"result": RunRuntimeRestoreService.new().restore(
			document["simulation"], document["actions"], content, document["run_profile"], document["director_player"]
		),
		"session": document["session"],
	}


func resume(composition, session: Dictionary) -> void:
	var state := session.duplicate()
	var motion: Dictionary = session["motion"]
	state["motion"] = {
		"status": motion["status"],
		"target": null if motion["target"] == null else _codec.decode(motion["target"]),
		"point": _vector(motion["point"]),
	}
	if motion.has("route"):
		state["motion"]["route"] = PackedVector2Array(motion["route"].map(_vector))
		state["motion"]["goal"] = _vector(motion["goal"])
	composition.restore_session_state(state)


static func _pair(point):
	return null if point == null else [point.x, point.y]


static func _vector(pair):
	return null if pair == null else Vector2(pair[0], pair[1])
