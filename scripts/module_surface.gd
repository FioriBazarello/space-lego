class_name ModuleSurface
extends RefCounted

var id: StringName
var frame: Transform3D
var exterior: bool
var resolution: int
var step: float
# -1 = bloqueada, 0 = livre, positivo = ID da instalação.
var cells := PackedInt64Array()
var supports: Array[CollisionShape3D] = []


func configure(surface_id: StringName, outward: Vector3, half_size: float, wall: float,
		outside: bool, grid_resolution: int, grid_step: float,
		walls: Array[CollisionShape3D]) -> void:
	id = surface_id
	exterior = outside
	resolution = grid_resolution
	step = grid_step
	var normal: Vector3 = outward if outside else -outward
	var tangent: Vector3 = Vector3.UP if absf(normal.y) < 0.5 else Vector3.RIGHT
	frame = Transform3D(Basis(tangent.cross(normal), tangent, normal),
		outward * (half_size if outside else half_size - wall))
	for support: CollisionShape3D in walls:
		var box := support.shape as BoxShape3D
		var face_distance: float = support.position.dot(normal) + box.size.dot(normal.abs()) * 0.5
		if is_equal_approx(face_distance, frame.origin.dot(normal)):
			supports.append(support)
	cells.resize(resolution * resolution)
	for y: int in range(resolution):
		for x: int in range(resolution):
			var center: Vector3 = placement(Vector2i(x, y), Vector2i.ONE, 0, 0.0).origin
			cells[y * resolution + x] = -1
			if supported(center) and not (outside and absf(outward.x) > 0.5
					and absf(center.y) < 0.55 + step * 0.5 and absf(center.z) < 0.55 + step * 0.5):
				cells[y * resolution + x] = 0


func supported(center: Vector3) -> bool:
	var extent: Vector3 = (frame.basis.x.abs() + frame.basis.y.abs()) * step * 0.5
	for support: CollisionShape3D in supports:
		var box := support.shape as BoxShape3D
		var limit: Vector3 = box.size * 0.5 + Vector3.ONE * 0.0001
		var required: Vector3 = (center - support.position).abs() + extent
		if required.x <= limit.x and required.y <= limit.y and required.z <= limit.z:
			return true
	return false


func cell_at(point: Vector3) -> Vector2i:
	var local: Vector3 = frame.affine_inverse() * point
	return Vector2i((Vector2(local.x, local.y) / step + Vector2.ONE * resolution * 0.5).floor())


func placement(anchor: Vector2i, size: Vector2i, turns: int, depth: float) -> Transform3D:
	var center: Vector2 = (Vector2(anchor) + Vector2(size) * 0.5 - Vector2.ONE * resolution * 0.5) * step
	return frame * Transform3D(Basis(Vector3.BACK, turns * PI * 0.5),
		Vector3(center.x, center.y, depth * 0.5))


func available(anchor: Vector2i, size: Vector2i) -> bool:
	var end: Vector2i = anchor + size
	if anchor.x < 0 or anchor.y < 0 or end.x > resolution or end.y > resolution:
		return false
	for y: int in range(anchor.y, end.y):
		for x: int in range(anchor.x, end.x):
			if cells[y * resolution + x] != 0:
				return false
	return true


func mark(anchor: Vector2i, size: Vector2i, equipment_id: int) -> void:
	for y: int in range(anchor.y, anchor.y + size.y):
		for x: int in range(anchor.x, anchor.x + size.x):
			cells[y * resolution + x] = equipment_id
