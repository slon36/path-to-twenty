class_name Enemy
extends CharacterBody2D
## Enemy placeholder (T-003): reads its row from data/enemies.csv, runs straight to the hero,
## deals contact damage at most once per CONTACT_INTERVAL (own timer). Drawn as a circle.
## T-004: takes spell damage (damaged → damage numbers), can be Slowed. In group "enemies".
## T-005: xp from the xp column; the main scene drops an experience crystal on died.
## T-007: save_bonus from the save_bonus column (saving throws of Thunderwave and Fireball);
## Burning (Scorching Ray): 1 damage per second, a new hit refreshes the time, orange outline.

signal died(enemy: Enemy)
## style tells the damage number how to look (HitStyle.SYNERGY — orange, T-007).
signal damaged(enemy: Enemy, amount: int, is_crit: bool, style: HitStyle)

## NORMAL — a usual hit; SYNERGY — extra damage of a spell synergy (D-031), shown separately.
enum HitStyle { NORMAL, SYNERGY }

## Group of all living enemies: spells look for targets here.
const GROUP: StringName = &"enemies"

## Contact damage interval, s (prototype.md §6: «контактный урон — раз в 1 с»).
const CONTACT_INTERVAL: float = 1.0
## Float slack of timers that step by 1/60 s: 3 s of Burning must give its third tick.
const TIME_EPSILON: float = 0.0001

## Circle radius, px (T-003: крыса — радиус 12). Keep equal to the CollisionShape radius.
@export var radius: float = 12.0
## Placeholder colour (T-003: крыса — серая).
@export var body_color: Color = Color(0.62, 0.62, 0.64)
@export var outline_color: Color = Color(0.25, 0.25, 0.28)
## Tint while Slowed (T-004), so the owner can see Ray of Frost working.
@export var slowed_color: Color = Color(0.55, 0.8, 1.0)
## Outline while Burning (T-007: «горящий враг заметен — оранжевая обводка»).
@export var burning_outline_color: Color = Color(1.0, 0.5, 0.1)
@export var burning_outline_width: float = 4.0
## Extra gap, px, at which the enemy still counts as touching: solid bodies stop at the edge.
@export var contact_margin: float = 4.0

var enemy_id: String = ""
## Experience of the crystal this enemy drops on death (column xp, T-005).
var xp: int = 0
## Saving throw bonus, column save_bonus (T-007): d20 + save_bonus ≥ the hero's DC — half damage.
var save_bonus: int = 0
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
## Slowed (Ray of Frost): speed fraction removed and seconds left.
var _slow_fraction: float = 0.0
var _slow_left: float = 0.0
## Burning (Scorching Ray): damage per tick, seconds left, seconds until the next tick.
var _burn_damage: int = 0
var _burn_left: float = 0.0
var _burn_tick_left: float = 0.0


func _enter_tree() -> void:
	if health > 0.0:
		add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	tick_status(delta)
	if is_dead() or not active or not is_instance_valid(target):
		velocity = Vector2.ZERO
		return
	velocity = (target.global_position - global_position).normalized() * current_speed()
	move_and_slide()
	update_contact(delta, is_touching(target))


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, slowed_color if is_slowed() else body_color)
	if is_burning():
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, burning_outline_color, burning_outline_width, true)
	else:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, outline_color, 2.0, true)


## Living enemies whose circle touches a circle around center (spell areas: Thunderwave,
## Fireball, Shocking Grasp). A circle «touches» when the distance between centres is at most
## radius + the enemy's own radius.
static func in_radius(tree: SceneTree, center: Vector2, area_radius: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node: Node in tree.get_nodes_in_group(GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		var reach: float = area_radius + enemy.radius
		if center.distance_squared_to(enemy.global_position) <= reach * reach:
			result.append(enemy)
	return result


## Health at a run time: hp_base × (1 + hp_growth_per_min) ^ run_minutes (T-003).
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
	var row: Dictionary = Data.enemies.get(id, {})
	if row.is_empty():
		push_error("Enemy: unknown enemy id '%s'" % id)
		return false
	enemy_id = id
	max_health = health_at(float(row["hp_base"]), float(row["hp_growth_per_min"]), run_minutes)
	health = max_health
	speed = float(row["speed"])
	xp = int(row["xp"])
	save_bonus = int(row["save_bonus"])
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


## Lowers health and emits damaged (for damage numbers); at 0 leaves the group "enemies",
## emits died and removes the enemy. is_crit — natural 20 of an auto attack (D-028).
func take_damage(amount: int, is_crit: bool = false, style: HitStyle = HitStyle.NORMAL) -> void:
	if is_dead() or amount <= 0:
		return
	health = maxf(health - amount, 0.0)
	damaged.emit(self, amount, is_crit, style)
	if health == 0.0:
		active = false
		remove_from_group(GROUP)
		died.emit(self)
		queue_free()


func is_dead() -> bool:
	return health <= 0.0


## Slowed (prototype.md §4, Ray of Frost): speed −fraction for seconds.
## A new hit refreshes the time and does not stack: the stronger fraction stays.
func apply_slow(fraction: float, seconds: float) -> void:
	_slow_fraction = maxf(_slow_fraction, clampf(fraction, 0.0, 1.0)) if is_slowed() else clampf(fraction, 0.0, 1.0)
	_slow_left = maxf(_slow_left, seconds)
	queue_redraw()


func is_slowed() -> bool:
	return _slow_left > 0.0


func slow_time_left() -> float:
	return _slow_left


## Speed with conditions applied, px/s.
func current_speed() -> float:
	return speed * (1.0 - _slow_fraction) if is_slowed() else speed


## Burning (prototype.md §4, Scorching Ray): damage_per_second for seconds, the first tick
## one second after the hit. A new hit refreshes the time and does not stack (T-007).
func apply_burning(damage_per_second: int, seconds: float) -> void:
	if is_dead() or damage_per_second <= 0 or seconds <= 0.0:
		return
	if not is_burning():
		_burn_tick_left = 1.0
	_burn_damage = maxi(_burn_damage, damage_per_second)
	_burn_left = maxf(_burn_left, seconds)
	queue_redraw()


func is_burning() -> bool:
	return _burn_left > 0.0


func burning_time_left() -> float:
	return _burn_left


## Ticks timed conditions (Slowed, Burning).
func tick_status(delta: float) -> void:
	if is_dead():
		return
	if _slow_left > 0.0:
		_slow_left = maxf(_slow_left - delta, 0.0)
		if _slow_left == 0.0:
			_slow_fraction = 0.0
			queue_redraw()
	if _burn_left > 0.0:
		_tick_burning(delta)


func _tick_burning(delta: float) -> void:
	var step: float = minf(delta, _burn_left)
	_burn_left -= step
	_burn_tick_left -= step
	var ticks: int = 0
	while _burn_tick_left <= TIME_EPSILON:
		ticks += 1
		_burn_tick_left += 1.0
	var amount: int = _burn_damage * ticks
	if _burn_left <= TIME_EPSILON:
		_burn_left = 0.0
		_burn_damage = 0
		queue_redraw()
	if amount > 0:
		take_damage(amount)
