class_name XpGem
extends Area2D
## Experience crystal (T-005): dropped by an enemy on death with the xp of its role
## (data/enemies.csv). Layer 5 pickups, no mask (conventions.md §6): the crystal checks the
## distance to the hero itself. Inside the hero's pickup_radius it flies to the hero and,
## on reaching the hero's circle, gives its experience once.

signal collected(amount: int)

## Flight speed towards the hero, px/s (looks only: faster than the hero's 220 so it catches up).
@export var fly_speed: float = 700.0
@export var radius: float = 6.0
@export var color: Color = Color(0.35, 0.9, 1.0)
@export var outline_color: Color = Color(1.0, 1.0, 1.0, 0.9)

var amount: int = 1
var target: Player = null

var _attracted: bool = false
var _collected: bool = false


func _physics_process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var size: float = radius * (1.6 if amount >= 10 else 1.0)
	var points: PackedVector2Array = [
		Vector2(0.0, -size * 1.4), Vector2(size, 0.0), Vector2(0.0, size * 1.4), Vector2(-size, 0.0),
	]
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, outline_color, 1.5, true)


## Starts flying once the hero is within pickup_radius; collects on reaching the hero.
## Returns true on the call that collected the crystal.
func advance(delta: float) -> bool:
	if _collected or not is_instance_valid(target) or target.is_dead():
		return false
	var to_hero: Vector2 = target.global_position - global_position
	if not _attracted and to_hero.length() <= target.pickup_radius:
		_attracted = true
	if not _attracted:
		return false
	var step: float = fly_speed * delta
	if to_hero.length() <= target.radius + step:
		collect()
		return true
	global_position += to_hero.normalized() * step
	return false


func is_attracted() -> bool:
	return _attracted


func is_collected() -> bool:
	return _collected


## Gives the experience to the hero once and removes the crystal.
func collect() -> void:
	if _collected:
		return
	_collected = true
	if is_instance_valid(target):
		target.add_xp(amount)
	collected.emit(amount)
	queue_free()
