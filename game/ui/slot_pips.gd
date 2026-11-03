class_name SlotPips
extends Control
## Spell slots of one circle drawn as circles «●●○» (T-006): filled — ready, ring — recharging.
## Drawn, not typed: the default font of the web build may have no ● and ○ glyphs.

const SLOT_FULL: String = "●"
const SLOT_EMPTY: String = "○"

@export var pip_radius: float = 11.0
@export var gap: float = 10.0
@export var color: Color = Color(0.6, 0.8, 1.0)

var current: int = 0
var maximum: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, pip_radius * 2.0 + 6.0)


func _draw() -> void:
	var step: float = pip_radius * 2.0 + gap
	var start_x: float = (size.x - (maximum * step - gap)) / 2.0 + pip_radius
	for i: int in maximum:
		var at: Vector2 = Vector2(start_x + i * step, size.y / 2.0)
		if i < current:
			draw_circle(at, pip_radius, color)
		else:
			draw_arc(at, pip_radius - 1.5, 0.0, TAU, 32, color, 3.0, true)


func set_slots(now: int, most: int) -> void:
	if now == current and most == maximum:
		return
	current = now
	maximum = most
	queue_redraw()


## The same slots as text: 1 of 2 → «●○» (tests, logs).
static func slot_text(now: int, most: int) -> String:
	return SLOT_FULL.repeat(now) + SLOT_EMPTY.repeat(maxi(most - now, 0))


func text() -> String:
	return slot_text(current, maximum)
