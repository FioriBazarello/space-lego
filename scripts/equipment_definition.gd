class_name EquipmentDefinition
extends Resource

@export var title: String
@export var footprint: Vector2i
@export var depth: float
@export var mass: float
@export var thrust: float
@export var exterior: bool
@export var color: Color


func rotated_size(turns: int) -> Vector2i:
	return footprint if turns % 2 == 0 else Vector2i(footprint.y, footprint.x)


func box_size(step: float) -> Vector3:
	return Vector3(footprint.x * step, footprint.y * step, depth)
