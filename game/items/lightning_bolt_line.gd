class_name LightningBoltLine
extends Node2D
## Lightning Bolt of the wand (T-016, prototype.md §4a): a pale band as wide as the damage line
## (38 px) and a jagged bright core from the hero to the line end. Bends again every
## flicker_seconds, fades in `duration` and frees itself. Bends come from Dice.looks_float_range
## (looks only: no run rolls).

@export var duration: float = 0.3
@export var color: Color = Color(0.6, 0.8, 1.0, 0.3)
@export var core_color: Color = Color(1.0, 1.0, 0.85, 0.7)
## Width of the band, px (= the damage line width, items.csv area_px).
@export var width: float = 38.0
@export var core_width: float = 5.0
@export var segments: int = 12
## How far a bend goes sideways, share of the band width.
@export var jitter: float = 0.4
@export var flicker_seconds: float = 0.05

## Line end relative to the start, px.
var end: Vector2 = Vector2(750.0, 0.0)

var _age: float = 0.0
var _flicker_left: float = 0.0
var _path: PackedVector2Array = []


func _ready() -> void:
	z_index = 5
	_bend()


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var fade: float = 1.0 - progress()
	draw_line(Vector2.ZERO, end, Color(color, color.a * fade), width, true)
	draw_polyline(_path, Color(core_color, core_color.a * fade), core_width, true)


func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func advance(delta: float) -> void:
	_age += delta
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_bend()
	queue_redraw()
	if _age >= duration:
		queue_free()


func _bend() -> void:
	_flicker_left = flicker_seconds
	var pieces: int = maxi(segments, 1)
	var side: Vector2 = end.orthogonal().normalized()
	var reach: float = width * jitter
	_path = [Vector2.ZERO]
	for i: int in range(1, pieces):
		_path.append(end * (float(i) / pieces) + side * Dice.looks_float_range(-reach, reach))
	_path.append(end)
