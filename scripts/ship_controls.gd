class_name ShipControls
extends Node3D

const MOTOR: EquipmentDefinition = preload("res://equipment/motor.tres")
const PANEL: EquipmentDefinition = preload("res://equipment/panel.tres")
const GROUP_ACTIONS: Array[StringName] = [
	&"engine_1", &"engine_2", &"engine_3", &"engine_4", &"engine_5", &"engine_6"]

var astronaut: AstronautController
var building: bool = false
var turns: int = 0
var selected: EquipmentDefinition = MOTOR
var confirm: bool = false
var remove: bool = false
var interact: bool = false
var panel: InstalledEquipment
var operating_pose: Transform3D
var groups: int = 0
var window_focused: bool = true
var status: String = ""
var preview: MeshInstance3D
var grid: MeshInstance3D
var preview_material: StandardMaterial3D
var drawn_surface: ModuleSurface
var lit: Array[InstalledEquipment] = []


func _ready() -> void:
	preview = MeshInstance3D.new()
	preview.top_level = true
	preview.mesh = BoxMesh.new()
	preview_material = StandardMaterial3D.new()
	preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	preview.material_override = preview_material
	add_child(preview)
	preview.hide()
	grid = MeshInstance3D.new()
	grid.top_level = true
	add_child(grid)
	grid.hide()
	get_window().focus_exited.connect(on_focus_lost)
	get_window().focus_entered.connect(on_focus_returned)


func on_focus_returned() -> void:
	window_focused = true


func on_focus_lost() -> void:
	window_focused = false
	leave_panel()
	confirm = false
	remove = false
	interact = false


func handle_input(event: InputEvent) -> bool:
	if astronaut.operating:
		if event.is_action_pressed("cursor") or event.is_action_pressed("ship_interact"):
			leave_panel()
		for index: int in range(GROUP_ACTIONS.size()):
			if event.is_action_pressed(GROUP_ACTIONS[index]) and window_focused:
				groups |= 1 << index
			if event.is_action_released(GROUP_ACTIONS[index]):
				groups &= ~(1 << index)
		return true
	if not astronaut.controls_enabled:
		return false
	if event.is_action_pressed("build_toggle") or (building and event.is_action_pressed("cursor")):
		building = not building
		return true
	if event.is_action_pressed("ship_interact"):
		interact = true
		return true
	if not building:
		return false
	if event.is_action_pressed("engine_1"):
		selected = MOTOR
	if event.is_action_pressed("engine_2"):
		selected = PANEL
	if event.is_action_pressed("build_rotate"):
		turns = (turns + 1) % 4
	if event.is_action_pressed("push"):
		confirm = true
	if event.is_action_pressed("build_remove"):
		remove = true
	return not event is InputEventMouseMotion


func tick(body: SpaceModule, hit: Dictionary) -> void:
	preview.hide()
	grid.hide()
	status = "Voo · B construção · G painel/grupo"
	var part: InstalledEquipment
	var shape: CollisionShape3D
	if body != null:
		shape = body.shape_node(hit["shape"])
		part = shape as InstalledEquipment
	if astronaut.operating:
		tick_panel()
	elif building:
		tick_building(body, hit, shape, part)
	elif part != null:
		if part.definition.thrust > 0.0:
			if interact:
				part.group = part.group % GROUP_ACTIONS.size() + 1
				part.set_active(false)
			status = "%s · Grupo %d · G muda o grupo" % [part.definition.title, part.group]
		else:
			status = "Painel · G para operar a até 1,6 m"
			var contact: Vector3 = hit["position"]
			if interact and window_focused and astronaut.global_position.distance_to(contact) <= 1.6:
				panel = part
				operating_pose = part.global_transform.affine_inverse() * astronaut.global_transform
				astronaut.operating = true
				astronaut.mouse_motion = Vector2.ZERO
	confirm = false
	remove = false
	interact = false


func tick_panel() -> void:
	if not is_instance_valid(panel) or panel.is_queued_for_deletion() or not is_instance_valid(panel.get_parent()):
		leave_panel()
		return
	var body := panel.get_parent() as SpaceModule
	var desired: Transform3D = panel.global_transform * operating_pose
	var motion: Vector3 = desired.origin - astronaut.global_position
	# A posição de operação começa onde o astronauta já está. O acompanhamento
	# usa movimento varrido e encerra a sessão se outra geometria obstruir o caminho.
	if astronaut.move_and_collide(motion) != null:
		leave_panel()
		return
	astronaut.global_basis = desired.basis
	astronaut.velocity = body.velocity_at(astronaut.global_position)
	var active: Array[InstalledEquipment] = []
	for part: InstalledEquipment in body.equipment:
		if part.definition.thrust > 0.0 and (groups & (1 << (part.group - 1))) != 0:
			part.fire(body)
			active.append(part)
	for part: InstalledEquipment in lit:
		if is_instance_valid(part) and not active.has(part):
			part.set_active(false)
	for part: InstalledEquipment in active:
		if not lit.has(part):
			part.set_active(true)
	lit = active
	var held := PackedStringArray()
	for index: int in range(GROUP_ACTIONS.size()):
		if (groups & (1 << index)) != 0:
			held.append(str(index + 1))
	status = "Controle · Grupos %s · %s · G/Esc sair" % [
		"–" if held.is_empty() else ", ".join(held), telemetry(body)]


func leave_panel() -> void:
	if astronaut == null or not astronaut.operating:
		return
	if is_instance_valid(panel) and is_instance_valid(panel.get_parent()):
		var body := panel.get_parent() as SpaceModule
		astronaut.velocity = body.velocity_at(astronaut.global_position)
	astronaut.operating = false
	panel = null
	groups = 0
	for part: InstalledEquipment in lit:
		if is_instance_valid(part):
			part.set_active(false)
	lit.clear()


func tick_building(body: SpaceModule, hit: Dictionary, shape: CollisionShape3D,
		part: InstalledEquipment) -> void:
	var footprint: Vector2i = selected.rotated_size(turns)
	status = "Construção · %s %d × %d · %d°" % [
		selected.title, footprint.x, footprint.y, turns * 90]
	if body == null:
		return
	if part != null:
		status += " · Delete remove %s" % part.definition.title
		if remove:
			body.remove_equipment(part)
		return
	var normal: Vector3 = hit["normal"]
	var surface: ModuleSurface = body.surface_at(shape, normal)
	if surface == null:
		return
	var point: Vector3 = hit["position"]
	var anchor: Vector2i = surface.cell_at(body.to_local(point))
	var pose: Transform3D = body.global_transform * surface.placement(
		anchor, footprint, turns, selected.depth)
	var dimensions: Vector3 = selected.box_size(surface.step)
	var valid: bool = selected.exterior == surface.exterior and surface.available(anchor, footprint)
	valid = valid and body.placement_clear(pose, dimensions)
	(preview.mesh as BoxMesh).size = dimensions
	preview.global_transform = pose
	preview_material.albedo_color = Color(0.2, 1, 0.6, 0.55) if valid else Color(1, 0.22, 0.25, 0.58)
	preview.show()
	if drawn_surface != surface:
		draw_grid(surface)
	grid.global_transform = body.global_transform * surface.frame
	grid.show()
	status += " · %s · %s" % ["Exterior" if surface.exterior else "Interior",
		"Instalação válida" if valid else "Instalação inválida"]
	if confirm and valid:
		body.install(selected, surface, anchor, turns)


func draw_grid(surface: ModuleSurface) -> void:
	drawn_surface = surface
	var mesh := ImmediateMesh.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#769fa6")
	mesh.surface_begin(Mesh.PRIMITIVE_LINES, material)
	for i: int in range(surface.resolution + 1):
		var edge: float = surface.step * (float(i) - surface.resolution * 0.5)
		var half_span: float = surface.resolution * surface.step * 0.5
		mesh.surface_add_vertex(Vector3(edge, -half_span, 0.003))
		mesh.surface_add_vertex(Vector3(edge, half_span, 0.003))
		mesh.surface_add_vertex(Vector3(-half_span, edge, 0.003))
		mesh.surface_add_vertex(Vector3(half_span, edge, 0.003))
	mesh.surface_end()
	grid.mesh = mesh


static func telemetry(body: SpaceModule) -> String:
	return "%.0f kg · %.2f m/s · %.2f rad/s" % [
		body.mass, body.linear_velocity.length(), body.angular_velocity.length()]
