class_name FireballShot
extends Node2D
## Fire mote of a Fireball in flight (T-007, looks only): ManualCaster moves it from the hero
## to the target point and frees it when it explodes.

@export var radius: float = 12.0
@export var color: Color = Color(1.0, 0.55, 0.15)
@export var core_color: Color = Color(1.0, 0.95, 0.7)


func _ready() -> void:
	z_index = 6


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius * 1.6, Color(color, 0.35))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.45, core_color)
