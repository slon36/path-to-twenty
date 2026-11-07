class_name StatusWord
extends Node2D
## A short word over an enemy (T-021): «immune», «restrained», «paralyzed». The text is a translation
## key (tr at draw time); it rises a little and fades in duration. Looks only.

## Seconds until the word is gone.
@export var duration: float = 0.9
## Rise over the whole duration, px.
@export var rise: float = 24.0
@export var font_size: int = 18
@export var color: Color = Color(0.92, 0.92, 0.95)
@export var outline_color: Color = Color(0.0, 0.0, 0.0, 0.85)

## Translation key of the word.
var key: String = ""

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
	var text: String = shown_text()
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at: Vector2 = Vector2(-width / 2.0, 0.0)
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 4, outline_color)
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## The word in the current language.
func shown_text() -> String:
	return tr(key)


## Moves the word up and fades it; frees it at the end.
func advance(delta: float) -> void:
	_age += delta
	var t: float = clampf(_age / duration, 0.0, 1.0)
	position = _start + Vector2(0.0, -rise * t)
	modulate.a = 1.0 - t * t
	if _age >= duration:
		queue_free()
