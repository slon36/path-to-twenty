class_name Projectile
extends Area2D
## Spell projectile of an auto attack (T-004). Layer 3 player_attacks, mask 2 enemies
## (conventions.md §6): touches only enemies.
## Straight: flies in a fixed direction and hits the first enemy it touches.
## Homing (Magic Missile): flies straight at its target every frame and always reaches it;
## if the target dies on the way, takes the nearest living enemy (prototype.md §4).
## T-007: Scorching Ray rays are homing too (each to its own target) but can crit;
## they set the enemy Burning on hit.

signal hit(enemy: Enemy, amount: int, is_crit: bool)

## Seconds before a straight projectile that hit nothing disappears
## (stays alive ~1.3 screen widths at 900 px/s; stated here, not a balance number).
@export var lifetime: float = 2.5
@export var radius: float = 6.0

var speed: float = 600.0
var direction: Vector2 = Vector2.RIGHT
var homing: bool = false
var target: Enemy = null
var damage: DamageDice = null
var can_crit: bool = true
## Slowed applied on hit (Ray of Frost): fraction and seconds; 0 — none.
var slow_fraction: float = 0.0
var slow_seconds: float = 0.0
## Burning applied on hit (Scorching Ray): damage per second and seconds; 0 — none.
var burning_damage: int = 0
var burning_seconds: float = 0.0
var color: Color = Color.WHITE
## Damage source for the bot stats: the spell id (T-014).
var source: String = ""

var _age: float = 0.0
var _spent: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	advance(delta)


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.5, Color(1.0, 1.0, 1.0, 0.8))


## Moves the projectile one step. Homing ones check the hit themselves, so they never miss.
func advance(delta: float) -> void:
	if _spent:
		return
	_age += delta
	if homing:
		_advance_homing(delta)
		return
	global_position += direction * speed * delta
	if _age >= lifetime:
		_spent = true
		queue_free()


func is_spent() -> bool:
	return _spent


## Deals the damage of this projectile to an enemy once: crit roll (D-028), damage, Slowed.
func strike(enemy: Enemy) -> void:
	if _spent or not is_instance_valid(enemy) or enemy.is_dead():
		return
	_spent = true
	var result: Dictionary = damage.roll_hit(can_crit)
	if slow_fraction > 0.0:
		enemy.apply_slow(slow_fraction, slow_seconds)
	if burning_damage > 0:
		enemy.apply_burning(burning_damage, burning_seconds)
	enemy.take_damage(result["amount"], result["is_crit"], Enemy.HitStyle.NORMAL, source)
	hit.emit(enemy, result["amount"], result["is_crit"])
	queue_free()


func _advance_homing(delta: float) -> void:
	if not is_instance_valid(target) or target.is_dead():
		target = SpellCaster.nearest_enemy(get_tree(), global_position)
		if target == null:
			# Nobody left to chase: wait in place for the next enemy.
			return
	var to_target: Vector2 = target.global_position - global_position
	var reach: float = target.radius + radius
	var step: float = speed * delta
	if to_target.length() <= reach + step:
		global_position = target.global_position - to_target.normalized() * reach
		strike(target)
		return
	direction = to_target.normalized()
	global_position += direction * step
	rotation = direction.angle()


func _on_body_entered(body: Node2D) -> void:
	if homing:
		return
	var enemy: Enemy = body as Enemy
	if enemy != null:
		strike(enemy)
