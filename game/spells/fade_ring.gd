class_name FadeRing
extends Node2D
## Short circle effect that grows from radius_from to radius_to and fades in `duration` (T-006):
## the Thunderwave wave (ring) and the Misty Step trail (filled circle). Frees itself at the end.

@export var duration: float = 0.3
@export var radius_from: float = 0.0
@export var radius_to: float = 120.0
@export var color: Color = Color.WHITE
## True — filled circle, false — ring of `width`.
@export var filled: bool = false
@export var width: float = 8.0

var _age: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var radius: float = current_radius()
	var tint: Color = Color(color, color.a * (1.0 - progress()))
	if filled:
		draw_circle(Vector2.ZERO, radius, tint)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, tint, width, true)


func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func current_radius() -> float:
	return lerpf(radius_from, radius_to, 1.0 - pow(1.0 - progress(), 2.0))


func advance(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= duration:
		queue_free()
