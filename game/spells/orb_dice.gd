class_name OrbDice
extends Node2D
## The d8s of a Chromatic Orb hit over its target (T-019, D-041, looks only): one small die per roll
## with its face for duration seconds; faces that make a double (the orb leaps) are gold.
## Digits are not words — no translation key.

var faces: PackedInt32Array = []
var duration: float = 0.6
var color: Color = Color(1.0, 0.55, 0.15, 0.95)
var double_color: Color = Color(1.0, 0.85, 0.2, 1.0)
var die_size: float = 26.0
var gap: float = 6.0
var font_size: int = 20

var _left: float = 0.0


func _ready() -> void:
	z_index = 6  # under the enemy warnings (ThreatWarning.Z 7, T-015)
	_left = duration


func _process(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	modulate.a = clampf(_left / (duration * 0.3), 0.0, 1.0)


## Faces that appear more than once (the double of the leap).
static func doubled_faces(rolled: PackedInt32Array) -> PackedInt32Array:
	var result: PackedInt32Array = []
	for face: int in rolled:
		if rolled.count(face) > 1 and not result.has(face):
			result.append(face)
	return result


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	var doubles: PackedInt32Array = doubled_faces(faces)
	var width: float = faces.size() * die_size + maxf(faces.size() - 1, 0) * gap
	for i: int in faces.size():
		var x: float = -width / 2.0 + i * (die_size + gap)
		var rect: Rect2 = Rect2(x, -die_size / 2.0, die_size, die_size)
		var edge: Color = double_color if doubles.has(faces[i]) else color
		draw_rect(rect, Color(0.08, 0.08, 0.1, 0.85), true)
		draw_rect(rect, edge, false, 3.0 if doubles.has(faces[i]) else 2.0)
		var text: String = str(faces[i])
		var text_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		draw_string(font, Vector2(x + (die_size - text_size.x) / 2.0, font_size * 0.35), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, edge)
