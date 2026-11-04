class_name ChargePips
extends Control
## Charges of an item as dots (T-016, prototype.md §4a: «заряды точками»): filled — a charge,
## ring — spent. At most per_row dots in a row (the staff has 20). Drawn, not typed (as SlotPips).

@export var pip_radius: float = 6.0
@export var gap: float = 5.0
@export var per_row: int = 10
@export var color: Color = Color(1.0, 0.9, 0.35)

var current: int = 0
var maximum: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_size()


func _draw() -> void:
	var step: float = pip_radius * 2.0 + gap
	for i: int in maximum:
		var at: Vector2 = Vector2(pip_radius + (i % per_row) * step, pip_radius + floori(i / float(per_row)) * step)
		if i < current:
			draw_circle(at, pip_radius, color)
		else:
			draw_arc(at, pip_radius - 1.0, 0.0, TAU, 24, color, 2.0, true)


func set_charges(now: int, most: int) -> void:
	if now == current and most == maximum:
		return
	current = now
	maximum = most
	_update_size()
	queue_redraw()


## The same charges as text: 3 of 7 → «●●●○○○○» (tests).
func text() -> String:
	return SlotPips.slot_text(current, maximum)


func _update_size() -> void:
	var step: float = pip_radius * 2.0 + gap
	var rows: int = maxi(ceili(maximum / float(maxi(per_row, 1))), 1)
	custom_minimum_size = Vector2(mini(maxi(maximum, 1), per_row) * step, rows * step)
