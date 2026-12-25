extends "res://tests/headless/support/emotion_case.gd"

## Shared setup of the theft and suspicion tests.

const AssociationImpact = preload("res://src/domain/cognition/association_impact.gd")
const DomainId = preload("res://src/domain/core/domain_id.gd")
const RuntimeWorldRef = preload("res://src/domain/core/runtime_world_ref.gd")

const THEFT_FIXTURE := "res://tests/headless/fixtures/theft_island.json"


func _fixture() -> String:
	return THEFT_FIXTURE


func _entity(id: String) -> RefCounted:
	return RuntimeWorldRef.entity(DomainId.entity(StringName(id)))


func _place_of(rig, id: String) -> String:
	return String(rig.owners.entities.get_entity(DomainId.entity(StringName(id))).place_id.value)


func _holder(rig, id: String) -> String:
	for relation in rig.runtime.world_query.find_relations(DomainId.relation_type(&"held_by"), _entity(id)):
		return "wilson" if relation.object.equals(RuntimeWorldRef.wilson()) else String(relation.object.id.value)
	return ""


func _care_about(rig, id: String) -> void:
	rig.owners.associations.apply_impact(AssociationImpact.new(_entity(id), 0.6, 0.8, 1.0, &"setup"))


func _walk(rig, place: String) -> void:
	rig.owners.wilson_world_state.move_to(DomainId.place(StringName(place)))


func _steps(rig, count: int) -> void:
	for index in range(count):
		rig.clock = 1
		rig.step()


## Wilson sees the beach, leaves, the thief acts, and he comes back to look.
func _unseen_theft(rig) -> void:
	_look(rig)
	_walk(rig, "grove")
	_steps(rig, 24)
	_walk(rig, "beach")
	_steps(rig, 2)
