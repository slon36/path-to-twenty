class_name Enemy
extends CharacterBody2D
## Enemy placeholder (T-003): reads its row from data/enemies.csv, runs straight to the hero,
## deals contact damage at most once per CONTACT_INTERVAL (own timer). Drawn as a circle.

signal died(enemy: Enemy)

## Contact damage interval, s (prototype.md §6: «контактный урон — раз в 1 с»).
const CONTACT_INTERVAL: float = 1.0

## Circle radius, px (T-003: крыса — радиус 12). Keep equal to the CollisionShape radius.
@export var radius: float = 12.0
## Placeholder colour (T-003: крыса — серая).
@export var body_color: Color = Color(0.62, 0.62, 0.64)
@export var outline_color: Color = Color(0.25, 0.25, 0.28)
## Extra gap, px, at which the enemy still counts as touching: solid bodies stop at the edge.
@export var contact_margin: float = 4.0

## Content tables, loaded once for all enemies.
static var _data: GameData = null

var enemy_id: String = ""
var max_health: float = 1.0
var health: float = 1.0
## px/s, column speed.
var speed: float = 0.0
## Contact damage range, column damage ("1" or "8-12").
var damage_min: int = 0
var damage_max: int = 0
var target: Player = null
## False — the enemy stands still and does not hit (hero died).
var active: bool = true

var _contact_cooldown: float = 0.0


func _physics_process(delta: float) -> void:
	if not active or not is_instance_valid(target):
		velocity = Vector2.ZERO
		return
	velocity = (target.global_position - global_position).normalized() * speed
	move_and_slide()
	update_contact(delta, is_touching(target))


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, outline_color, 2.0, true)


## Shared GameData, loaded on first use.
static func game_data() -> GameData:
	if _data == null:
		_data = GameData.new()
		_data.load_all()
	return _data


## Health at a run time: hp_at_min1 × (1 + hp_growth_per_min) ^ run_minutes (T-003).
static func health_at(base_health: float, growth_per_min: float, run_minutes: float) -> float:
	return base_health * pow(1.0 + growth_per_min, run_minutes)


## Parses the damage column: "1" → (1, 1), "8-12" → (8, 12).
static func parse_damage(text: String) -> Vector2i:
	var parts: PackedStringArray = text.split("-")
	if parts.size() == 2 and parts[0].is_valid_int() and parts[1].is_valid_int():
		return Vector2i(parts[0].to_int(), parts[1].to_int())
	if text.is_valid_int():
		return Vector2i(text.to_int(), text.to_int())
	push_error("Enemy: cannot parse damage '%s'" % text)
	return Vector2i.ZERO


## Fills the enemy from its enemies.csv row. Returns false if the id is unknown.
func setup(id: String, run_minutes: float) -> bool:
	var row: Dictionary = game_data().enemies.get(id, {})
	if row.is_empty():
		push_error("Enemy: unknown enemy id '%s'" % id)
		return false
	enemy_id = id
	max_health = health_at(float(row["hp_at_min1"]), float(row["hp_growth_per_min"]), run_minutes)
	health = max_health
	speed = float(row["speed"])
	var damage: Vector2i = parse_damage(row["damage"])
	damage_min = damage.x
	damage_max = damage.y
	_contact_cooldown = 0.0
	return true


## True when the hero's circle touches this enemy's circle (with contact_margin).
func is_touching(hero: Player) -> bool:
	var reach: float = radius + hero.radius + contact_margin
	return global_position.distance_squared_to(hero.global_position) <= reach * reach


## Ticks the contact timer; while touching, hits the target at most once per CONTACT_INTERVAL.
## Returns true when a hit happened this call.
func update_contact(delta: float, touching: bool) -> bool:
	_contact_cooldown = maxf(_contact_cooldown - delta, 0.0)
	if not touching or _contact_cooldown > 0.0 or not active:
		return false
	_contact_cooldown = CONTACT_INTERVAL
	if is_instance_valid(target):
		target.take_damage(roll_contact_damage())
	return true


## Damage of one contact hit: fixed, or a roll in the range through Dice.
func roll_contact_damage() -> int:
	if damage_max <= damage_min:
		return damage_min
	return Dice.roll(1, damage_max - damage_min + 1, damage_min - 1)


## Lowers health; at 0 emits died and removes the enemy (used by spells from T-004).
func take_damage(amount: float) -> void:
	if health <= 0.0 or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	if health == 0.0:
		active = false
		died.emit(self)
		queue_free()
