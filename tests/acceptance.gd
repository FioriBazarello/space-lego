extends SceneTree

const WORLD: String = "res://scenes/test_world.tscn"
const DT: float = 1.0 / 60.0

var checks: int = 0
var failures: int = 0
var shift_held: bool = false


func _initialize() -> void:
	change_scene_to_file(WORLD)
	run.call_deferred()


func wait_frames(count: int) -> void:
	for frame: int in range(count):
		await physics_frame


func expect(condition: bool, description: String) -> void:
	checks += 1
	if condition:
		print("OK  ", description)
	else:
		failures += 1
		push_error(description)


func send_button(action: StringName, pressed: bool) -> void:
	var event: InputEventWithModifiers = InputMap.action_get_events(action)[0].duplicate()
	if action == &"maneuver":
		shift_held = pressed
	event.shift_pressed = shift_held
	event.pressed = pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func hold(action: StringName, frames: int) -> void:
	send_button(action, true)
	await wait_frames(frames)
	send_button(action, false)


func tap(action: StringName) -> void:
	await hold(action, 1)
	await wait_frames(3)


func mouse(astronaut: AstronautController, yaw: float, pitch: float) -> void:
	var event := InputEventMouseMotion.new()
	event.screen_relative = -Vector2(yaw, pitch) / astronaut.mouse_sensitivity
	astronaut._unhandled_input(event)
	await wait_frames(2)


func aim(astronaut: AstronautController, point: Vector3) -> void:
	var direction: Vector3 = astronaut.global_basis.transposed() * (point - astronaut.global_position).normalized()
	await mouse(astronaut, atan2(-direction.x, -direction.z), asin(direction.y))


func return_to_axes(astronaut: AstronautController) -> void:
	var forward: Vector3 = -astronaut.global_basis.z
	await mouse(astronaut, 0.0, -asin(forward.y))
	await mouse(astronaut, -atan2(-forward.x, -forward.z), 0.0)


func run() -> void:
	await process_frame
	await wait_frames(3)
	var world := current_scene
	var astronaut := world.get_node("Astronaut") as AstronautController
	var first := world.get_node("ModuloA") as SpaceModule
	var second := world.get_node("ModuloB") as SpaceModule
	var docking := world.get_node("Docking") as DockingController
	expect(PhysicsServer3D.body_get_direct_state(first.get_rid()).get_class() == "JoltPhysicsDirectBodyState3D",
		"Jolt ativo nos corpos 3D")
	expect(first.linear_velocity.is_zero_approx() and second.linear_velocity.is_zero_approx(),
		"módulos soltos em repouso")
	await tap("dock")
	expect(not world.connected and world.feedback.contains("Aproxime"), "F recusa distância excessiva")

	for action: StringName in [&"right", &"up", &"forward"]:
		await hold(action, 8)
		expect(astronaut.velocity.length() > 0.3, "translação local " + action)
		var drift: Vector3 = astronaut.velocity
		await wait_frames(8)
		expect(astronaut.velocity.is_equal_approx(drift), "inércia ao soltar " + action)
		await hold("brake", 12)
		expect(astronaut.velocity.length() < 0.01, "frenagem após " + action)
	var before: Basis = astronaut.basis
	await mouse(astronaut, 0.2, -0.15)
	expect(not is_equal_approx(before.z.x, astronaut.basis.z.x) and not is_equal_approx(before.z.y, astronaut.basis.z.y), "pitch e yaw")
	before = astronaut.basis
	await hold("roll_left", 12)
	expect(before.z.is_equal_approx(astronaut.basis.z) and not before.y.is_equal_approx(astronaut.basis.y), "roll no eixo da câmera")
	var old_id: int = world.get_instance_id()
	await tap("reset")
	world = current_scene
	expect(world.get_instance_id() != old_id, "R recarrega a cena")
	astronaut = world.get_node("Astronaut") as AstronautController
	first = world.get_node("ModuloA") as SpaceModule
	second = world.get_node("ModuloB") as SpaceModule
	docking = world.get_node("Docking") as DockingController

	# Preposiciona somente o astronauta diante de cada abertura.
	for body: SpaceModule in [first, second]:
		astronaut.global_transform = body.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.0))
		astronaut.velocity = Vector3.ZERO
		await hold("forward", 108)
		var inside: float = body.to_local(astronaut.global_position).z
		expect(inside > -1.30 and inside < -1.24 and astronaut.velocity.length() < 0.08,
			"entra e colide com fundo de " + body.designation)
		await hold("back", 94)
		expect(body.to_local(astronaut.global_position).z > 2.0, "sai de " + body.designation)
		await hold("brake", 60)

	# Casos isolados de recusa. A manobra completa abaixo usa os controles.
	var initial: Transform3D = second.global_transform
	second.global_transform = Transform3D(Basis(Vector3.UP, 0.15), Vector3(1.45, 0, -0.27))
	await wait_frames(3)
	await tap("dock")
	expect(not world.connected and world.feedback.contains("orientação"), "F recusa ângulo excessivo")
	second.global_transform = Transform3D(Basis.IDENTITY, Vector3(1.37, 0, 0))
	second.linear_velocity = Vector3(0.7, 0, 0)
	await wait_frames(2)
	await tap("dock")
	expect(not world.connected and world.feedback.contains("movimento relativo"), "F recusa velocidade relativa excessiva")
	second.global_transform = Transform3D(Basis.IDENTITY, Vector3(1.43, 0.18, 0))
	second.linear_velocity = Vector3.ZERO
	astronaut.global_position = Vector3(1.45, -2.02, -0.7)
	astronaut.velocity = Vector3.ZERO
	await wait_frames(3)
	await tap("dock")
	expect(not world.connected and world.feedback.contains("obstruída"), "F recusa ajuste que atingiria o astronauta")
	second.global_transform = initial
	await tap("reset")
	world = current_scene
	astronaut = world.get_node("Astronaut") as AstronautController
	first = world.get_node("ModuloA") as SpaceModule
	second = world.get_node("ModuloB") as SpaceModule
	docking = world.get_node("Docking") as DockingController

	# Abertura livre ao centro, portanto a mira aponta para o aro superior.
	await aim(astronaut, second.to_global(Vector3(0.55, 1.45, 1.8)))
	expect(world.target == second, "seleciona B por raycast")
	await hold("push", 8)
	expect(second.linear_velocity.length() > 0.1 and second.angular_velocity.length() > 0.02
		and first.linear_velocity.length() < 0.001, "empurrão fora do centro move e gira somente B")
	var free_velocity: Vector3 = second.linear_velocity
	await wait_frames(12)
	expect(free_velocity.distance_to(second.linear_velocity) < 0.01, "B preserva inércia sem força")
	await tap("reset")
	world = current_scene
	astronaut = world.get_node("Astronaut") as AstronautController
	first = world.get_node("ModuloA") as SpaceModule
	second = world.get_node("ModuloB") as SpaceModule
	docking = world.get_node("Docking") as DockingController

	await aim(astronaut, second.to_global(Vector3(0.55, 1.45, 1.8)))
	send_button(&"maneuver", true)
	await wait_frames(3)
	expect(world.locked == second, "Shift fixa o alvo durante a manobra")
	await return_to_axes(astronaut)
	await hold("yaw_right", 38)
	await hold("yaw_left", 38)
	await hold("down", 31)
	await hold("up", 31)
	await hold("back", 36)
	await hold("forward", 36)
	await hold("left", 58)
	await hold("right", 58)
	await hold("brake", 60)
	print("Portas antes de F: %.3f m, %.2f graus, %.3f m/s, %.3f rad/s" % [
		docking.distance, docking.angle, docking.speed, docking.spin])
	await tap("dock")
	expect(world.connected, "manobra a partir do cenário inicial e acopla com F")
	send_button(&"maneuver", false)
	await wait_frames(3)

	if world.connected:
		expect(is_equal_approx(first.mass, 24.0), "massa combinada de 24 kg")
		var parts: Array[Label3D] = []
		for child: Node in first.get_children():
			if child is Label3D:
				parts.append(child)
		expect(parts.size() == 2 and first.walls.size() == 18, "os dois módulos preservam geometria e colisores")
		if parts.size() == 2:
			var relative: Transform3D = parts[0].global_transform.affine_inverse() * parts[1].global_transform
			for part: Label3D in parts:
				await aim(astronaut, part.global_position - Vector3(0, 0.06, 0))
				expect(world.target == first, "raycast do lado " + part.text + " retorna o composto")
				var prior_velocity: Vector3 = first.linear_velocity
				await hold("push", 8)
				expect((prior_velocity - first.linear_velocity).length() > 0.08, "empurrão em " + part.text + " move o conjunto")
			expect(relative.is_equal_approx(parts[0].global_transform.affine_inverse() * parts[1].global_transform),
				"os módulos mantêm pose relativa ao serem empurrados")
		var compound_response: float = await force_response(first)
		await tap("reset")
		first = current_scene.get_node("ModuloA") as SpaceModule
		var single_response: float = await force_response(first)
		expect(is_equal_approx(compound_response / single_response, 0.5),
			"mesma força central produz metade da aceleração no composto")

	print("%d verificações, %d falhas" % [checks, failures])
	quit(0 if failures == 0 else 1)


func force_response(body: SpaceModule) -> float:
	var start: Vector3 = body.linear_velocity
	for frame: int in range(12):
		body.apply_central_force(Vector3.UP * 24.0)
		await physics_frame
	await physics_frame
	return (body.linear_velocity - start).length() / (12.0 * DT)
