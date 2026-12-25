class_name SimulationSnapshotBootstrapDecoder
extends RefCounted

const NeedSet = preload("res://src/domain/content/need_set.gd")
const DomainValueCodec = preload("res://src/infrastructure/persistence/domain_value_codec.gd")
const SimulationBootstrapDefinition = preload("res://src/application/bootstrap/simulation_bootstrap_definition.gd")
const SimulationOwnerSections = preload("res://src/infrastructure/persistence/simulation_owner_sections.gd")

## Persistence-facing decoder from schema DTOs into the application bootstrap
## contract. Snapshot schema/codec concerns stay here; owner construction stays in
## SimulationOwnerBootstrapper.

var _codec

func _init(codec = null) -> void:
	_codec = codec if codec != null else DomainValueCodec.new()

## `context` receives what the bootstrapper takes beside the definition
## ("run_random").
func decode(snapshot: Dictionary, need_set = null, context: Dictionary = {}) -> SimulationBootstrapDefinition:
	var wilson_record = snapshot.get("wilson_world")
	assert(wilson_record is Dictionary and wilson_record.has("place_id"), "Snapshot missing Wilson world state")
	var definition = SimulationBootstrapDefinition.new(_codec.decode(wilson_record["place_id"]))
	context["needs"] = need_set if need_set != null else NeedSet.core()
	for section in SimulationOwnerSections.all():
		section.decode.call(snapshot, definition, _codec, context)
	definition.validate()
	return definition
