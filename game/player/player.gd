class_name Player
extends CharacterBody2D
## Hero placeholder: a circle that moves in 8 directions (T-001); health and death (T-003);
## auto attacks through the child SpellCaster (T-004).

signal health_changed(current: int, maximum: int)
signal died

## Movement speed, px/s. Starting value (T-001), to be verified in the prototype.
@export var move_speed: float = 220.0
## Circle radius, px. Placeholder visual.
@export var radius: float = 24.0
@export var body_color: Color = Color(0.36, 0.62, 1.0)
@export var outline_color: Color = Color(1.0, 1.0, 1.0)
## Hit points at level 1 (prototype.md §3: 6 + CON 2 = 8).
@export var max_health: int = 8

var health: int = 0

@onready var spell_caster: SpellCaster = $SpellCaster


func _ready() -> void:
	reset_health()


func _physics_process(_delta: float) -> void:
	if is_dead():
		velocity = Vector2.ZERO
		return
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


## Lowers health by amount; at 0 emits died once. A dead hero takes no more damage.
func take_damage(amount: int) -> void:
	if is_dead() or amount <= 0:
		return
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()


## Full health, as at the start of a run.
func reset_health() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0
