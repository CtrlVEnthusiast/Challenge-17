extends RigidBody2D

@export var break_speed: float = 150.0
@export var points: int = 100
@export var respawn_time: float = 3.0

@onready var gift_visual: Polygon2D = $Polygon2D

var broken: bool = false
var start_position: Vector2
var start_rotation: float


func _ready() -> void:
	start_position = global_position
	start_rotation = global_rotation

	contact_monitor = true
	max_contacts_reported = 4

	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if broken:
		return

	if body.name == "Projectile":
		var impact_speed = (
			body.linear_velocity - linear_velocity
		).length()

		if impact_speed >= break_speed:
			break_gift()


func break_gift() -> void:
	broken = true

	print("Cadeautje kapot!")

	get_tree().current_scene.add_score(points)

	set_deferred("freeze", true)
	set_deferred("collision_layer", 0)
	set_deferred("collision_mask", 0)

	var tween = create_tween()
	tween.set_parallel(true)

	tween.tween_property(
		gift_visual,
		"rotation",
		deg_to_rad(360),
		0.5
	)

	tween.tween_property(
		gift_visual,
		"scale",
		Vector2.ZERO,
		0.5
	)

	tween.tween_property(
		gift_visual,
		"modulate:a",
		0.0,
		0.5
	)

	await tween.finished

	gift_visual.hide()

	await get_tree().create_timer(respawn_time).timeout

	respawn_gift()


func respawn_gift() -> void:
	# Cadeautje terugzetten
	global_position = start_position
	global_rotation = start_rotation

	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0

	# Afbeelding herstellen
	gift_visual.rotation = 0.0
	gift_visual.scale = Vector2.ONE
	gift_visual.modulate.a = 1.0
	gift_visual.show()

	# Botsingen herstellen
	collision_layer = 1
	collision_mask = 1

	freeze = false
	sleeping = false

	broken = false

	print("Cadeautje is terug!")
