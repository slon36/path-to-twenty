class_name SubclassBadge
extends Control
## Drawn icon of a subclass (T-013): Ruin — an orange burst, Fate — a purple d20.
## Used next to the level in the HUD and on the subclass choice cards. Drawn, not typed
## (no text, no font glyphs). Empty id — nothing is drawn.

## Colour of each subclass (looks only; Fate — the same purple as its crit, ManualCaster.fate_color).
const COLORS: Dictionary[String, Color] = {
	"ruin": Color(1.0, 0.5, 0.15),
	"fate": Color(0.72, 0.38, 1.0),
}
## Points of the Ruin burst.
const BURST_POINTS: int = 8

var subclass_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if not COLORS.has(subclass_id):
		return
	var color: Color = COLORS[subclass_id]
	var center: Vector2 = size / 2.0
	var radius: float = minf(size.x, size.y) / 2.0 - 2.0
	if subclass_id == "ruin":
		var points: PackedVector2Array = []
		for i: int in BURST_POINTS * 2:
			var length: float = radius if i % 2 == 0 else radius * 0.5
			points.append(center + Vector2.from_angle(TAU * i / (BURST_POINTS * 2.0) - PI / 2.0) * length)
		draw_colored_polygon(points, color)
		draw_circle(center, radius * 0.28, Color(1.0, 0.9, 0.5))
	else:
		var hexagon: PackedVector2Array = []
		for i: int in 6:
			hexagon.append(center + Vector2.from_angle(TAU * i / 6.0 - PI / 2.0) * radius)
		draw_colored_polygon(hexagon, Color(color, 0.35))
		hexagon.append(hexagon[0])
		draw_polyline(hexagon, color, 3.0, true)
		var inner: PackedVector2Array = []
		for i: int in 3:
			inner.append(center + Vector2.from_angle(TAU * i / 3.0 - PI / 2.0) * radius * 0.62)
		inner.append(inner[0])
		draw_polyline(inner, color, 2.0, true)


func set_subclass(id: String) -> void:
	subclass_id = id
	visible = not id.is_empty()
	queue_redraw()
