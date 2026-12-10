class_name SpaceModule
extends RigidBody3D

const HALF_SIZE: float = 1.8
const WALL: float = 0.18
const PORT_GAP: float = 0.06

@export var designation: String = "Módulo"
@export var accent: Color = Color("#62e8e1")

var ports: Array[DockingPort] = []
var walls: Array[CollisionShape3D] = []


func _ready() -> void:
	# Inércia explícita aproximada de uma casca cúbica delgada e uniforme.
	inertia = Vector3.ONE * mass * (5.0 / 18.0) * pow(2.0 * HALF_SIZE - WALL, 2)
	var metal := StandardMaterial3D.new()
	metal.albedo_color = accent.darkened(0.55)
	metal.metallic = 0.4
	var trim := StandardMaterial3D.new()
	trim.albedo_color = accent
	trim.emission_enabled = true
	trim.emission = accent * 0.4
	var length: float = HALF_SIZE * 2.0
	var face: float = HALF_SIZE - WALL * 0.5
	var opening: float = 2.24
	var rim: float = (length - opening) * 0.5
	var rim_center: float = (length + opening) * 0.25 - WALL * 0.5
	for side: float in [-1.0, 1.0]:
		add_wall(Vector3(side * face, 0, 0), Vector3(WALL, length, length), metal)
		add_wall(Vector3(0, side * face, 0), Vector3(length - 2.0 * WALL, WALL, length), metal)
		add_wall(Vector3(side * rim_center, 0, face), Vector3(rim - WALL, opening, WALL), metal)
		add_wall(Vector3(0, side * rim_center, face), Vector3(length - 2.0 * WALL, rim - WALL, WALL), metal)
		add_mesh(Vector3(side * (opening * 0.5 + 0.045), 0, HALF_SIZE + 0.012), Vector3(0.09, opening + 0.18, 0.024), trim)
		add_mesh(Vector3(0, side * (opening * 0.5 + 0.045), HALF_SIZE + 0.012), Vector3(opening, 0.09, 0.024), trim)
		add_port(side, trim)
	add_wall(Vector3(0, 0, -face), Vector3(length - 2.0 * WALL, length - 2.0 * WALL, WALL), metal)
	for side: float in [-1.0, 1.0]:
		add_mesh(Vector3(side * 1.25, 0, -HALF_SIZE + WALL + 0.018), Vector3(0.06, 2.3, 0.036), trim)

	var label := Label3D.new()
	label.text = designation
	label.font_size = 84
	label.pixel_size = 0.005
	label.modulate = accent
	label.position = Vector3(0, 1.46, HALF_SIZE + 0.04)
	add_child(label)


func add_wall(center: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
	var wall := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	wall.shape = box
	wall.position = center
	add_child(wall)
	walls.append(wall)
	add_mesh(center, size, material)


func add_mesh(center: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
	var visual := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	visual.mesh = box
	visual.material_override = material
	visual.position = center
	add_child(visual)


func add_port(side: float, material: StandardMaterial3D) -> void:
	var port := DockingPort.new()
	port.name = "PortaPositiva" if side > 0.0 else "PortaNegativa"
	port.position = Vector3(side * (HALF_SIZE + PORT_GAP * 0.5), 0, 0)
	port.rotation.y = side * PI * 0.5
	add_child(port)
	ports.append(port)
	for y: float in [-0.53, 0.53]:
		add_mesh(Vector3(side * (HALF_SIZE + 0.009), y, 0), Vector3(0.018, 0.065, 1.1), material)
	for z: float in [-0.53, 0.53]:
		add_mesh(Vector3(side * (HALF_SIZE + 0.009), 0, z), Vector3(0.018, 1.0, 0.065), material)


func world_center() -> Vector3:
	return to_global(center_of_mass)


func velocity_at(point: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(point - world_center())
