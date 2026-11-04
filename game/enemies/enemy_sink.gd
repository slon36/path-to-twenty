class_name EnemySink
extends Node2D
## A dead enemy «sinks» (T-015 step 1в): its circle shrinks from scale 1 to end_scale and fades
## out in `duration`, under the death particles. Looks only; frees itself at the end.

## Seconds of the sink (looks; the particles live 0.3 s, the sink a little less).
@export var duration: float = 0.22
@export var end_scale: float = 0.6

var radius: float = 12.0
var color: Color = Color.WHITE
var oval: bool = false
var angle: float = 0.0

var _age: float = 0.0


## Copies the enemy's look: radius, colour, oval silhouette and its facing.
func setup(enemy_radius: float, body_color: Color, is_oval: bool, facing: float) -> void:
	radius = enemy_radius
	color = body_color
	oval = is_oval
	angle = facing
	z_index = 3


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	if oval:
		draw_set_transform(Vector2.ZERO, angle, Vector2(Enemy.OVAL_LENGTH, Enemy.OVAL_WIDTH))
	draw_circle(Vector2.ZERO, radius, color)
	draw_set_transform(Vector2.ZERO)


func progress() -> float:
	return clampf(_age / duration, 0.0, 1.0) if duration > 0.0 else 1.0


func advance(delta: float) -> void:
	_age += delta
	var t: float = progress()
	scale = Vector2.ONE * lerpf(1.0, end_scale, t)
	modulate.a = 1.0 - t
	queue_redraw()
	if _age >= duration:
		queue_free()
