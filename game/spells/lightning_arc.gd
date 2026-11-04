class_name LightningArc
extends Node2D
## Short lightning arcs of Shocking Grasp (T-012): a jagged line from the hero to every enemy
## it hit, instead of the T-007 flash circle. Lives on the hero (the start moves with him), the
## ends stay where the enemies were hit. Bends again every `flicker_seconds`, fades in `duration`
## and frees itself. The bends come from Dice.looks_float_range (looks only: no run rolls).

@export var duration: float = 0.18
## T-015: the hero's effects are more transparent than enemy warnings (alpha 0.7).
@export var color: Color = Color(0.75, 0.9, 1.0, 0.7)
@export var width: float = 3.0
## Pale core line over the arc (looks: «молния»).
@export var core_color: Color = Color(1.0, 1.0, 1.0, 0.65)
@export var core_width: float = 1.2
## Straight pieces per arc and how far a bend goes sideways, share of the arc length.
@export var segments: int = 6
@export var jitter: float = 0.12
@export var flicker_seconds: float = 0.05

## Arc ends, global positions (one per enemy hit).
var ends: Array[Vector2] = []

var _age: float = 0.0
var _flicker_left: float = 0.0
## Bent points of every arc in local coordinates, from the hero to the end.
var _paths: Array[PackedVector2Array] = []


func _ready() -> void:
	z_index = 5
	_bend()


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var fade: float = 1.0 - progress()
	for path: PackedVector2Array in _paths:
		draw_polyline(path, Color(color, color.a * fade), width, true)
		draw_polyline(path, Color(core_color, core_color.a * fade), core_width, true)


func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


## Number of arcs drawn (tests: one per enemy hit).
func arc_count() -> int:
	return ends.size()


func advance(delta: float) -> void:
	_age += delta
	_flicker_left -= delta
	if _flicker_left <= 0.0:
		_bend()
	queue_redraw()
	if _age >= duration:
		queue_free()


## New bent points for every arc: the inner points move sideways by up to jitter × length.
func _bend() -> void:
	_flicker_left = flicker_seconds
	_paths.clear()
	var pieces: int = maxi(segments, 1)
	for end_global: Vector2 in ends:
		var end: Vector2 = to_local(end_global) if is_inside_tree() else end_global - position
		var side: Vector2 = end.orthogonal().normalized()
		var reach: float = end.length() * jitter
		var path: PackedVector2Array = [Vector2.ZERO]
		for i: int in range(1, pieces):
			var along: Vector2 = end * (float(i) / pieces)
			path.append(along + side * Dice.looks_float_range(-reach, reach))
		path.append(end)
		_paths.append(path)
