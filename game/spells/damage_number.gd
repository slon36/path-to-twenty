class_name DamageNumber
extends Node2D
## Damage number over an enemy (T-004, prototype.md §8): rises and fades in `duration`.
## Normal hit — white; critical hit (natural 20, D-028) — bigger and yellow, no flash, no sound.
## Only digits, so no translation key (T-004).

## Seconds until the number is gone (T-004: ~0.6 s).
@export var duration: float = 0.6
## Rise over the whole duration, px.
@export var rise: float = 40.0
@export var font_size: int = 22
@export var crit_font_size: int = 34
@export var normal_color: Color = Color(1.0, 1.0, 1.0)
@export var crit_color: Color = Color(1.0, 0.85, 0.15)
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.85)

var amount: int = 0
var is_crit: bool = false

var _age: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _font: Font = null


func _ready() -> void:
	_start = position
	_font = ThemeDB.fallback_font
	z_index = 10


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var size: int = current_font_size()
	var text: String = str(amount)
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at: Vector2 = Vector2(-width / 2.0, 0.0)
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, outline_color)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, current_color())


func setup(value: int, crit: bool) -> void:
	amount = value
	is_crit = crit
	queue_redraw()


func current_font_size() -> int:
	return crit_font_size if is_crit else font_size


func current_color() -> Color:
	return crit_color if is_crit else normal_color


## Moves the number up and fades it; frees it at the end.
func advance(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	position = _start + Vector2(0.0, -rise * t)
	modulate.a = 1.0 - t * t
	if _age >= duration:
		queue_free()
