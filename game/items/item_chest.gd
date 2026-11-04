class_name ItemChest
extends Node2D
## Ogre chest (T-016, D-039, prototype.md §4a): the ogre leaves it where it died. It does not fly
## to the hero and does not vanish with time; when the hero's circle touches it, it emits touched
## once (the main scene pauses the game and shows the identification) and frees itself.
## Identification: d20 + the hero's INT modifier against identify_dc (10), in plain sight:
## natural 20 — both items (and the golden world, D-033); total ≥ DC — choose one, full charges;
## below — choose one, half charges (rounded up). With INT +4: 1–5 half, 6–19 full, 20 both.

signal touched(chest: ItemChest)

enum Identify { HALF, FULL, BOTH }

## Log names of the results (bot: «BOT chest roll N result R»).
const RESULT_NAMES: Dictionary[int, String] = {
	Identify.HALF: "half", Identify.FULL: "full", Identify.BOTH: "both",
}

## Identification DC (prototype.md §4a: Сл 10).
@export var identify_dc: int = 10
@export var radius: float = 22.0
@export var body_color: Color = Color(0.55, 0.36, 0.16)
@export var lid_color: Color = Color(0.7, 0.48, 0.2)
@export var trim_color: Color = Color(1.0, 0.82, 0.3)
## Soft pulse of the gold glow so the chest reads in a crowd (looks).
@export var glow_color: Color = Color(1.0, 0.85, 0.3, 0.35)
@export var glow_seconds: float = 1.2

var target: Player = null

var _opened: bool = false
var _age: float = 0.0


func _ready() -> void:
	z_index = 1


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _physics_process(_delta: float) -> void:
	check_touch()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_age * TAU / glow_seconds)
	draw_circle(Vector2.ZERO, radius * lerpf(1.3, 1.7, pulse), Color(glow_color, glow_color.a * (0.6 + 0.4 * pulse)))
	var box: Rect2 = Rect2(Vector2(-radius, -radius * 0.55), Vector2(radius * 2.0, radius * 1.3))
	draw_rect(box, body_color)
	draw_rect(Rect2(box.position - Vector2(0.0, radius * 0.35), Vector2(box.size.x, radius * 0.45)), lid_color)
	draw_rect(Rect2(box.position - Vector2(0.0, radius * 0.35), Vector2(box.size.x, box.size.y + radius * 0.35)), trim_color, false, 3.0)
	draw_rect(Rect2(Vector2(-radius * 0.15, -radius * 0.25), Vector2(radius * 0.3, radius * 0.4)), trim_color)


## Opens once when the hero's circle touches the chest. Returns true on the call that opened it.
func check_touch() -> bool:
	if _opened or not is_instance_valid(target) or target.is_dead():
		return false
	var reach: float = radius + target.radius
	if global_position.distance_squared_to(target.global_position) > reach * reach:
		return false
	open()
	return true


## Opens the chest now (touch, or the bot that collects it at once).
func open() -> void:
	if _opened:
		return
	_opened = true
	touched.emit(self)
	queue_free()


func is_opened() -> bool:
	return _opened


## Result of an identification roll: face of the d20, INT modifier, DC.
static func identify(face: int, modifier: int, dc: int) -> Identify:
	if Dice.is_nat20(face):
		return Identify.BOTH
	return Identify.FULL if face + modifier >= dc else Identify.HALF


static func result_name(result: Identify) -> String:
	return RESULT_NAMES[result]
