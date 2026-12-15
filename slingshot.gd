extends Node2D

@export var projectile: RigidBody2D
@export var launch_power: float = 8.0
@export var max_drag: float = 120.0
@export var respawn_time: float = 3.0

@onready var aim_line: Line2D = $AimLine

var dragging: bool = false
var launched: bool = false
var start_position: Vector2


func _ready() -> void:
	start_position = global_position

	aim_line.visible = false

	if projectile == null:
		push_error("Projectile is niet gekoppeld!")
		return

	projectile.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	reset_projectile()


func _input(event: InputEvent) -> void:
	if not is_instance_valid(projectile):
		return

	if launched:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:

			if event.pressed:
				var distance = get_global_mouse_position().distance_to(
					projectile.global_position
				)

				if distance < 50:
					dragging = true

			elif dragging:
				dragging = false
				aim_line.visible = false
				launch_projectile()


func _physics_process(_delta: float) -> void:
	if not dragging:
		return

	if not is_instance_valid(projectile):
		return

	var mouse_pos = get_global_mouse_position()
	var drag_vector = mouse_pos - start_position

	drag_vector = drag_vector.limit_length(max_drag)

	projectile.global_position = start_position + drag_vector

	update_aim_line()


func update_aim_line() -> void:
	aim_line.clear_points()

	var direction = start_position - projectile.global_position
	var velocity = direction * launch_power / projectile.mass

	var gravity = float(
		ProjectSettings.get_setting("physics/2d/default_gravity")
	) * projectile.gravity_scale

	var time_step = 0.05
	var steps = 40

	for i in range(steps):
		var t = i * time_step

		var point = (
			velocity * t
			+ Vector2(0, 0.5 * gravity * t * t)
		)

		aim_line.add_point(
			aim_line.to_local(projectile.global_position + point)
		)

	aim_line.visible = true


func launch_projectile() -> void:
	if not is_instance_valid(projectile):
		return

	var direction = start_position - projectile.global_position

	launched = true

	projectile.freeze = false
	projectile.linear_velocity = Vector2.ZERO
	projectile.angular_velocity = 0.0

	projectile.apply_central_impulse(direction * launch_power)

	await get_tree().create_timer(respawn_time).timeout

	reset_projectile()


func reset_projectile() -> void:
	if not is_instance_valid(projectile):
		push_error("Projectile bestaat niet meer!")
		return

	dragging = false
	launched = true

	aim_line.visible = false
	aim_line.clear_points()

	# Projectiel volledig stilzetten
	projectile.freeze = true
	projectile.linear_velocity = Vector2.ZERO
	projectile.angular_velocity = 0.0

	# Projectiel terugplaatsen
	projectile.global_position = start_position
	projectile.global_rotation = 0.0

	# Projectiel zichtbaar houden
	projectile.show()

	# Opnieuw kunnen schieten
	launched = false

	print("Projectiel gereset naar: ", projectile.global_position)
