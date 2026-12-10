class_name DockingController
extends Node

@export var max_distance: float = 0.28
@export var max_angle_degrees: float = 8.0
@export var max_relative_speed: float = 0.32
@export var max_relative_spin: float = 0.22

var distance: float
var angle: float
var speed: float
var spin: float
var port_a: DockingPort
var port_b: DockingPort


func measure(first: SpaceModule, second: SpaceModule) -> void:
	port_a = null
	port_b = null
	distance = INF
	for candidate_a: DockingPort in first.ports:
		for candidate_b: DockingPort in second.ports:
			if candidate_a.connector != candidate_b.connector:
				continue
			var gap: float = candidate_a.global_position.distance_to(candidate_b.global_position)
			if gap < distance:
				distance = gap
				port_a = candidate_a
				port_b = candidate_b
	if port_a == null:
		return
	var desired: Basis = mating_transform().basis
	angle = rad_to_deg(desired.get_rotation_quaternion().angle_to(
		port_b.global_basis.get_rotation_quaternion()))
	speed = (first.velocity_at(port_a.global_position) - second.velocity_at(port_b.global_position)).length()
	spin = (first.angular_velocity - second.angular_velocity).length()


func rejection() -> String:
	if port_a == null:
		return "Sem portas compatíveis"
	if distance > max_distance:
		return "Aproxime as portas laterais"
	if angle > max_angle_degrees:
		return "Alinhe a orientação das portas"
	if speed > max_relative_speed or spin > max_relative_spin:
		return "Reduza o movimento relativo"
	return ""


func mating_transform() -> Transform3D:
	# +Z de cada porta aponta para fora. Os dois +Y devem coincidir.
	return port_a.global_transform * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)


func connect_modules(first: SpaceModule, second: SpaceModule) -> String:
	measure(first, second)
	var reason: String = rejection()
	if not reason.is_empty():
		return reason

	var aligned: Transform3D = mating_transform() * port_b.transform.affine_inverse()
	if not correction_is_clear(first, second, aligned):
		return "Trajetória de encaixe obstruída"

	var combined_mass: float = first.mass + second.mass
	var old_center: Vector3 = (first.world_center() * first.mass +
		second.world_center() * second.mass) / combined_mass
	var new_second_center: Vector3 = aligned * second.center_of_mass
	var new_center: Vector3 = (first.world_center() * first.mass +
		new_second_center * second.mass) / combined_mass
	var linear_momentum: Vector3 = first.mass * first.linear_velocity + second.mass * second.linear_velocity
	var angular_momentum: Vector3 = (
		first.inertia.x * first.angular_velocity + second.inertia.x * second.angular_velocity
		+ (first.world_center() - old_center).cross(first.mass * first.linear_velocity)
		+ (second.world_center() - old_center).cross(second.mass * second.linear_velocity)
	)
	# Após o encaixe, os eixos principais coincidem e os centros ficam sobre X.
	var separation: float = first.world_center().distance_to(new_second_center)
	var transverse: float = (first.mass * second.mass / combined_mass) * separation * separation
	var combined_inertia: Vector3 = first.inertia + second.inertia + Vector3(0, transverse, transverse)
	var angular_velocity: Vector3 = first.global_basis * (
		(first.global_basis.transposed() * angular_momentum) / combined_inertia
	)

	# As formas precisam ser filhas diretas do corpo composto.
	second.collision_layer = 0
	second.collision_mask = 0
	for node: Node in second.get_children():
		var part := node as Node3D
		var local: Transform3D = first.global_transform.affine_inverse() * aligned * part.transform
		part.reparent(first, false)
		part.transform = local
	first.walls.append_array(second.walls)
	first.ports.clear()
	second.queue_free()
	first.mass = combined_mass
	first.center_of_mass = first.to_local(new_center)
	first.inertia = combined_inertia
	first.linear_velocity = linear_momentum / combined_mass
	first.angular_velocity = angular_velocity
	first.designation = "Estrutura acoplada"
	return ""


func correction_is_clear(first: SpaceModule, second: SpaceModule, aligned: Transform3D) -> bool:
	var space: PhysicsDirectSpaceState3D = first.get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.exclude = [first.get_rid(), second.get_rid()]
	query.collision_mask = 3
	var normal: Vector3 = port_a.global_basis.z
	var face: Vector3 = port_a.global_position - normal * SpaceModule.PORT_GAP * 0.5
	var previous: Transform3D = second.global_transform
	# Amostra a rotação e varre a translação entre amostras. O pequeno
	# ajuste é recusado se o envelope de B cruzar o plano da face de A.
	for step: int in range(9):
		var sample: Transform3D = second.global_transform.interpolate_with(aligned, float(step) / 8.0)
		var projected: Vector3 = (sample.basis.transposed() * normal).abs()
		var radius: float = SpaceModule.HALF_SIZE * (projected.x + projected.y + projected.z)
		if (sample.origin - face).dot(normal) < radius - 0.002:
			return false
		for wall: CollisionShape3D in second.walls:
			query.shape = wall.shape
			query.transform = sample * wall.transform
			if not space.intersect_shape(query, 1).is_empty():
				return false
			query.transform.origin = (previous * wall.transform).origin
			query.motion = (sample * wall.transform).origin - query.transform.origin
			if not query.motion.is_zero_approx() and space.cast_motion(query)[0] < 1.0:
				return false
			query.motion = Vector3.ZERO
		previous = sample
	return true
