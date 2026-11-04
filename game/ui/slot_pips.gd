class_name SlotPips
extends Control
## Spell slots of one circle drawn as circles «●●○» (T-006): filled — ready, ring — recharging.
## Drawn, not typed: the default font of the web build may have no ● and ○ glyphs.
## T-013: flash() — the pips glow white and bigger for flash_seconds (a Fate crit gave a slot back).

const SLOT_FULL: String = "●"
const SLOT_EMPTY: String = "○"

@export var pip_radius: float = 11.0
@export var gap: float = 10.0
@export var color: Color = Color(0.6, 0.8, 1.0)
@export var flash_color: Color = Color(1.0, 1.0, 1.0)
@export var flash_seconds: float = 0.4
## Pip radius at the start of the flash, as a share of pip_radius.
@export var flash_scale: float = 1.5

var current: int = 0
var maximum: int = 0

var _flash_left: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0.0, pip_radius * 2.0 + 6.0)


func _process(delta: float) -> void:
	if _flash_left <= 0.0:
		return
	_flash_left = maxf(_flash_left - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	var step: float = pip_radius * 2.0 + gap
	var start_x: float = (size.x - (maximum * step - gap)) / 2.0 + pip_radius
	var glow: float = clampf(_flash_left / flash_seconds, 0.0, 1.0) if flash_seconds > 0.0 else 0.0
	for i: int in maximum:
		var at: Vector2 = Vector2(start_x + i * step, size.y / 2.0)
		if i < current:
			draw_circle(at, pip_radius * lerpf(1.0, flash_scale, glow), color.lerp(flash_color, glow))
		else:
			draw_arc(at, pip_radius - 1.5, 0.0, TAU, 32, color, 3.0, true)


func set_slots(now: int, most: int) -> void:
	if now == current and most == maximum:
		return
	current = now
	maximum = most
	queue_redraw()


## Flash of the pips: a slot came back (T-013, Fate crit).
func flash() -> void:
	_flash_left = flash_seconds
	queue_redraw()


func is_flashing() -> bool:
	return _flash_left > 0.0


## The same slots as text: 1 of 2 → «●○» (tests, logs).
static func slot_text(now: int, most: int) -> String:
	return SLOT_FULL.repeat(now) + SLOT_EMPTY.repeat(maxi(most - now, 0))


func text() -> String:
	return slot_text(current, maximum)
