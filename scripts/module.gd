class_name SpaceModule
extends RigidBody3D

const HALF_SIZE: float = 1.8
const WALL: float = 0.18
const PORT_GAP: float = 0.06

@export var half_size: float = HALF_SIZE
@export var grid_resolution: int = 12
@export var grid_step: float = 0.25
@export var construction_enabled: bool = false
@export var designation: String = "Módulo"
@export var accent: Color = Color("#62e8e1")

var ports: Array[DockingPort] = []
var walls: Array[CollisionShape3D] = []
var surfaces: Array[ModuleSurface] = []
var equipment: Array[InstalledEquipment] = []
# Cada casco mantém massa e pose no referencial do corpo composto.
var hull_mass: Array[float] = []
var hull_inertia: Array[Vector3] = []
var hull_frames: Array[Transform3D] = []


func _ready() -> void:
	hull_mass.append(mass)
	hull_inertia.append(Vector3.ONE * mass * (5.0 / 18.0) * pow(2.0 * half_size - WALL, 2))
	hull_frames.append(Transform3D.IDENTITY)
	refresh_mass()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = accent.darkened(0.55)
	metal.metallic = 0.4
	var trim := StandardMaterial3D.new()
	trim.albedo_color = accent
	trim.emission_enabled = true
	trim.emission = accent * 0.4
	var length: float = half_size * 2.0
	var face: float = half_size - WALL * 0.5
	var opening: float = 2.24
	var rim: float = (length - opening) * 0.5
	var rim_center: float = (length + opening) * 0.25 - WALL * 0.5
	for side: float in [-1.0, 1.0]:
		add_wall(Vector3(side * face, 0, 0), Vector3(WALL, length, length), metal)
		add_wall(Vector3(0, side * face, 0), Vector3(length - 2.0 * WALL, WALL, length), metal)
		add_wall(Vector3(side * rim_center, 0, face), Vector3(rim - WALL, opening, WALL), metal)
		add_wall(Vector3(0, side * rim_center, face), Vector3(length - 2.0 * WALL, rim - WALL, WALL), metal)
		add_mesh(Vector3(side * (opening * 0.5 + 0.045), 0, half_size + 0.012), Vector3(0.09, opening + 0.18, 0.024), trim)
		add_mesh(Vector3(0, side * (opening * 0.5 + 0.045), half_size + 0.012), Vector3(opening, 0.09, 0.024), trim)
		add_port(side, trim)
	add_wall(Vector3(0, 0, -face), Vector3(length - 2.0 * WALL, length - 2.0 * WALL, WALL), metal)
	for side: float in [-1.0, 1.0]:
		add_mesh(Vector3(side * 1.25, 0, -half_size + WALL + 0.018), Vector3(0.06, 2.3, 0.036), trim)

	var label := Label3D.new()
	label.text = designation
	label.font_size = 84
	label.pixel_size = 0.005
	label.modulate = accent
	label.position = Vector3(0, (opening * 0.5 + half_size) * 0.5, half_size + 0.04)
	add_child(label)
	if construction_enabled:
		for axis: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN,
				Vector3.BACK, Vector3.FORWARD]:
			for exterior: bool in [true, false]:
				var surface := ModuleSurface.new()
				surface.configure(StringName("%s/%s/%s" % [name, axis, exterior]),
					axis, half_size, WALL, exterior, grid_resolution, grid_step, walls)
				surfaces.append(surface)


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
	port.position = Vector3(side * (half_size + PORT_GAP * 0.5), 0, 0)
	port.rotation.y = side * PI * 0.5
	add_child(port)
	ports.append(port)
	for y: float in [-0.53, 0.53]:
		add_mesh(Vector3(side * (half_size + 0.009), y, 0), Vector3(0.018, 0.065, 1.1), material)
	for z: float in [-0.53, 0.53]:
		add_mesh(Vector3(side * (half_size + 0.009), 0, z), Vector3(0.018, 1.0, 0.065), material)


func world_center() -> Vector3:
	return to_global(center_of_mass)


func velocity_at(point: Vector3) -> Vector3:
	return linear_velocity + angular_velocity.cross(point - world_center())


func shape_node(index: int) -> CollisionShape3D:
	return shape_owner_get_owner(shape_find_owner(index)) as CollisionShape3D


func surface_at(wall: CollisionShape3D, normal: Vector3) -> ModuleSurface:
	var local_normal: Vector3 = global_basis.transposed() * normal
	for surface: ModuleSurface in surfaces:
		if surface.frame.basis.z.dot(local_normal) > 0.999 and wall in surface.supports:
			return surface
	return null


func install(item: EquipmentDefinition, face: ModuleSurface, anchor: Vector2i,
		turns: int) -> InstalledEquipment:
	if face not in surfaces or item.exterior != face.exterior:
		return null
	var size: Vector2i = item.rotated_size(turns)
	if not face.available(anchor, size):
		return null
	var pose: Transform3D = face.placement(anchor, size, turns, item.depth)
	if not placement_clear(global_transform * pose, item.box_size(face.step)):
		return null
	var part := InstalledEquipment.new()
	part.configure(item, face, anchor, turns)
	add_child(part)
	equipment.append(part)
	face.mark(anchor, size, part.get_instance_id())
	refresh_mass()
	return part


func remove_equipment(part: InstalledEquipment) -> void:
	if not equipment.has(part):
		return
	part.surface.mark(part.anchor, part.footprint, 0)
	equipment.erase(part)
	remove_child(part)
	part.queue_free()
	refresh_mass()


func placement_clear(pose: Transform3D, size: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var shape := BoxShape3D.new()
	# Tolerância de 1 mm por lado permite contato de base e células contíguas.
	shape.size = size - Vector3.ONE * 0.002
	query.shape = shape
	query.transform = pose
	query.collision_mask = 3
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func refresh_mass() -> void:
	var origin_velocity: Vector3 = velocity_at(global_position)
	var total: float = 0.0
	var weighted: Vector3 = Vector3.ZERO
	for i: int in range(hull_mass.size()):
		total += hull_mass[i]
		weighted += hull_frames[i].origin * hull_mass[i]
	for part: InstalledEquipment in equipment:
		total += part.definition.mass
		weighted += part.position * part.definition.mass
	var center: Vector3 = weighted / total
	var moment: Vector3 = Vector3.ZERO
	for i: int in range(hull_mass.size()):
		moment += hull_inertia[i] + parallel_axis(hull_frames[i].origin - center, hull_mass[i])
	for part: InstalledEquipment in equipment:
		var size: Vector3 = (part.shape as BoxShape3D).size
		var local_moment: Vector3 = parallel_axis(size, part.definition.mass / 12.0)
		var axes: Basis = part.basis
		moment += (axes.x * axes.x) * local_moment.x + (axes.y * axes.y) * local_moment.y
		moment += (axes.z * axes.z) * local_moment.z
		moment += parallel_axis(part.position - center, part.definition.mass)
	mass = total
	center_of_mass = center
	inertia = moment
	linear_velocity = origin_velocity + angular_velocity.cross(global_basis * center)


static func parallel_axis(offset: Vector3, weight: float) -> Vector3:
	return weight * (Vector3.ONE * offset.length_squared() - offset * offset)


func angular_momentum() -> Vector3:
	return global_basis * (inertia * (global_basis.transposed() * angular_velocity))
