extends Node3D

@export var ship_enabled: bool = false

@export var interaction_range: float = 9.0
@export var point_force: float = 24.0
@export var maneuver_force: float = 14.0
@export var maneuver_torque: float = 20.0
@export var linear_brake_gain: float = 5.0
@export var angular_brake_gain: float = 6.0

@onready var astronaut: AstronautController = $Astronaut
@onready var first: SpaceModule = $ModuloA
@onready var second: SpaceModule = $ModuloB
@onready var docking: DockingController = $Docking
@onready var state_label: Label = $HUD/Margens/Coluna/Cabecalho/Estado
@onready var dock_label: Label = $HUD/Margens/Coluna/Rodape/Diagnostico
@onready var reticle: Label = $HUD/Mira

var bodies: Array[SpaceModule] = []
var ship: ShipControls
var hit: Dictionary
var target: SpaceModule
var locked: SpaceModule
var hit_point: Vector3
var dock_requested: bool = false
var connected: bool = false
var feedback: String = ""
var feedback_remaining: float = 0.0


func _ready() -> void:
	bodies = [first, second]
	if ship_enabled:
		bodies.append($ModuloC as SpaceModule)
		ship = ShipControls.new()
		ship.astronaut = astronaut
		add_child(ship)
		var controls: Label = $HUD/Margens/Coluna/Controles/Atalhos
		controls.text += "\nConstrução  B alternar · 1 motor / 2 painel · T girar · clique instalar · Delete remover\nControle  G interagir/sair · manter 1–6 aciona grupos · Esc cancela/sai"
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Referências fixas sem colisão ao fundo da bancada.
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#294158")
	for i: int in range(-7, 8):
		add_grid_line(Vector3(i * 2.0, 0, -11), Vector3(0.018, 28, 0.018), material)
		add_grid_line(Vector3(0, i * 2.0, -11), Vector3(28, 0.018, 0.018), material)
	var frame_material := material.duplicate() as StandardMaterial3D
	frame_material.albedo_color = Color("#4d7897")
	for side: float in [-1.0, 1.0]:
		add_grid_line(Vector3(side * 14, 0, -11), Vector3(0.055, 28, 0.04), frame_material)
		add_grid_line(Vector3(0, side * 14, -11), Vector3(28, 0.055, 0.04), frame_material)


func add_grid_line(center: Vector3, size: Vector3, material: StandardMaterial3D) -> void:
	var line := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	line.position = center
	line.mesh = mesh
	line.material_override = material
	add_child(line)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset"):
		get_tree().reload_current_scene.call_deferred()
		return
	if ship != null and ship.handle_input(event):
		return
	if event.is_action_pressed("cursor"):
		astronaut.controls_enabled = not astronaut.controls_enabled
		astronaut.mouse_motion = Vector2.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if astronaut.controls_enabled else Input.MOUSE_MODE_VISIBLE
	if event.is_action_pressed("dock") and astronaut.controls_enabled:
		dock_requested = true


func _physics_process(delta: float) -> void:
	var captured: bool = astronaut.controls_enabled
	update_target()
	if ship != null and captured:
		ship.tick(target, hit)
	var flight: bool = captured and (ship == null or (not ship.building and not astronaut.operating))
	var maneuver: bool = flight and Input.is_action_pressed("maneuver")
	if maneuver and not astronaut.maneuvering:
		locked = target
	if not maneuver:
		locked = null
	astronaut.maneuvering = maneuver

	if flight and not maneuver and target != null:
		var signed_force: float = float(Input.is_action_pressed("push")) - float(Input.is_action_pressed("pull"))
		if signed_force != 0.0:
			var ray: Vector3 = (hit_point - astronaut.camera.global_position).normalized()
			target.apply_force(ray * signed_force * point_force, hit_point - target.global_position)
	if maneuver and is_instance_valid(locked):
		if astronaut.global_position.distance_to(locked.world_center()) <= interaction_range + locked.half_size:
			maneuver_module(delta)
		else:
			locked = null

	if bodies.size() >= 2:
		var pair: Array[SpaceModule] = closest_pair()
		if dock_requested and not pair.is_empty():
			feedback = docking.connect_modules(pair[0], pair[1])
			feedback_remaining = 2.5
			if feedback.is_empty():
				bodies.erase(pair[1])
				connected = true
				locked = null
				target = null
	dock_requested = false
	feedback_remaining = maxf(0.0, feedback_remaining - delta)
	update_hud(captured, maneuver)


func update_target() -> void:
	var start: Vector3 = astronaut.camera.global_position
	var end: Vector3 = start - astronaut.camera.global_basis.z * interaction_range
	var query := PhysicsRayQueryParameters3D.create(start, end, 1)
	hit = get_world_3d().direct_space_state.intersect_ray(query)
	target = hit.get("collider") as SpaceModule
	if target != null:
		hit_point = hit["position"]


func maneuver_module(delta: float) -> void:
	if Input.is_action_pressed("brake"):
		locked.apply_central_force(-locked.linear_velocity * locked.mass * minf(linear_brake_gain, 1.0 / delta))
		var local_spin: Vector3 = locked.global_basis.transposed() * locked.angular_velocity
		locked.apply_torque(locked.global_basis * (-local_spin * locked.inertia * minf(angular_brake_gain, 1.0 / delta)))
		return
	var frame: Basis = astronaut.camera.global_basis
	locked.apply_central_force(frame * astronaut.translation_input() * maneuver_force)
	var rotation_input := Vector3(
		Input.get_axis("pitch_down", "pitch_up"),
		Input.get_axis("yaw_right", "yaw_left"),
		Input.get_axis("roll_right", "roll_left")
	)
	locked.apply_torque(frame * rotation_input.limit_length() * maneuver_torque)


func update_hud(captured: bool, maneuver: bool) -> void:
	var selected: SpaceModule = locked if maneuver else target
	reticle.modulate = Color("#70fff0") if is_instance_valid(selected) else Color("#9db3c9")
	var interaction: String = selected.designation if is_instance_valid(selected) else "Sem alvo"
	if maneuver:
		interaction = "Manobra · " + interaction
	elif not captured:
		interaction = "Cursor livre · Esc para retomar"
	elif target != null and (Input.is_action_pressed("push") or Input.is_action_pressed("pull")):
		interaction = ("Empurrando · " if Input.is_action_pressed("push") else "Puxando · ") + interaction
	state_label.text = "%s   |   %.2f m/s" % [interaction, astronaut.velocity.length()]
	if ship != null and captured:
		state_label.text = ship.status
		if is_instance_valid(selected) and not astronaut.operating:
			state_label.text += "   |   " + ShipControls.telemetry(selected)
	if bodies.size() == 1:
		dock_label.text = "ACOPLADO  ·  %.0f kg  ·  R para reiniciar" % bodies[0].mass
		dock_label.modulate = Color("#70fff0")
		return
	var status: String = docking.rejection()
	var ready: bool = status.is_empty()
	if ready:
		status = "Portas prontas · F para acoplar"
	if feedback_remaining > 0.0 and not feedback.is_empty():
		status = "Recusado · " + feedback
	dock_label.text = "%s\n%.2f / %.2f m   ·   %.1f / %.1f°   ·   %.2f / %.2f m/s   ·   %.2f / %.2f rad/s" % [
		status, docking.distance, docking.max_distance, docking.angle, docking.max_angle_degrees,
		docking.speed, docking.max_relative_speed, docking.spin, docking.max_relative_spin
	]
	dock_label.modulate = Color("#70fff0") if ready else Color("#ffca91")


func closest_pair() -> Array[SpaceModule]:
	var pair: Array[SpaceModule] = []
	var nearest: float = INF
	for i: int in range(bodies.size()):
		for j: int in range(i + 1, bodies.size()):
			docking.measure(bodies[i], bodies[j])
			if docking.distance < nearest:
				nearest = docking.distance
				pair = [bodies[i], bodies[j]]
	if not pair.is_empty():
		docking.measure(pair[0], pair[1])
	return pair
