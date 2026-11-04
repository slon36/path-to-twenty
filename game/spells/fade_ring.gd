class_name FadeRing
extends Node2D
## Short circle effect that grows from radius_from to radius_to and fades in `duration` (T-006):
## the Thunderwave wave (ring) and the Misty Step trail (filled circle). Frees itself at the end.
## T-015: grow_seconds / fade_from let a ring reach its full size fast and stay whole before
## fading (Fireball: the whole blast circle is visible for 0.3 s). Defaults keep the old look:
## it grows for the whole duration and fades from the start.

@export var duration: float = 0.3
@export var radius_from: float = 0.0
@export var radius_to: float = 120.0
@export var color: Color = Color.WHITE
## True — filled circle, false — ring of `width`.
@export var filled: bool = false
@export var width: float = 8.0
## Seconds to grow to radius_to; below 0 — the whole duration.
@export var grow_seconds: float = -1.0
## Seconds at full opacity before the fade starts.
@export var fade_from: float = 0.0

var _age: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var radius: float = current_radius()
	var tint: Color = Color(color, color.a * opacity())
	if filled:
		draw_circle(Vector2.ZERO, radius, tint)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, tint, width, true)


func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


## Opacity share now: 1 until fade_from, then down to 0 at the end.
func opacity() -> float:
	var fade_time: float = duration - fade_from
	if fade_time <= 0.0:
		return 1.0 if _age < duration else 0.0
	return 1.0 - clampf((_age - fade_from) / fade_time, 0.0, 1.0)


func current_radius() -> float:
	var grow: float = duration if grow_seconds < 0.0 else grow_seconds
	var t: float = clampf(_age / grow, 0.0, 1.0) if grow > 0.0 else 1.0
	return lerpf(radius_from, radius_to, 1.0 - pow(1.0 - t, 2.0))


## True when the ring is at full size and full opacity (T-015 tests: the Fireball circle).
func is_whole() -> bool:
	return is_equal_approx(current_radius(), radius_to) and opacity() >= 1.0


func advance(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= duration:
		queue_free()
