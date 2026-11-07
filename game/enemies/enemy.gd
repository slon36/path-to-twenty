class_name Enemy
extends CharacterBody2D
## Enemy placeholder (T-003): reads its row from data/enemies.csv, runs straight to the hero,
## deals contact damage at most once per CONTACT_INTERVAL (own timer). Drawn as a circle.
## T-004: takes spell damage (damaged → damage numbers), can be Slowed. In group "enemies".
## T-005: xp from the xp column; the main scene drops an experience crystal on died.
## T-007: save_bonus from the save_bonus column (saving throws of Thunderwave and Fireball);
## Burning (Scorching Ray): 1 damage per second, a new hit refreshes the time, orange outline.
## T-008: every role has its own look (LOOKS: colour, radius, shape; game-bible.md §8 — readable
## in a crowd by silhouette and colour); the collision circle follows the radius. Roles with their
## own behaviour extend this script: GoblinArcher (keeps distance, arrows), Ogre (charge).
## T-010: BoneWarden (boss, shielded while its BoneTotems stand); HitStyle.BLOCKED — a hit the
## boss shield took (amount 0, grey number); immovable — Thunderwave does not push it (totems).
## T-011: a hit makes the body white for hit_flash_seconds; burst_color() — colour of the death
## particles (the main scene makes them).
## T-012: Shocked (Shocking Grasp) for a short time: no contact damage and the enemy stands still;
## moves_while_shocked (the boss) — only no contact damage, it keeps walking.
## T-013: while Shocked the enemy has a light blue outline (outside the Burning one when both).
## T-014: every hit names its source (spell id, "burning", "synergy"; DamageStats.SOURCES) and
## damage_dealt reports the health it really took (for the bot damage stats).
## T-019 (D-041, Grease): Prone for a short time — speed ×prone factor (0.5) and the body is drawn
## lying flat (wide and low, darker), so the owner sees who fell.
## T-021 (D-041, SRD 5.2.1 conditions, prototype.md §4b): creature_type (enemies.csv: Hold Person takes
## humanoids only). Restrained (Web): speed 0, DEX saves with Disadvantage (two d20, the lower);
## grey threads over the body. Paralyzed (Hold Person): speed 0, no attacks, STR and DEX saves fail;
## a repeat WIS save every resave_every s ends it; pale violet look. Saves go through save_against().
## A fire hit (source type fire, or damage_type "fire") calls FIRE_GROUP (webs) with its circle.
## T-022 (D-040, SRD 5.2.1 Zombie — Undead Fortitude, prototype.md §4b): a hit that brings a zombie to 0 HP
## makes it roll a CON save (save_bonus, +3) against DC 5 + the damage of that hit; success — it stays at
## 1 HP (green flash; the main scene shows «rises»). Not against a crit (natural 20, Fate 16–20, a hit on
## a Paralyzed enemy) or Radiant damage. Every lethal hit rolls again (as in the SRD).

signal died(enemy: Enemy)
## style tells the damage number how to look (HitStyle.SYNERGY — orange, T-007).
signal damaged(enemy: Enemy, amount: int, is_crit: bool, style: HitStyle)
## Health this hit really took (overkill not counted; a blocked hit — 0) and its source (T-014).
signal damage_dealt(enemy: Enemy, amount: int, source: String)
## Paralyzed ended (T-021): saved — a repeat save ended it; false — its time ran out.
signal paralysis_ended(enemy: Enemy, saved: bool)
## Undead Fortitude (T-022) on a lethal hit of amount: rolled — a CON save was made (saved — stays at 1 HP);
## false — the hit was a crit or Radiant, no save (it dies).
signal fortitude_checked(enemy: Enemy, amount: int, rolled: bool, saved: bool)

## NORMAL — a usual hit; SYNERGY — extra damage of a spell synergy (D-031), shown separately;
## BLOCKED — the hit was taken by a shield (boss with standing totems, T-010): amount 0.
enum HitStyle { NORMAL, SYNERGY, BLOCKED }
## Silhouette of a role: CIRCLE; OVAL — stretched along the moving direction (wolf).
enum Shape { CIRCLE, OVAL }

## Damage source of Burning ticks (T-014, DamageStats).
const BURNING_SOURCE: String = "burning"
## Group of all living enemies: spells look for targets here.
const GROUP: StringName = &"enemies"
## Nodes told about every fire hit on an enemy (T-021: webs burn): on_fire_hit(center, radius).
const FIRE_GROUP: StringName = &"fire_listeners"
## Damage sources that are fire whatever the spell row says (T-021): Burning ticks, the Thunderwave
## synergy «огненная волна», a burning web.
const FIRE_SOURCES: PackedStringArray = ["burning", "synergy", "web_fire"]
## Creature type of Hold Person targets (SRD 5.2.1: Humanoid).
const HUMANOID: String = "humanoid"
## Abilities that fail automatically while Paralyzed (SRD 5.2.1).
const PARALYZED_FAILS: PackedStringArray = ["STR", "DEX"]
## Enemies with Undead Fortitude (T-022, SRD 5.2.1 Zombie; the boss is our own, without it).
const FORTITUDE_ENEMIES: PackedStringArray = ["zombie"]
## Undead Fortitude: DC = FORTITUDE_DC_BASE + the damage of the hit, CON save (SRD 5.2.1 Zombie).
const FORTITUDE_DC_BASE: int = 5
const FORTITUDE_ABILITY: String = "CON"
## Damage type that Undead Fortitude does not stop (SRD 5.2.1).
const RADIANT: String = "radiant"

## Contact damage interval, s (prototype.md §6: «контактный урон — раз в 1 с»).
const CONTACT_INTERVAL: float = 1.0
## Float slack of timers that step by 1/60 s: 3 s of Burning must give its third tick.
const TIME_EPSILON: float = 0.0001

## Placeholder colours of the roles (T-008 step 4).
const RAT_COLOR: Color = Color(0.62, 0.62, 0.64)  # grey
const WOLF_COLOR: Color = Color(0.8, 0.62, 0.42)  # light brown
const ARCHER_COLOR: Color = Color(0.36, 0.78, 0.3)  # green
const ZOMBIE_COLOR: Color = Color(0.2, 0.4, 0.22)  # dark green
const OGRE_COLOR: Color = Color(0.62, 0.24, 0.16)  # red-brown
const BONE_COLOR: Color = Color(0.93, 0.91, 0.84)  # bone white (T-010 boss)
## Look of each enemy id: circle radius, px (also the collision radius), colour, silhouette
## (T-008 step 4: rat r12, wolf r14 oval, archer r12 + bow, zombie r16, ogre r32).
const LOOKS: Dictionary[String, Dictionary] = {
	"giant_rat": {"radius": 12.0, "color": RAT_COLOR, "shape": Shape.CIRCLE},
	"wolf": {"radius": 14.0, "color": WOLF_COLOR, "shape": Shape.OVAL},
	"goblin_archer": {"radius": 12.0, "color": ARCHER_COLOR, "shape": Shape.CIRCLE},
	"zombie": {"radius": 16.0, "color": ZOMBIE_COLOR, "shape": Shape.CIRCLE},
	"ogre": {"radius": 32.0, "color": OGRE_COLOR, "shape": Shape.CIRCLE},
	"bone_warden": {"radius": 40.0, "color": BONE_COLOR, "shape": Shape.CIRCLE},
}
## Oval (wolf): half-length and half-width as shares of the radius (looks only).
const OVAL_LENGTH: float = 1.35
const OVAL_WIDTH: float = 0.75

## Circle radius, px (T-003: крыса — радиус 12). setup() takes it from LOOKS and sets the
## CollisionShape to the same radius.
@export var radius: float = 12.0
## Placeholder colour (T-003: крыса — серая); setup() takes it from LOOKS.
@export var body_color: Color = RAT_COLOR
@export var outline_color: Color = Color(0.25, 0.25, 0.28)
## Tint while Slowed (T-004), so the owner can see Ray of Frost working.
@export var slowed_color: Color = Color(0.55, 0.8, 1.0)
## Outline while Burning (T-007: «горящий враг заметен — оранжевая обводка»).
@export var burning_outline_color: Color = Color(1.0, 0.5, 0.1)
@export var burning_outline_width: float = 4.0
## Outline while Shocked (T-013: «враг под Shocked получает голубой контур»).
@export var shocked_outline_color: Color = Color(0.45, 0.85, 1.0)
@export var shocked_outline_width: float = 4.0
## Extra gap, px, at which the enemy still counts as touching: solid bodies stop at the edge.
@export var contact_margin: float = 4.0
## White flash on a hit (T-011: 0.05 s of game time), colour of the body meanwhile.
@export var hit_flash_seconds: float = 0.05
@export var hit_flash_color: Color = Color.WHITE
## Prone look (T-019, looks only): the body is squashed to lie flat and a little darker.
@export var prone_draw_scale: Vector2 = Vector2(1.35, 0.55)
@export var prone_darken: float = 0.3
## Restrained look (T-021, looks only): grey web threads over the body.
@export var restrained_thread_color: Color = Color(0.86, 0.86, 0.86, 0.9)
## Paralyzed look (T-021, looks only): the body pales and gets a pale violet outline.
@export var paralyzed_fill_color: Color = Color(0.8, 0.78, 0.9)
@export var paralyzed_outline_color: Color = Color(0.85, 0.7, 1.0)
## Undead Fortitude look (T-022, looks only): a green flash of the body when the zombie rises.
@export var rise_flash_seconds: float = 0.35
@export var rise_flash_color: Color = Color(0.35, 1.0, 0.4)

var enemy_id: String = ""
## Column role: swarm, fast, ranged, tank, elite, boss.
var role: String = ""
var shape: Shape = Shape.CIRCLE
## Experience of the crystal this enemy drops on death (column xp, T-005).
var xp: int = 0
## Saving throw bonus, column save_bonus (T-007): d20 + save_bonus ≥ the hero's DC — half damage.
var save_bonus: int = 0
## Column creature_type (T-021): beast, humanoid, undead, giant.
var creature_type: String = ""
var max_health: float = 1.0
var health: float = 1.0
## px/s, column speed.
var speed: float = 0.0
## Speed multiplier of a DM Roll event (T-009, Restless Dead: 1.2); 1 — none. Set by the Spawner.
## The ogre's charge keeps its own charge_speed.
var speed_multiplier: float = 1.0
## Contact damage range, column damage ("1" or "8-12").
var damage_min: int = 0
var damage_max: int = 0
var target: Player = null
## False — the enemy stands still and does not hit (hero died).
var active: bool = true
## True — knockback (Thunderwave) does not move it (T-010: the boss totems stand still).
var immovable: bool = false
## True — Shocked does not stop it, only takes its contact damage (T-012: the boss).
var moves_while_shocked: bool = false

var _contact_cooldown: float = 0.0
## Slowed (Ray of Frost): speed fraction removed and seconds left.
var _slow_fraction: float = 0.0
var _slow_left: float = 0.0
## Burning (Scorching Ray): damage per tick, seconds left, seconds until the next tick.
var _burn_damage: int = 0
var _burn_left: float = 0.0
var _burn_tick_left: float = 0.0
## Seconds left of the white hit flash (T-011).
var _hit_flash_left: float = 0.0
## Seconds left of the green Undead Fortitude flash (T-022).
var _rise_flash_left: float = 0.0
## Seconds left of Shocked (T-012).
var _shock_left: float = 0.0
## Prone (T-019, Grease): seconds left and the speed factor meanwhile (0.5 — crawls).
var _prone_left: float = 0.0
var _prone_factor: float = 1.0
## Restrained (T-021, Web): seconds left.
var _restrained_left: float = 0.0
## Paralyzed (T-021, Hold Person): seconds left, seconds to the next repeat save, its DC and step.
var _paralyzed_left: float = 0.0
var _resave_left: float = 0.0
var _resave_dc: int = 0
var _resave_every: float = 0.0


func _enter_tree() -> void:
	if health > 0.0:
		add_to_group(GROUP)


func _physics_process(delta: float) -> void:
	tick_status(delta)
	tick_hit_flash(delta)
	if is_dead() or not active or not is_instance_valid(target):
		velocity = Vector2.ZERO
		return
	if is_paralyzed() or (is_shocked() and not moves_while_shocked):
		velocity = Vector2.ZERO  # T-012: stands still, its own clocks (charge, bow) wait too
	elif is_restrained():
		velocity = Vector2.ZERO  # T-021: held by a web, it still attacks
		hold(delta)
	else:
		move(delta)
	update_contact(delta, is_touching(target) and not is_shocked() and not is_paralyzed())
	if shape == Shape.OVAL:
		queue_redraw()  # the oval turns with the moving direction


## One step while Restrained (T-021): no movement; roles that attack from afar override it (archer).
func hold(_delta: float) -> void:
	pass


## One step of movement: straight to the hero. Roles with their own behaviour override it.
func move(_delta: float) -> void:
	velocity = (target.global_position - global_position).normalized() * current_speed()
	move_and_slide()


func _draw() -> void:
	var fill: Color = current_fill()
	var line_color: Color = burning_outline_color if is_burning() else outline_color
	if is_paralyzed() and not is_burning():
		line_color = paralyzed_outline_color
	var line_width: float = burning_outline_width if is_burning() else 2.0
	var squash: Vector2 = prone_draw_scale if is_prone() else Vector2.ONE
	if shape == Shape.OVAL:
		draw_set_transform(Vector2.ZERO, facing_angle(), Vector2(OVAL_LENGTH, OVAL_WIDTH) * squash)
	elif is_prone():
		draw_set_transform(Vector2.ZERO, 0.0, squash)
	draw_circle(Vector2.ZERO, radius, fill)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 24, line_color, line_width, true)
	if is_shocked():
		var shock_radius: float = radius + (line_width if is_burning() else 0.0)
		draw_arc(Vector2.ZERO, shock_radius, 0.0, TAU, 24, shocked_outline_color, shocked_outline_width, true)
	draw_set_transform(Vector2.ZERO)
	if is_restrained():
		_draw_threads()


## Web threads over a Restrained enemy (T-021): three grey strands across the body and a loose ring.
func _draw_threads() -> void:
	var r: float = radius * 1.15
	for i: int in 3:
		var angle: float = PI * i / 3.0 + 0.3
		var along: Vector2 = Vector2.from_angle(angle) * r
		draw_line(-along, along, restrained_thread_color, 1.5, true)
	draw_arc(Vector2.ZERO, radius * 0.7, 0.0, TAU, 12, Color(restrained_thread_color, 0.6), 1.0, true)


## Outline colours drawn now, inside out (T-013 tests): the base or Burning one, then Shocked.
func outline_colors() -> Array[Color]:
	var result: Array[Color] = [burning_outline_color if is_burning() else outline_color]
	if is_shocked():
		result.append(shocked_outline_color)
	return result


## Body colour now: white during the hit flash, blue while Slowed, else the role colour.
func current_fill() -> Color:
	if is_rise_flashing():
		return rise_flash_color
	if is_hit_flashing():
		return hit_flash_color
	if is_paralyzed():
		return body_color.lerp(paralyzed_fill_color, 0.6)
	var fill: Color = slowed_color if is_slowed() else body_color
	return fill.darkened(prone_darken) if is_prone() else fill


## Colour of the death particles (T-011): the role colour.
func burst_color() -> Color:
	return body_color


func is_hit_flashing() -> bool:
	return _hit_flash_left > 0.0


## Starts the white hit flash (T-011).
func start_hit_flash() -> void:
	_hit_flash_left = hit_flash_seconds
	queue_redraw()


func tick_hit_flash(delta: float) -> void:
	if _rise_flash_left > 0.0:
		_rise_flash_left = maxf(_rise_flash_left - delta, 0.0)
		if _rise_flash_left == 0.0:
			queue_redraw()
	if _hit_flash_left <= 0.0:
		return
	_hit_flash_left = maxf(_hit_flash_left - delta, 0.0)
	if _hit_flash_left == 0.0:
		queue_redraw()


func is_rise_flashing() -> bool:
	return _rise_flash_left > 0.0


## Angle the enemy faces, radians: the moving direction, or towards the hero when standing.
func facing_angle() -> float:
	if not velocity.is_zero_approx():
		return velocity.angle()
	if is_instance_valid(target):
		return (target.global_position - global_position).angle()
	return 0.0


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
	role = row["role"]
	apply_look(LOOKS.get(id, {}))
	max_health = health_at(float(row["hp_base"]), float(row["hp_growth_per_min"]), run_minutes)
	health = max_health
	speed = float(row["speed"])
	xp = int(row["xp"])
	save_bonus = int(row["save_bonus"])
	creature_type = str(row.get("creature_type", ""))
	var damage: Vector2i = parse_damage(row["damage"])
	damage_min = damage.x
	damage_max = damage.y
	_contact_cooldown = 0.0
	return true


## Radius, colour and silhouette from a LOOKS entry; the collision circle gets the same radius
## (a new shape per enemy: the scene's shape resource is shared by all instances).
func apply_look(look: Dictionary) -> void:
	radius = float(look.get("radius", radius))
	body_color = look.get("color", body_color)
	shape = look.get("shape", Shape.CIRCLE)
	var collision: CollisionShape2D = get_node_or_null(^"CollisionShape") as CollisionShape2D
	if collision != null:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = radius
		collision.shape = circle
	queue_redraw()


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
		target.take_damage(roll_contact_damage(), enemy_id)
	return true


## Damage of one contact hit: fixed, or a roll in the range through Dice.
func roll_contact_damage() -> int:
	if damage_max <= damage_min:
		return damage_min
	return Dice.roll(1, damage_max - damage_min + 1, damage_min - 1)


## Lowers health and emits damaged (for damage numbers); at 0 leaves the group "enemies",
## emits died and removes the enemy. is_crit — natural 20 of an auto attack (D-028).
## source — who dealt it (T-014: spell id, "burning", "synergy"; empty — DamageStats «other»).
## damage_type (T-021) — the type when the spell row does not tell it (Chromatic Orb: its element);
## empty — from the source. A fire hit tells FIRE_GROUP (webs catch fire).
func take_damage(amount: int, is_crit: bool = false, style: HitStyle = HitStyle.NORMAL, source: String = "",
		damage_type: String = "") -> void:
	if is_dead() or amount <= 0:
		return
	var floor_health: float = 0.0
	if float(amount) >= health and has_fortitude():
		var throw: Dictionary = fortitude_save(amount, is_crit, source, damage_type)
		if throw["saved"]:
			floor_health = 1.0
	var dealt: float = minf(float(amount), health - floor_health)
	health = maxf(health - amount, floor_health)
	start_hit_flash()
	if floor_health > 0.0:
		_rise_flash_left = rise_flash_seconds
	damaged.emit(self, amount, is_crit, style)
	damage_dealt.emit(self, roundi(dealt), source)
	if is_inside_tree() and is_fire(source, damage_type):
		get_tree().call_group(FIRE_GROUP, &"on_fire_hit", global_position, radius)
	if health == 0.0:
		active = false
		remove_from_group(GROUP)
		died.emit(self)
		queue_free()


func is_dead() -> bool:
	return health <= 0.0


## True for enemies with Undead Fortitude (T-022: the zombie).
func has_fortitude() -> bool:
	return FORTITUDE_ENEMIES.has(enemy_id)


## Undead Fortitude DC for a hit (SRD 5.2.1 Zombie: 5 + the damage taken).
static func fortitude_dc(amount: int) -> int:
	return FORTITUDE_DC_BASE + amount


## Undead Fortitude does not work against a crit or Radiant damage (SRD 5.2.1).
static func fortitude_applies(is_crit: bool, source: String, damage_type: String = "") -> bool:
	return not is_crit and damage_type_of(source, damage_type) != RADIANT


## Undead Fortitude on a lethal hit (T-022): a CON save against 5 + amount unless the hit is a crit or
## Radiant. Emits fortitude_checked. Returns {"rolled", "saved", "save", "dc"}.
func fortitude_save(amount: int, is_crit: bool, source: String = "", damage_type: String = "") -> Dictionary:
	var dc: int = fortitude_dc(amount)
	if not fortitude_applies(is_crit, source, damage_type):
		fortitude_checked.emit(self, amount, false, false)
		return {"rolled": false, "saved": false, "save": 0, "dc": dc}
	var throw: Dictionary = save_against(FORTITUDE_ABILITY, dc)
	fortitude_checked.emit(self, amount, true, throw["saved"])
	return {"rolled": true, "saved": throw["saved"], "save": throw["save"], "dc": dc}


## Damage type of a hit (T-022): damage_type when given, else the damage_type column of the source spell
## (Burning, synergy and the burning web — fire).
static func damage_type_of(source: String, damage_type: String = "") -> String:
	if not damage_type.is_empty():
		return damage_type
	if FIRE_SOURCES.has(source):
		return "fire"
	return str(Data.spells.get(source, {}).get("damage_type", ""))


## True when a hit is fire (T-021): damage_type when given, else Burning / synergy / web fire or the
## damage_type of the source spell row.
static func is_fire(source: String, damage_type: String = "") -> bool:
	return damage_type_of(source, damage_type) == "fire"


func is_humanoid() -> bool:
	return creature_type == HUMANOID


## A saving throw (T-021; SRD 5.2.1): d20 + save_bonus ≥ dc. Paralyzed — STR and DEX fail without a
## roll (save 0); Restrained — DEX with Disadvantage (two d20, the lower). Returns {"save", "saved"}.
func save_against(ability: String, dc: int) -> Dictionary:
	if is_paralyzed() and PARALYZED_FAILS.has(ability):
		return {"save": 0, "saved": false}
	var face: int = Dice.d20()
	if is_restrained() and ability == "DEX":
		face = mini(face, Dice.d20())
	var save: int = face + save_bonus
	return {"save": save, "saved": save >= dc}


## Restrained (T-021, Web; SRD condition): for seconds speed 0 and DEX saves with Disadvantage.
## A new one keeps the longer time.
func apply_restrained(seconds: float) -> void:
	if is_dead() or seconds <= 0.0:
		return
	if not is_restrained():
		queue_redraw()
	_restrained_left = maxf(_restrained_left, seconds)


## Frees a Restrained enemy at once (the web burned or ended).
func clear_restrained() -> void:
	if is_restrained():
		_restrained_left = 0.0
		queue_redraw()


func is_restrained() -> bool:
	return _restrained_left > 0.0


func restrained_time_left() -> float:
	return _restrained_left


## Paralyzed (T-021, Hold Person; SRD condition): for seconds no movement, no attacks, STR and DEX saves
## fail; every resave_every s a WIS save against dc — success ends it. A new one keeps the longer time.
func apply_paralyzed(seconds: float, dc: int, resave_every: float) -> void:
	if is_dead() or seconds <= 0.0:
		return
	if not is_paralyzed():
		_resave_left = resave_every
		queue_redraw()
	_paralyzed_left = maxf(_paralyzed_left, seconds)
	_resave_dc = dc
	_resave_every = resave_every


func is_paralyzed() -> bool:
	return _paralyzed_left > 0.0


func paralyzed_time_left() -> float:
	return _paralyzed_left


## Ends Paralyzed now; saved — a repeat save ended it (paralysis_ended).
func end_paralysis(saved: bool) -> void:
	if not is_paralyzed():
		return
	_paralyzed_left = 0.0
	_resave_left = 0.0
	queue_redraw()
	paralysis_ended.emit(self, saved)


## A hit from within reach on this enemy is a crit (T-021, SRD Paralyzed: Shocking Grasp aura).
func takes_auto_crit() -> bool:
	return is_paralyzed()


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


## Shocked (T-012, Shocking Grasp): for seconds no contact damage and — unless
## moves_while_shocked — no movement. A new hit refreshes the time (the longer one stays).
func apply_shocked(seconds: float) -> void:
	if is_dead() or seconds <= 0.0:
		return
	if not is_shocked():
		queue_redraw()  # T-013: the blue outline appears
	_shock_left = maxf(_shock_left, seconds)


func is_shocked() -> bool:
	return _shock_left > 0.0


func shock_time_left() -> float:
	return _shock_left


## Speed with conditions and the DM Roll multiplier applied, px/s (T-019: Prone ×its factor too).
func current_speed() -> float:
	if is_restrained() or is_paralyzed():
		return 0.0  # T-021: held by a web or paralyzed
	var base: float = speed * speed_multiplier
	if is_prone():
		base *= _prone_factor
	return base * (1.0 - _slow_fraction) if is_slowed() else base


## Prone (T-019, Grease; SRD condition): for seconds the enemy crawls at speed ×speed_factor and lies
## flat on screen. A new fall refreshes the time (the longer one stays) and keeps the slower factor.
func apply_prone(seconds: float, speed_factor: float) -> void:
	if is_dead() or seconds <= 0.0:
		return
	var factor: float = clampf(speed_factor, 0.0, 1.0)
	_prone_factor = minf(_prone_factor, factor) if is_prone() else factor
	_prone_left = maxf(_prone_left, seconds)
	queue_redraw()


func is_prone() -> bool:
	return _prone_left > 0.0


func prone_time_left() -> float:
	return _prone_left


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


## Ticks timed conditions (Slowed, Burning, Shocked, Prone; T-021: Restrained, Paralyzed).
func tick_status(delta: float) -> void:
	if is_dead():
		return
	if _restrained_left > 0.0:
		_restrained_left = maxf(_restrained_left - delta, 0.0)
		if _restrained_left <= TIME_EPSILON:
			_restrained_left = 0.0
			queue_redraw()
	if _paralyzed_left > 0.0:
		_tick_paralysis(delta)
	if _shock_left > 0.0:
		_shock_left = maxf(_shock_left - delta, 0.0)
		if _shock_left <= TIME_EPSILON:
			_shock_left = 0.0
			queue_redraw()  # the blue outline goes
	if _prone_left > 0.0:
		_prone_left = maxf(_prone_left - delta, 0.0)
		if _prone_left <= TIME_EPSILON:
			_prone_left = 0.0
			_prone_factor = 1.0
			queue_redraw()  # stands up
	if _slow_left > 0.0:
		_slow_left = maxf(_slow_left - delta, 0.0)
		if _slow_left == 0.0:
			_slow_fraction = 0.0
			queue_redraw()
	if _burn_left > 0.0:
		_tick_burning(delta)


## Paralyzed time and its repeat WIS save every _resave_every s (T-021).
func _tick_paralysis(delta: float) -> void:
	_paralyzed_left = maxf(_paralyzed_left - delta, 0.0)
	if _paralyzed_left <= TIME_EPSILON:
		_paralyzed_left = TIME_EPSILON  # still paralyzed for end_paralysis
		end_paralysis(false)
		return
	if _resave_every <= 0.0:
		return
	_resave_left -= delta
	if _resave_left <= TIME_EPSILON:
		_resave_left += _resave_every
		if save_against("WIS", _resave_dc)["saved"]:
			end_paralysis(true)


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
		take_damage(amount, false, HitStyle.NORMAL, BURNING_SOURCE)
