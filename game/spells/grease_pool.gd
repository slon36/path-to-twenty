class_name GreasePool
extends Node2D
## Grease (T-019, D-041, SRD 5.2.1, prototype.md §4b): a square puddle of size × size px for
## duration seconds. An enemy whose circle touches it makes a DEX save against dc when it enters
## and then once every save_every seconds while it stays; a failed save — Prone for prone_seconds
## (speed ×prone_speed). The puddle does not burn (SRD Grease, unlike Web): fire passes over it.
## The ManualCaster creates it; it ticks itself (pausable with the world) or by advance() in tests.

## An enemy made its save against the puddle (for tests and the bot).
signal save_made(enemy: Enemy, saved: bool)

## Float slack for timers that step by 1/60 s.
const TIME_EPSILON: float = 0.0001

## Side of the square, px (SRD: 10-foot square = 75 px; prototype.md §4b: 150 × 150).
var size: float = 150.0
var duration: float = 10.0
var save_every: float = 1.0
var prone_seconds: float = 2.0
var prone_speed: float = 0.5
## Save DC of the hero at cast time.
var dc: int = 13
## Looks.
var fill_color: Color = Color(0.85, 0.75, 0.35, 0.28)
var edge_color: Color = Color(0.95, 0.85, 0.45, 0.6)
## The last fade_seconds the puddle fades out (looks).
var fade_seconds: float = 0.5

var _left: float = 0.0
## Enemies on the puddle: instance id → seconds until their next save. Keyed by id, not by the
## Enemy: a typed key cannot hold (or erase) an enemy that died on the puddle (found by the T-019 bot).
var _next_save: Dictionary[int, float] = {}


func _ready() -> void:
	_left = duration


func _physics_process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	var half: float = size / 2.0
	var alpha: float = 1.0 if fade_seconds <= 0.0 else clampf(_left / fade_seconds, 0.0, 1.0)
	var rect: Rect2 = Rect2(-half, -half, size, size)
	draw_rect(rect, Color(fill_color, fill_color.a * alpha), true)
	draw_rect(rect, Color(edge_color, edge_color.a * alpha), false, 3.0)


## Grease does not burn (SRD): fire (Fireball, a fire Chromatic Orb, Burning) leaves it as it is.
static func is_flammable() -> bool:
	return false


func time_left() -> float:
	return _left


## True when a circle (center, radius) touches the square of side `side` around square_center.
static func square_touches_circle(square_center: Vector2, side: float, center: Vector2, radius: float) -> bool:
	var half: float = side / 2.0
	var closest: Vector2 = Vector2(
		clampf(center.x, square_center.x - half, square_center.x + half),
		clampf(center.y, square_center.y - half, square_center.y + half))
	return closest.distance_squared_to(center) <= radius * radius


## Living enemies whose circle touches a square of side `side` around square_center.
static func enemies_on(tree: SceneTree, square_center: Vector2, side: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		if square_touches_circle(square_center, side, enemy.global_position, enemy.radius):
			result.append(enemy)
	return result


## Living enemies on this puddle now.
func enemies_inside() -> Array[Enemy]:
	return enemies_on(get_tree(), global_position, size)


## One step: saves on entering and every save_every seconds on the puddle; at the end the puddle
## goes. Returns the saves made in this step: [{"enemy", "save", "saved"}].
func advance(delta: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _left <= 0.0:
		return result
	_left -= delta
	# Only the enemies on the puddle now are kept: who left (or died) saves again on entering.
	var waits: Dictionary[int, float] = {}
	for enemy: Enemy in enemies_inside():
		var id: int = enemy.get_instance_id()
		var wait: float = _next_save[id] - delta if _next_save.has(id) else 0.0
		if wait <= TIME_EPSILON:
			result.append(_save(enemy))
			wait += save_every
		waits[id] = wait
	_next_save = waits
	if fade_seconds > 0.0 and _left < fade_seconds:
		queue_redraw()
	if _left <= TIME_EPSILON:
		_left = 0.0
		_next_save.clear()
		queue_free()
	return result


func _save(enemy: Enemy) -> Dictionary:
	var throw: Dictionary = enemy.save_against("DEX", dc)  # T-021: Restrained — Disadvantage
	var saved: bool = throw["saved"]
	if not saved:
		enemy.apply_prone(prone_seconds, prone_speed)
	save_made.emit(enemy, saved)
	return {"enemy": enemy, "save": throw["save"], "saved": saved}
