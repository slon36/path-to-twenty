class_name Player
extends CharacterBody2D
## Hero placeholder: a circle that moves in 8 directions (T-001).

## Movement speed, px/s. Starting value (T-001), to be verified in the prototype.
@export var move_speed: float = 220.0
## Circle radius, px. Placeholder visual.
@export var radius: float = 24.0
@export var body_color: Color = Color(0.36, 0.62, 1.0)
@export var outline_color: Color = Color(1.0, 1.0, 1.0)


func _physics_process(_delta: float) -> void:
	velocity = compute_velocity(get_move_direction(), move_speed)
	move_and_slide()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, outline_color, 3.0, true)


## Direction from the Input Map. Input.get_vector already limits length to 1,
## so a keyboard diagonal is (0.707, 0.707), not (1, 1).
func get_move_direction() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Velocity for a direction. Length is clamped to 1 so a diagonal is never faster
## than a straight line; partial stick tilt still gives slower movement.
static func compute_velocity(direction: Vector2, speed: float) -> Vector2:
	return direction.limit_length(1.0) * speed
