class_name DamageNumber
extends Node2D
## Damage number over an enemy (T-004, prototype.md §8): rises and fades in `duration`.
## Normal hit — white; critical hit (natural 20, D-028) — bigger and yellow, no flash, no sound.
## Only digits, so no translation key (T-004).
## T-007: synergy damage (Thunderwave on a Burning enemy) — orange, a bit bigger, shifted aside
## so it reads as a separate number.
## T-010: a hit taken by the boss shield — a grey «0» (blocked).
## T-015: hurry() — the number fades out within hurry_seconds (the main scene keeps ~30 on screen).

## Seconds until the number is gone (T-004: ~0.6 s).
@export var duration: float = 0.6
## Rise over the whole duration, px.
@export var rise: float = 40.0
@export var font_size: int = 22
@export var crit_font_size: int = 34
@export var normal_color: Color = Color(1.0, 1.0, 1.0)
@export var crit_color: Color = Color(1.0, 0.85, 0.15)
@export var synergy_font_size: int = 28
@export var synergy_color: Color = Color(1.0, 0.5, 0.1)
## Hit taken by a shield (T-010: «число урона 0 серым»).
@export var blocked_color: Color = Color(0.6, 0.6, 0.64)
## Shift of a synergy number from the enemy centre, px.
@export var synergy_offset: Vector2 = Vector2(22.0, -18.0)
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.85)
## A hurried number is gone this soon, s (T-015: «старые гаснут раньше»).
@export var hurry_seconds: float = 0.1

var amount: int = 0
var is_crit: bool = false
var is_synergy: bool = false
var is_blocked: bool = false

var _age: float = 0.0
var _start: Vector2 = Vector2.ZERO
var _font: Font = null
var _hurried: bool = false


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


func setup(value: int, crit: bool, synergy: bool = false, blocked: bool = false) -> void:
	amount = value
	is_crit = crit
	is_synergy = synergy
	is_blocked = blocked
	if synergy:
		position += synergy_offset
	queue_redraw()


func current_font_size() -> int:
	if is_synergy:
		return maxi(synergy_font_size, crit_font_size if is_crit else font_size)
	return crit_font_size if is_crit else font_size


func current_color() -> Color:
	if is_blocked:
		return blocked_color
	if is_synergy:
		return synergy_color
	return crit_color if is_crit else normal_color


## Fades the number out within hurry_seconds (too many numbers on screen).
func hurry() -> void:
	if _hurried:
		return
	_hurried = true
	duration = minf(duration, _age + hurry_seconds)


func is_hurried() -> bool:
	return _hurried


## Moves the number up and fades it; frees it at the end.
func advance(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	position = _start + Vector2(0.0, -rise * t)
	modulate.a = 1.0 - t * t
	if _age >= duration:
		queue_free()
