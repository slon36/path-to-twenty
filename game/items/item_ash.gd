class_name ItemAsh
extends Node2D
## A wand crumbles to ash on its last charge (T-016, prototype.md §4a: «пепел ≤ 0,5 с»): grey
## flakes fall apart from the hero and fade in `duration`, then the node frees itself.
## Directions come from Dice.looks_float_range (looks only: no run rolls).

@export var duration: float = 0.5
@export var flakes: int = 14
@export var color: Color = Color(0.55, 0.55, 0.58, 0.9)
@export var flake_size: float = 5.0
## Flakes fly out this far, px, and sink by `sink` px.
@export var spread: float = 50.0
@export var sink: float = 24.0

var _age: float = 0.0
var _directions: Array[Vector2] = []


func _ready() -> void:
	z_index = 6
	for i: int in flakes:
		var angle: float = Dice.looks_float_range(0.0, TAU)
		_directions.append(Vector2.from_angle(angle) * Dice.looks_float_range(0.4, 1.0))


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var t: float = progress()
	var tint: Color = Color(color, color.a * (1.0 - t))
	for direction: Vector2 in _directions:
		var at: Vector2 = direction * spread * t + Vector2(0.0, sink * t * t)
		var half: float = flake_size * (1.0 - 0.5 * t) / 2.0
		draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), tint)


func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func advance(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _age >= duration:
		queue_free()
