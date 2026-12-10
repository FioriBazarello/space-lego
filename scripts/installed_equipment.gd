class_name InstalledEquipment
extends CollisionShape3D

var definition: EquipmentDefinition
var surface: ModuleSurface
var anchor: Vector2i
var footprint: Vector2i
var group: int = 1
var material: StandardMaterial3D
var indicator: Label3D


func configure(item: EquipmentDefinition, face: ModuleSurface, cell: Vector2i, turns: int) -> void:
	definition = item
	surface = face
	anchor = cell
	footprint = item.rotated_size(turns)
	transform = face.placement(cell, footprint, turns, item.depth)
	var box := BoxShape3D.new()
	box.size = item.box_size(face.step)
	shape = box
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box.size
	visual.mesh = mesh
	material = StandardMaterial3D.new()
	material.albedo_color = item.color.darkened(0.4)
	visual.material_override = material
	add_child(visual)
	indicator = Label3D.new()
	indicator.position.z = item.depth * 0.5 + 0.015
	indicator.pixel_size = 0.003
	indicator.font_size = 42
	indicator.modulate = item.color.lightened(0.5)
	indicator.no_depth_test = false
	add_child(indicator)
	if item.thrust > 0.0:
		for side: float in [-1.0, 1.0]:
			var arrow := Label3D.new()
			arrow.text = "F →" if side > 0.0 else "← F"
			arrow.rotation.y = side * PI * 0.5
			arrow.position.x = side * (box.size.x * 0.5 + 0.012)
			arrow.pixel_size = 0.003
			arrow.font_size = 40
			add_child(arrow)
	set_active(false)


func set_active(active: bool) -> void:
	material.emission_enabled = active
	material.emission = definition.color
	indicator.text = ("G%d · %s" % [group, "ON" if active else "PRONTO"]
		if definition.thrust > 0.0 else "CONTROLE")


func fire(body: SpaceModule) -> void:
	# -Z local é o empuxo. A API recebe deslocamento global desde a origem do corpo.
	body.apply_force(-global_basis.z * definition.thrust, global_position - body.global_position)
