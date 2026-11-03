extends Node2D
## Background grid around a point, so movement is visible (T-001 placeholder).

@export var cell_size: float = 64.0
@export var line_color: Color = Color(1.0, 1.0, 1.0, 0.08)
@export var axis_color: Color = Color(1.0, 1.0, 1.0, 0.25)

var _center_cell: Vector2i = Vector2i.ZERO


## Moves the drawn area to follow a world position. Redraws only when the cell changes.
func set_center(world_position: Vector2) -> void:
	var cell: Vector2i = Vector2i((world_position / cell_size).floor())
	if cell != _center_cell:
		_center_cell = cell
		queue_redraw()


func _draw() -> void:
	var half_size: Vector2 = get_viewport_rect().size * 0.5 + Vector2(cell_size, cell_size) * 2.0
	var cells_x: int = ceili(half_size.x / cell_size)
	var cells_y: int = ceili(half_size.y / cell_size)
	var top: float = (_center_cell.y - cells_y) * cell_size
	var bottom: float = (_center_cell.y + cells_y) * cell_size
	var left: float = (_center_cell.x - cells_x) * cell_size
	var right: float = (_center_cell.x + cells_x) * cell_size
	for i: int in range(_center_cell.x - cells_x, _center_cell.x + cells_x + 1):
		var x: float = i * cell_size
		draw_line(Vector2(x, top), Vector2(x, bottom), axis_color if i == 0 else line_color, 2.0)
	for j: int in range(_center_cell.y - cells_y, _center_cell.y + cells_y + 1):
		var y: float = j * cell_size
		draw_line(Vector2(left, y), Vector2(right, y), axis_color if j == 0 else line_color, 2.0)
