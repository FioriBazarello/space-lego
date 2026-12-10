extends SceneTree

const MODULE: PackedScene = preload("res://scenes/module.tscn")
const WORLD: String = "res://scenes/ship_test_world.tscn"
const DT: float = 1.0 / 60.0
const MOTOR: EquipmentDefinition = ShipControls.MOTOR
const PANEL: EquipmentDefinition = ShipControls.PANEL

var checks: int = 0
var failures: int = 0


func _initialize() -> void:
	change_scene_to_file(WORLD)
	run.call_deferred()


func expect(ok: bool, description: String) -> void:
	checks += 1
	if ok:
		print("OK  ", description)
	else:
		failures += 1
		push_error(description)


func frames(count: int) -> void:
	for i: int in range(count):
		await physics_frame


func key(action: StringName, pressed: bool = true) -> void:
	var event: InputEventWithModifiers = InputMap.action_get_events(action)[0].duplicate()
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func tap(action: StringName) -> void:
	key(action)
	await frames(1)
	key(action, false)
	await frames(2)


func face(body: SpaceModule, normal: Vector3, exterior: bool = true) -> ModuleSurface:
	for surface: ModuleSurface in body.surfaces:
		if surface.exterior == exterior and surface.frame.basis.z.is_equal_approx(normal):
			return surface
	return null


func aim(astronaut: AstronautController, from: Vector3, to: Vector3) -> void:
	astronaut.global_position = from
	astronaut.velocity = Vector3.ZERO
	astronaut.look_at(to, Vector3.UP)


func check_grid(body: SpaceModule) -> void:
	var exterior: ModuleSurface = face(body, Vector3.FORWARD)
	var interior: ModuleSurface = face(body, Vector3.BACK, false)
	expect(body.surfaces.size() == 12 and exterior.cells.size() == 144
		and is_equal_approx(exterior.step, 0.25) and is_equal_approx(body.half_size, 1.5),
		"12 superfícies de 12 × 12 no módulo de 3 m")
	expect(PANEL.rotated_size(0) == Vector2i(2, 3) and PANEL.rotated_size(1) == Vector2i(3, 2)
		and PANEL.rotated_size(2) == Vector2i(2, 3) and PANEL.rotated_size(3) == Vector2i(3, 2),
		"footprint 2 × 3, 90°/270° com dimensões trocadas")
	expect(not exterior.available(Vector2i(-1, 4), MOTOR.footprint)
		and not exterior.available(Vector2i(10, 4), MOTOR.footprint)
		and not face(body, Vector3.BACK).available(Vector2i(5, 5), Vector2i.ONE)
		and not face(body, Vector3.RIGHT).available(Vector2i(5, 5), Vector2i.ONE)
		and not interior.available(Vector2i.ZERO, Vector2i.ONE), "bordas, abertura, cantos e portas bloqueados")
	var cell := Vector2i(6, 4)
	var pose: Transform3D = exterior.placement(cell, Vector2i.ONE, 0, 0.0)
	expect(exterior.cell_at(body.to_local(body.to_global(pose.origin))) == cell
		and (body.global_basis * pose.basis.z).distance_to(body.global_basis * Vector3.FORWARD) < 0.0001,
		"conversão mundo/grid em módulo rotacionado")
	var mount: InstalledEquipment = body.install(PANEL, interior, cell, 1)
	expect(mount != null and not interior.available(cell, Vector2i.ONE)
		and body.install(PANEL, interior, cell, 1) == null and is_equal_approx(body.mass, 22.0),
		"instalação reserva células e soma massa apenas uma vez")
	if mount != null:
		body.remove_equipment(mount)
	expect(interior.available(cell, PANEL.rotated_size(1)) and is_equal_approx(body.mass, 12.0),
		"remoção libera as células e restaura massa")


func run() -> void:
	await frames(4)
	var world := current_scene
	var astronaut: AstronautController = world.astronaut
	var first: SpaceModule = world.first
	var second: SpaceModule = world.second
	var third: SpaceModule = world.bodies[2]
	var controller: ShipControls = world.ship
	check_grid(second)
	await frames(2)
	var aft: ModuleSurface = face(first, Vector3.FORWARD)
	var inside: ModuleSurface = face(first, Vector3.BACK, false)
	var anchor := Vector2i(4, 4)
	var panel_center: Vector3 = first.to_global(inside.placement(anchor, PANEL.footprint, 0, 0).origin)
	aim(astronaut, panel_center + Vector3.BACK * 1.2, panel_center)
	await tap(&"build_toggle")
	await tap(&"push")
	expect(controller.building and first.equipment.is_empty() and controller.status.contains("inválida"),
		"clique no preview inválido não altera estado")
	await tap(&"engine_2")
	await tap(&"build_rotate")
	await tap(&"push")
	expect(first.equipment.size() == 1 and first.equipment[0].footprint == Vector2i(3, 2),
		"raycast, catálogo, rotação e confirmação pelo InputMap")
	if first.equipment.is_empty():
		quit(1)
		return
	var panel: InstalledEquipment = first.equipment[0]
	aim(astronaut, panel.global_position + Vector3.BACK * 1.0, panel.global_position)
	await tap(&"build_remove")
	expect(first.equipment.is_empty() and inside.available(anchor, Vector2i(3, 2)),
		"Delete remove equipamento na mira")
	await tap(&"cursor")
	await frames(2)

	var high: ModuleSurface = face(first, Vector3.DOWN, false)
	var side: ModuleSurface = face(first, Vector3.LEFT, false)
	var thick := PANEL.duplicate() as EquipmentDefinition
	thick.depth = 0.6
	var first_corner: InstalledEquipment = first.install(thick, high, Vector2i(1, 8), 0)
	await frames(2)
	var second_corner: InstalledEquipment = first.install(thick, side, Vector2i(8, 8), 0)
	expect(first_corner != null and second_corner == null and side.available(Vector2i(8, 8), PANEL.footprint),
		"interpenetração 3D entre superfícies diferentes é recusada")
	if first_corner != null:
		first.remove_equipment(first_corner)
	if second_corner != null:
		first.remove_equipment(second_corner)

	var motor_pose: Vector3 = first.to_global(aft.placement(anchor, MOTOR.footprint, 0, MOTOR.depth).origin)
	astronaut.global_position = motor_pose
	await frames(2)
	expect(first.install(MOTOR, aft, anchor, 0) == null, "astronauta obstrui instalação de motor")
	astronaut.global_position = Vector3(0, 0, 7)
	second.global_transform = Transform3D(Basis(Vector3.UP, PI), first.global_position + Vector3.FORWARD * 3.3)
	await frames(3)
	expect(first.install(MOTOR, aft, anchor, 0) == null, "módulo adjacente obstrui instalação")
	second.global_transform = Transform3D(Basis.IDENTITY, first.global_position + Vector3.RIGHT * 4.0)
	await frames(3)
	var interfering: InstalledEquipment = second.install(MOTOR, face(second, Vector3.LEFT), Vector2i.ZERO, 0)
	await frames(2)
	second.global_position = first.global_position + Vector3.RIGHT * 3.18
	var check_dock := DockingController.new()
	expect(interfering != null and check_dock.connect_modules(first, second).contains("obstruída"),
		"encaixe recusa equipamento que invadiria o casco")
	check_dock.free()
	if interfering != null:
		second.remove_equipment(interfering)
	await frames(2)
	second.global_transform = Transform3D(Basis.IDENTITY, first.global_position + Vector3.RIGHT * 3.19)
	third.global_transform = Transform3D(Basis.IDENTITY, first.global_position + Vector3.LEFT * 3.8)
	first.linear_velocity = Vector3(0, 0, 0.2)
	second.linear_velocity = first.linear_velocity
	var installed: InstalledEquipment = second.install(MOTOR, face(second, Vector3.FORWARD), anchor, 1)
	var detached: InstalledEquipment = third.install(MOTOR, face(third, Vector3.FORWARD), anchor, 0)
	panel = first.install(PANEL, inside, anchor, 0)
	await frames(2)
	await tap(&"dock")
	expect(world.connected and world.bodies.size() == 2 and first.surfaces.size() == 24
		and is_instance_valid(installed) and installed.get_parent() == first and absf(first.mass - 84.0) < 0.01
		and absf(first.linear_velocity.z - 0.2) < 0.02 and first.angular_velocity.length() < 0.02,
		"acoplamento com equipamentos preserva corpo composto, massa e velocidade")
	if not world.connected or panel == null or installed == null or detached == null:
		quit(1)
		return
	var second_surface: ModuleSurface = installed.surface
	var anchor_projection: Vector3 = second_surface.placement(anchor, MOTOR.footprint, 0, 0.0).origin
	var second_hull: Transform3D = first.hull_frames[1]
	expect(second_surface.cell_at(anchor_projection - second_surface.frame.basis.x * 0.249
		- second_surface.frame.basis.y * 0.249) == anchor
		and absf((second_hull.affine_inverse() * anchor_projection).z + 1.5) < 0.001,
		"grid e ocupação retêm referencial após acoplamento")
	var transverse: InstalledEquipment = first.install(MOTOR, face(first, Vector3.UP), anchor, 0)
	expect(transverse != null, "segundo motor em face perpendicular")
	if transverse == null:
		quit(1)
		return
	transverse.group = 2
	await frames(2)
	var station_from: Vector3 = panel.global_position + panel.global_basis.z * 1.05
	aim(astronaut, station_from, panel.global_position)
	await tap(&"ship_interact")
	expect(astronaut.operating, "G entra no painel interno pelo raycast")
	key(&"engine_1")
	await frames(4)
	key(&"engine_1", false)
	await frames(2)
	expect(astronaut.operating and first.linear_velocity.z > 0.5 and third.linear_velocity.length() < 0.001
		and not installed.material.emission_enabled, "painel aciona apenas motores conectados e soltar interrompe força")
	key(&"engine_1")
	key(&"engine_2")
	var before: Vector3 = first.linear_velocity
	await frames(3)
	expect(installed.material.emission_enabled and transverse.material.emission_enabled
		and (first.linear_velocity - before).y < -0.1 and (first.linear_velocity - before).z > 0.1,
		"dois grupos pressionados somam forças perpendiculares")
	key(&"engine_2", false)
	await frames(1)
	var relative_station: Vector3 = panel.to_local(astronaut.global_position)
	expect(relative_station.distance_to(controller.operating_pose.origin) < 0.15,
		"astronauta acompanha painel sem salto inicial")
	key(&"engine_1")
	await frames(2)
	controller.on_focus_lost()
	key(&"engine_1", false)
	await frames(2)
	expect(not astronaut.operating and controller.groups == 0 and not installed.material.emission_enabled
		and (astronaut.velocity - first.velocity_at(astronaut.global_position)).length() < 0.2,
		"perda de foco encerra sessão e devolve velocidade local")
	controller.on_focus_returned()
	aim(astronaut, panel.global_position + panel.global_basis.z * 1.05, panel.global_position)
	await tap(&"ship_interact")
	first.remove_equipment(panel)
	await frames(2)
	expect(not astronaut.operating and controller.groups == 0, "remoção do painel encerra sessão")
	first.remove_equipment(installed)
	first.remove_equipment(transverse)
	expect(second_surface.available(anchor, MOTOR.footprint) and absf(first.mass - 24.0) < 0.001,
		"remove motor acoplado, limpa registro e atualiza massa")
	await frames(3)
	first.linear_velocity = Vector3.ZERO
	first.angular_velocity = Vector3.ZERO
	astronaut.global_position = Vector3(0, 0, 7)
	astronaut.velocity = Vector3.ZERO
	third.global_transform = Transform3D(first.global_basis,
		first.to_global(Vector3.LEFT * 3.17))
	third.linear_velocity = Vector3.ZERO
	third.angular_velocity = Vector3.ZERO
	await frames(2)
	await tap(&"dock")
	expect(world.bodies.size() == 1 and first.surfaces.size() == 36 and absf(first.mass - 86.0) < 0.001,
		"porta livre permite acoplar o terceiro módulo equipado")

	await check_thrust()
	print("%d verificações da PoC 02, %d falhas" % [checks, failures])
	quit(0 if failures == 0 else 1)


func check_thrust() -> void:
	var body := MODULE.instantiate() as SpaceModule
	body.half_size = 1.5
	# Uma resolução ímpar, ainda com passo de 25 cm, permite centralizar um motor 3 × 3.
	body.grid_resolution = 11
	body.construction_enabled = true
	body.position = Vector3(30, 0, 0)
	current_scene.add_child(body)
	await frames(3)
	var surface: ModuleSurface = face(body, Vector3.FORWARD)
	var centered: InstalledEquipment = body.install(MOTOR, surface, Vector2i(4, 4), 0)
	await frames(2)
	var start: Vector3 = body.linear_velocity
	centered.fire(body)
	await frames(1)
	var acceleration: float = (body.linear_velocity - start).length() / DT
	var expected: float = MOTOR.thrust / body.mass
	print("Centro: %.3f / %.3f m/s², ω = %.5f rad/s" % [acceleration, expected, body.angular_velocity.length()])
	expect(absf(acceleration - expected) < 0.1 and body.angular_velocity.length() < 0.001,
		"empuxo centrado: F/m e torque ~0")
	var free: Vector3 = body.linear_velocity
	await frames(6)
	expect(body.linear_velocity.distance_to(free) < 0.001, "soltar motor mantém inércia sem arrasto")
	body.remove_equipment(centered)
	reset_motion(body)
	await frames(2)
	var eccentric: InstalledEquipment = body.install(MOTOR, surface, Vector2i(6, 4), 0)
	await frames(2)
	var force: Vector3 = -eccentric.global_basis.z * MOTOR.thrust
	var torque: Vector3 = (eccentric.global_position - body.world_center()).cross(force)
	var expected_spin: Vector3 = (torque / body.inertia) * DT
	eccentric.fire(body)
	await frames(1)
	print("Excêntrico: torque %s N·m; ω medido %s, previsto %s" % [
		torque, body.angular_velocity, expected_spin])
	expect(body.angular_velocity.distance_to(expected_spin) < 0.001 and torque.length() > 1.0,
		"motor excêntrico produz r × F no sentido esperado")
	body.remove_equipment(eccentric)
	reset_motion(body)
	await frames(2)
	var left: InstalledEquipment = body.install(MOTOR, surface, Vector2i(2, 4), 0)
	await frames(2)
	var right: InstalledEquipment = body.install(MOTOR, surface, Vector2i(6, 4), 2)
	await frames(2)
	left.fire(body)
	right.fire(body)
	await frames(1)
	expect(body.angular_velocity.length() < 0.001 and absf(body.linear_velocity.z / DT - 2000.0 / body.mass) < 0.12,
		"motores simétricos somam empuxo e cancelam torque")
	var heavy: InstalledEquipment = body.install(PANEL, face(body, Vector3.BACK, false), Vector2i(3, 4), 0)
	await frames(2)
	start = body.linear_velocity
	left.fire(body)
	right.fire(body)
	await frames(1)
	var heavy_accel: float = (body.linear_velocity - start).length() / DT
	expect(heavy != null and heavy_accel < 2000.0 / 112.0 and absf(heavy_accel - 2000.0 / 122.0) < 0.12,
		"mais massa reduz aceleração sob o mesmo empuxo")
	body.remove_equipment(left)
	body.remove_equipment(right)
	body.remove_equipment(heavy)
	reset_motion(body)
	await frames(2)
	var reverse: InstalledEquipment = body.install(MOTOR, face(body, Vector3.UP), Vector2i(4, 4), 0)
	await frames(2)
	body.linear_velocity = Vector3.UP
	if reverse == null:
		expect(false, "motor de frenagem instalado")
		return
	reverse.fire(body)
	await frames(1)
	expect(body.linear_velocity.length() < 0.9, "motor oposto permite desacelerar")
	body.queue_free()


func reset_motion(body: SpaceModule) -> void:
	body.global_basis = Basis.IDENTITY
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
