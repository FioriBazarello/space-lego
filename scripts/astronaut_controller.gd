class_name AstronautController
extends CharacterBody3D

@export var acceleration: float = 4.0
@export var max_speed: float = 6.0
@export var brake_acceleration: float = 10.0
@export var mouse_sensitivity: float = 0.002
@export var roll_speed: float = 1.35

@onready var camera: Camera3D = $Camera3D

var controls_enabled: bool = true
var maneuvering: bool = false
var operating: bool = false
var mouse_motion: Vector2 = Vector2.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and controls_enabled and not operating:
		mouse_motion += event.screen_relative


func _physics_process(delta: float) -> void:
	if operating:
		return
	if controls_enabled:
		var roll: float = 0.0 if maneuvering else Input.get_axis("roll_right", "roll_left")
		var rotation_input := Vector3(-mouse_motion.y, -mouse_motion.x, 0.0) * mouse_sensitivity
		rotation_input.z = roll * roll_speed * delta
		rotate_object_local(Vector3.UP, rotation_input.y)
		rotate_object_local(Vector3.RIGHT, rotation_input.x)
		rotate_object_local(Vector3.BACK, rotation_input.z)
		basis = basis.orthonormalized()
		if not maneuvering:
			if Input.is_action_pressed("brake"):
				velocity = velocity.move_toward(Vector3.ZERO, brake_acceleration * delta)
			else:
				var direction: Vector3 = translation_input()
				if not direction.is_zero_approx():
					velocity = (velocity + basis * direction * acceleration * delta).limit_length(max_speed)
	mouse_motion = Vector2.ZERO
	move_and_slide()
	# Em modo flutuante, um impacto frontal pode manter a velocidade pedida.
	for index: int in range(get_slide_collision_count()):
		var contact: KinematicCollision3D = get_slide_collision(index)
		var normal: Vector3 = contact.get_normal()
		var inward: float = (velocity - contact.get_collider_velocity()).dot(normal)
		velocity -= normal * minf(inward, 0.0)


func translation_input() -> Vector3:
	var direction := Vector3(
		Input.get_axis("left", "right"),
		Input.get_axis("down", "up"),
		Input.get_axis("forward", "back")
	)
	return direction.limit_length()
