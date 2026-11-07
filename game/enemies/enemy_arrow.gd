class_name EnemyArrow
extends Area2D
## Arrow of the goblin archer (T-008, prototype.md §6). Layer 4 enemy_attacks, mask 1 player
## (conventions.md §6): it touches only the hero, flies through enemies and through the hero's
## spells. Flies straight at the point where the hero stood when it was shot, so a moving hero
## can dodge it. Hits the hero once and disappears.

signal hit(player: Player, amount: int)

## Seconds before an arrow that hit nothing disappears (~3 screen halves at 350 px/s; looks only).
@export var lifetime: float = 3.0
@export var length: float = 22.0
@export var color: Color = Color(0.95, 0.9, 0.7)
@export var head_color: Color = Color(1.0, 0.35, 0.25)

## px/s and damage — set by the archer from its numbers (prototype.md §6: 350 px/s, 2).
var speed: float = 350.0
var damage: int = 2
## Enemy id of the shooter (T-023: the run journal counts the hero's lost health by source).
var source_id: String = "goblin_archer"
var direction: Vector2 = Vector2.RIGHT

var _age: float = 0.0
var _spent: bool = false


func _ready() -> void:
	rotation = direction.angle()
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	draw_line(Vector2(-length, 0.0), Vector2.ZERO, color, 3.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(6.0, 0.0), Vector2(-4.0, -5.0), Vector2(-4.0, 5.0)]), head_color)


## Moves the arrow one step; after lifetime it disappears.
func advance(delta: float) -> void:
	if _spent:
		return
	_age += delta
	global_position += direction * speed * delta
	if _age >= lifetime:
		_spent = true
		queue_free()


func is_spent() -> bool:
	return _spent


## Hits the hero once (also called by the physics callback).
func strike(player: Player) -> void:
	if _spent or player == null:
		return
	_spent = true
	player.take_damage(damage, source_id)
	hit.emit(player, damage)
	queue_free()


func _on_body_entered(body: Node2D) -> void:
	var player: Player = body as Player
	if player != null:
		strike(player)
