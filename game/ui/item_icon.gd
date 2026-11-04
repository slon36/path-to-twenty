class_name ItemIcon
extends Control
## Icon of a magic item, drawn in code (T-016): the wand — a short dark stick with a yellow
## lightning zigzag; the staff — a long stick with a purple orb. Fills its rect; "" draws nothing.

const COLORS: Dictionary[String, Color] = {
	HeroItems.WAND: Color(1.0, 0.9, 0.35),
	HeroItems.STAFF: Color(0.72, 0.45, 1.0),
}
const WOOD_COLOR: Color = Color(0.45, 0.3, 0.16)
const BACK_COLOR: Color = Color(0.1, 0.11, 0.15, 0.85)

var item_id: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_item(id: String) -> void:
	item_id = id
	queue_redraw()


func _draw() -> void:
	if item_id.is_empty():
		return
	var side: float = minf(size.x, size.y)
	var center: Vector2 = size / 2.0
	var color: Color = COLORS.get(item_id, Color.WHITE)
	draw_circle(center, side * 0.5, BACK_COLOR)
	draw_arc(center, side * 0.5 - 2.0, 0.0, TAU, 48, color, 3.0, true)
	var u: float = side / 100.0
	if item_id == HeroItems.STAFF:
		draw_line(center + Vector2(-26, 34) * u, center + Vector2(14, -18) * u, WOOD_COLOR, 7.0 * u, true)
		draw_circle(center + Vector2(20, -25) * u, 12.0 * u, color)
		draw_arc(center + Vector2(20, -25) * u, 16.0 * u, 0.0, TAU, 32, Color(color, 0.5), 2.0, true)
	else:
		draw_line(center + Vector2(-22, 26) * u, center + Vector2(4, 0) * u, WOOD_COLOR, 7.0 * u, true)
		var bolt: PackedVector2Array = [
			center + Vector2(4, 0) * u, center + Vector2(18, -10) * u, center + Vector2(10, -14) * u,
			center + Vector2(28, -30) * u,
		]
		draw_polyline(bolt, color, 4.0 * u, true)
