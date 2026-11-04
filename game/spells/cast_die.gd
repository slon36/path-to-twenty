class_name CastDie
extends Node2D
## Big d20 over the hero on a manual cast (T-006, prototype.md §5, D-026, D-028).
## start() — faces run for the roll time; reveal() — the real face stays for hold_seconds and fades.
## Natural 20 — bigger and gold (prototype.md §8); «fizzle» under a 1 in the both-ways mode.
## The running faces are a fixed cycle, not Dice: looks must not change the run's rolls (conventions.md §4).
## T-011: the die can live on another canvas layer (the gold layer over the grey world of a natural
## 20); then it follows `anchor` (the hero's ManualCaster) at anchor_offset every frame.
## T-013: a Fate crit (16–19) is purple — edge, number and a purple flash behind the die that
## fades with it; a little bigger than a plain face, smaller than the gold natural 20.

## Seconds between shown faces while rolling.
@export var face_step: float = 0.03
## Seconds the result stays fully visible, then fades over fade_seconds.
@export var hold_seconds: float = 0.6
@export var fade_seconds: float = 0.3
@export var size: float = 46.0
@export var nat20_size: float = 70.0
@export var font_size: int = 40
@export var nat20_font_size: int = 72
@export var fizzle_font_size: int = 30
@export var body_color: Color = Color(0.16, 0.17, 0.24, 0.92)
@export var edge_color: Color = Color(0.85, 0.85, 0.95)
@export var number_color: Color = Color.WHITE
@export var gold_color: Color = Color(1.0, 0.8, 0.15)
@export var fizzle_color: Color = Color(0.7, 0.7, 0.75)
@export var fate_color: Color = Color(0.72, 0.38, 1.0)
@export var fate_size: float = 56.0
@export var fate_font_size: int = 54
## The purple flash behind the die: radius as a share of fate_size, start opacity.
@export var fate_flash_scale: float = 1.9
@export var fate_flash_alpha: float = 0.55

## Face on the die now (cycling while rolling, the result after reveal).
var shown_face: int = 20
var is_nat20: bool = false
var is_fizzle: bool = false
## Fate crit below 20 (T-013): purple.
var is_fate: bool = false

## Node the die follows when it is not its child (T-011); null — the die stays where its parent puts it.
var anchor: Node2D = null
var anchor_offset: Vector2 = Vector2.ZERO

var _rolling: bool = false
var _age: float = 0.0
var _left: float = 0.0
var _font: Font = null


func _ready() -> void:
	_font = ThemeDB.fallback_font
	z_index = 20
	visible = false


func _process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var fate: bool = is_fate and not _rolling and not is_nat20
	var radius: float = nat20_size if is_nat20 and not _rolling else (fate_size if fate else size)
	var edge: Color = gold_color if is_nat20 and not _rolling else (fate_color if fate else edge_color)
	if fate:
		var flash: float = clampf(_left / (hold_seconds + fade_seconds), 0.0, 1.0) if hold_seconds + fade_seconds > 0.0 else 1.0
		draw_circle(Vector2.ZERO, radius * lerpf(fate_flash_scale, 1.1, flash), Color(fate_color, fate_flash_alpha * flash))
	var points: PackedVector2Array = []
	for i: int in 6:
		points.append(Vector2.from_angle(TAU * i / 6.0 - PI / 2.0 + _spin()) * radius)
	draw_colored_polygon(points, body_color)
	points.append(points[0])
	draw_polyline(points, edge, 4.0, true)
	# Inner triangle: the front face of a d20.
	var inner: PackedVector2Array = []
	for i: int in 3:
		inner.append(Vector2.from_angle(TAU * i / 3.0 - PI / 2.0 + _spin()) * radius * 0.62)
	inner.append(inner[0])
	draw_polyline(inner, Color(edge, 0.45), 2.0, true)
	var text_size: int = nat20_font_size if is_nat20 and not _rolling else (fate_font_size if fate else font_size)
	var color: Color = gold_color if is_nat20 and not _rolling else (fate_color if fate else number_color)
	_draw_centered(str(shown_face), Vector2.ZERO, text_size, color)
	if is_fizzle and not _rolling:
		_draw_centered(tr("UI_CAST_FIZZLE"), Vector2(0.0, radius + fizzle_font_size), fizzle_font_size, fizzle_color)


## Starts the rolling look: faces run until reveal().
func start() -> void:
	_rolling = true
	_age = 0.0
	is_nat20 = false
	is_fizzle = false
	is_fate = false
	modulate.a = 1.0
	visible = true
	queue_redraw()


## Shows the real face. nat20 — big gold; fizzle — «fizzle» under it; fate — purple (T-013).
func reveal(face: int, nat20: bool, fizzle: bool, fate: bool = false) -> void:
	_rolling = false
	shown_face = face
	is_nat20 = nat20
	is_fizzle = fizzle
	is_fate = fate and not nat20
	_left = hold_seconds + fade_seconds
	modulate.a = 1.0
	visible = true
	queue_redraw()


func is_rolling() -> bool:
	return _rolling


func advance(delta: float) -> void:
	follow_anchor()
	if not visible:
		return
	if _rolling:
		_age += delta
		shown_face = (floori(_age / face_step) * 7) % 20 + 1
		queue_redraw()
		return
	_left -= delta
	if is_fate:
		queue_redraw()  # the purple flash shrinks
	modulate.a = clampf(_left / fade_seconds, 0.0, 1.0) if fade_seconds > 0.0 else 1.0
	if _left <= 0.0:
		visible = false


## Moves the die over its anchor (T-011: the die on the gold layer follows the hero).
func follow_anchor() -> void:
	if is_instance_valid(anchor):
		global_position = anchor.global_position + anchor_offset


func _spin() -> float:
	return _age * 14.0 if _rolling else 0.0


func _draw_centered(text: String, at: Vector2, text_size: int, color: Color) -> void:
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	var origin: Vector2 = at + Vector2(-width / 2.0, text_size * 0.35)
	draw_string_outline(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, 6, Color(0, 0, 0, 0.9))
	draw_string(_font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, color)
