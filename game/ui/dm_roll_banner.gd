class_name DmRollBanner
extends Control
## DM Roll plaque at the top centre (T-009, prototype.md §7): a d20 spins for spin_seconds,
## then shows the face, the event name, its description and a bar of the time left.
## A timed event stays until it ends; an instant one (Inspiration, The DM Is Silent) — hold_seconds.
## Drawn in code; texts through tr() at draw time, so L switches the language at once.
## The spinning faces are a fixed cycle, not Dice: looks must not change the run's rolls
## (conventions.md §4, as CastDie).

## Seconds the die spins before the event shows (T-009: ~0.5 s).
@export var spin_seconds: float = 0.5
## Seconds an event without duration stays on screen.
@export var hold_seconds: float = 4.0
## Seconds between shown faces while spinning.
@export var face_step: float = 0.04
@export var panel_size: Vector2 = Vector2(860.0, 150.0)
## Distance from the top of the screen, px (under the run timer).
@export var top_offset: float = 96.0
@export var die_radius: float = 52.0
@export var name_font_size: int = 44
@export var desc_font_size: int = 30
@export var face_font_size: int = 40
@export var bar_height: float = 12.0
@export var panel_color: Color = Color(0.08, 0.09, 0.12, 0.88)
@export var die_body_color: Color = Color(0.16, 0.17, 0.24, 1.0)
@export var edge_color: Color = Color(0.85, 0.85, 0.95)
@export var text_color: Color = Color(0.92, 0.92, 0.95)
@export var bar_back_color: Color = Color(1.0, 1.0, 1.0, 0.15)
## Colour of the name and the bar by tone (dm_rolls.csv).
@export var tone_colors: Dictionary[String, Color] = {
	"bad": Color(1.0, 0.42, 0.35),
	"neutral": Color(0.8, 0.8, 0.85),
	"good": Color(1.0, 0.82, 0.25),
}

var dm_roll: DmRoll = null
## Face and event on the plaque now.
var face: int = 0
var event_id: String = ""
## Face drawn on the die (cycling while spinning).
var shown_face: int = 20

var _spin_left: float = 0.0
var _spin_age: float = 0.0
var _hold_left: float = 0.0
var _font: Font = null


func _ready() -> void:
	_font = ThemeDB.fallback_font
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -panel_size.x / 2.0
	offset_right = panel_size.x / 2.0
	offset_top = top_offset
	offset_bottom = top_offset + panel_size.y
	visible = false


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		queue_redraw()


## Follows a DmRoll: every roll shows the plaque.
func bind(roll: DmRoll) -> void:
	dm_roll = roll
	roll.rolled.connect(show_roll)


## Starts the plaque: the die spins, then the event shows.
func show_roll(rolled_face: int, id: String) -> void:
	face = rolled_face
	event_id = id
	_spin_left = spin_seconds
	_spin_age = 0.0
	_hold_left = hold_seconds
	visible = true
	queue_redraw()


func is_spinning() -> bool:
	return visible and _spin_left > 0.0


func is_shown() -> bool:
	return visible


## True when the event is still on: its timed effect goes on in the DmRoll.
func _event_running() -> bool:
	return dm_roll != null and dm_roll.current_event == event_id and not event_id.is_empty()


## Share of the bar, 1..0 (0 for an event without duration).
func bar_ratio() -> float:
	return dm_roll.time_left_ratio() if _event_running() else 0.0


## «Golden Hour — Experience ×2» (for tests and the log).
func title_text() -> String:
	return "%s — %s" % [tr(DmRoll.name_key(event_id)), tr(DmRoll.desc_key(event_id))]


func advance(delta: float) -> void:
	if not visible:
		return
	if _spin_left > 0.0:
		_spin_left -= delta
		_spin_age += delta
		shown_face = (floori(_spin_age / face_step) * 7) % 20 + 1
		if _spin_left <= 0.0:
			shown_face = face
		queue_redraw()
		return
	shown_face = face
	if DmRoll.duration_of(event_id) > 0.0:
		if not _event_running():
			visible = false
	else:
		_hold_left -= delta
		if _hold_left <= 0.0:
			visible = false
	queue_redraw()


func _draw() -> void:
	var tone: Color = tone_colors.get(DmRoll.tone_of(event_id), text_color)
	draw_rect(Rect2(Vector2.ZERO, panel_size), panel_color)
	draw_rect(Rect2(Vector2.ZERO, panel_size), Color(tone, 0.6), false, 3.0)
	var die_center: Vector2 = Vector2(die_radius + 24.0, panel_size.y / 2.0)
	_draw_die(die_center, tone)
	if _spin_left > 0.0:
		return
	var text_left: float = die_center.x + die_radius + 28.0
	var text_width: float = panel_size.x - text_left - 24.0
	_draw_text(tr(DmRoll.name_key(event_id)), Vector2(text_left, 52.0), name_font_size, tone, text_width)
	_draw_text(tr(DmRoll.desc_key(event_id)), Vector2(text_left, 96.0), desc_font_size, text_color, text_width)
	if DmRoll.duration_of(event_id) > 0.0:
		var bar: Rect2 = Rect2(Vector2(text_left, 118.0), Vector2(text_width, bar_height))
		draw_rect(bar, bar_back_color)
		draw_rect(Rect2(bar.position, Vector2(bar.size.x * bar_ratio(), bar.size.y)), tone)


func _draw_die(center: Vector2, tone: Color) -> void:
	var spin: float = _spin_age * 14.0 if _spin_left > 0.0 else 0.0
	var points: PackedVector2Array = []
	for i: int in 6:
		points.append(center + Vector2.from_angle(TAU * i / 6.0 - PI / 2.0 + spin) * die_radius)
	draw_colored_polygon(points, die_body_color)
	points.append(points[0])
	draw_polyline(points, edge_color if _spin_left > 0.0 else tone, 4.0, true)
	var inner: PackedVector2Array = []
	for i: int in 3:
		inner.append(center + Vector2.from_angle(TAU * i / 3.0 - PI / 2.0 + spin) * die_radius * 0.62)
	inner.append(inner[0])
	draw_polyline(inner, Color(edge_color, 0.45), 2.0, true)
	var text: String = str(shown_face)
	var width: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, face_font_size).x
	_draw_text(text, center + Vector2(-width / 2.0, face_font_size * 0.35), face_font_size, Color.WHITE, -1.0)


func _draw_text(text: String, at: Vector2, text_size: int, color: Color, width: float) -> void:
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, text_size, 6, Color(0, 0, 0, 0.9))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, width, text_size, color)
