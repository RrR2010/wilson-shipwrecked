class_name PlaceDefinition
extends "res://src/domain/content/content_definition.gd"

const DomainId = preload("res://src/domain/core/domain_id.gd")

## A region with a point, and the regions that border it. The region is the truth
## of where a thing is; points only serve distance and sight. A border authored
## on one side holds for both.

var id: DomainId
var point: Vector2
var neighbours: Array[StringName] = []
## What is well seen from here, by the names acts ask for (ActionDefinition.overlooks).
var overlooks: Array[StringName] = []
## Weather condition or protection name -> the share of it that a roof over the place
## keeps off, 0 to 1.
var shelters: Dictionary = {}


func _init(p_id: DomainId, p_point: Vector2, p_neighbours: Array = []) -> void:
	assert(p_id != null, "PlaceDefinition requires PlaceId")
	p_id.assert_kind(DomainId.Kind.PLACE)
	assert(p_point.is_finite(), "PlaceDefinition requires a finite point")
	id = p_id
	point = p_point
	neighbours.assign(p_neighbours)


func stable_key() -> String:
	return id.sort_key()


func describe() -> Dictionary:
	return {"id": id.sort_key(), "point": [point.x, point.y], "neighbours": neighbours.duplicate()}
