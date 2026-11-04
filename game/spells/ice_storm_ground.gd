class_name IceStormGround
extends Node2D
## Ice Storm look (T-019, D-041, looks only): hail stones fall into the circle for hail_seconds,
## then the icy ground stays for duration seconds and fades. The slowing itself is done by the
## ManualCaster (its ground list), so the effect works in tests without this node.
## Stones are placed by the golden angle — no Dice rolls (the run rolls do not move).

var radius: float = 150.0
var duration: float = 2.0
var hail_seconds: float = 0.35
var stones: int = 14
var ground_color: Color = Color(0.75, 0.9, 1.0, 0.25)
var stone_color: Color = Color(0.95, 0.98, 1.0, 0.95)
## Stones fall from this height, px.
var fall_height: float = 140.0

var _time: float = 0.0


func _ready() -> void:
	z_index = 5


func _process(delta: float) -> void:
	_time += delta
	if _time >= duration:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var fade: float = clampf((duration - _time) / 0.4, 0.0, 1.0)
	draw_circle(Vector2.ZERO, radius, Color(ground_color, ground_color.a * fade))
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, Color(stone_color, 0.5 * fade), 2.0, true)
	if _time >= hail_seconds:
		return
	for i: int in stones:
		var share: float = sqrt((i + 0.5) / stones)
		var at: Vector2 = Vector2.from_angle(i * 2.39996) * radius * share
		var t: float = clampf(_time / hail_seconds + (i % 3) * 0.1, 0.0, 1.0)
		draw_circle(at + Vector2(0.0, -fall_height * (1.0 - t)), 5.0, stone_color)
