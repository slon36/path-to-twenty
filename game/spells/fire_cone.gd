class_name FireCone
extends Node2D
## Burning Hands effect (T-018): a fan of flame from the hero along +x (the node is rotated to the
## cast direction) that grows to `length` in grow_seconds and fades in `duration`. The fan is the
## damage cone (ManualCaster.cone_half_angle). Frees itself at the end. Looks only.

@export var duration: float = 0.35
@export var grow_seconds: float = 0.1
@export var length: float = 112.0
@export var half_angle: float = 0.46
@export var fill_color: Color = Color(1.0, 0.55, 0.15, 0.45)
@export var edge_color: Color = Color(1.0, 0.75, 0.3, 0.9)
@export var edge_width: float = 4.0
@export var arc_points: int = 16

var _age: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var fade: float = 1.0 - progress()
	var reach: float = current_length()
	var points: PackedVector2Array = [Vector2.ZERO]
	for i: int in arc_points + 1:
		var angle: float = -half_angle + 2.0 * half_angle * i / float(arc_points)
		points.append(Vector2.from_angle(angle) * reach)
	draw_colored_polygon(points, Color(fill_color, fill_color.a * fade))
	points.append(Vector2.ZERO)
	draw_polyline(points, Color(edge_color, edge_color.a * fade), edge_width, true)


## Share of the life gone, 0..1.
func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func current_length() -> float:
	if grow_seconds <= 0.0:
		return length
	return length * clampf(_age / grow_seconds, 0.2, 1.0)


func advance(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= duration:
		queue_free()
