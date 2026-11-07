class_name BoneWarden
extends Enemy
## Bone Warden (Костяной страж), the boss of the prototype (T-010, prototype.md §6, glossary: Boss).
## The rule to solve: while at least one of its 3 bone totems stands, the boss takes no damage
## (a hit shows a grey «0», HitStyle.BLOCKED) and a shield ring glows around it. When all three
## are broken, the shield goes out for window_seconds; then the totems rise again with full
## health at the same places relative to the boss, and the shield is back.
## Attacks: circle slam — once per slam_interval it stands still and shows a red circle of
## slam_radius for slam_warning_seconds, then the hero takes the damage column (8–12, through
## Dice) if its centre is inside; summon — once per summon_interval summon_count giant rats around
## the boss. Contact damage — damage_min of the column (8), once per second as for every enemy.
## The boss does not add its minions to the tree itself: it asks with minion_summoned, and the
## Spawner adopts them (alive list, stop, signals).
## The boss is immovable: Thunderwave does not push it (prototype.md §6, after T-010; T-011).
## T-015: the slam warning is a ThreatWarning circle (fill, red edge, dark contour) drawn above
## the hero's spell effects.

## A minion (totem or rat) should appear at a point; the Spawner adds it to the world.
signal minion_summoned(minion: Enemy, at: Vector2)
## All totems are broken: the vulnerability window starts (index from 1).
signal shield_broken(window_index: int)
## Totems rose again: the shield is back.
signal shield_restored

enum State { CHASE, SLAM_WARNING }

const TOTEM_SCENE: PackedScene = preload("res://game/enemies/bone_totem.tscn")
const RAT_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const RAT_ID: String = "giant_rat"

## Number of totems, their health and their distance from the boss, px
## (enemies.csv attack_pattern «3 totems (40 hp)»; T-010: 350 px, evenly round the circle).
@export var totem_count: int = 3
@export var totem_health: float = 40.0
@export var totem_distance: float = 350.0
## Angle of the first totem, radians (looks only: one totem straight above the boss).
@export var totem_start_angle: float = -PI / 2.0
## Vulnerability window after the last totem breaks, s (enemies.csv: «15 s window»).
@export var window_seconds: float = 15.0
## Circle slam (T-010 step 5a, стартовое): one per slam_interval, red warning circle for
## slam_warning_seconds, radius slam_radius px.
@export var slam_interval: float = 5.0
@export var slam_warning_seconds: float = 1.0
@export var slam_radius: float = 160.0
## Summon (T-010 step 5б, стартовое): summon_count giant rats every summon_interval seconds,
## on a circle of summon_distance px around the boss.
@export var summon_interval: float = 12.0
@export var summon_count: int = 6
@export var summon_distance: float = 90.0
@export var warning_color: Color = Color(1.0, 0.15, 0.1, 0.28)
@export var warning_edge_color: Color = Color(1.0, 0.15, 0.1, 0.9)
@export var shield_color: Color = Color(0.55, 0.85, 1.0, 0.85)
@export var shield_gap: float = 12.0
@export var boss_outline_color: Color = Color(0.16, 0.14, 0.12)
@export var boss_outline_width: float = 5.0

var state: State = State.CHASE
## Vulnerability windows opened in this fight (bot log).
var windows_opened: int = 0
## Slams and summons done (tests, bot log).
var slams_done: int = 0
var summons_done: int = 0
## Run minutes the summoned rats take their health from (set by the Spawner).
var run_minutes: float = 0.0

var _totems: Array[BoneTotem] = []
var _window_left: float = 0.0
var _state_left: float = 0.0
var _summon_left: float = 0.0
var _age: float = 0.0
var _warning: ThreatWarning = null


func _init() -> void:
	immovable = true
	moves_while_shocked = true  # T-012: Shocked takes only its contact damage


func _ready() -> void:
	_state_left = slam_chase_seconds()
	_summon_left = summon_interval
	_warning = ThreatWarning.new()
	_warning.name = "Warning"
	_warning.fill_color = warning_color
	_warning.edge_color = warning_edge_color
	add_child(_warning)


## The slam warning circle (T-015; tests and screenshots).
func warning() -> ThreatWarning:
	return _warning


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead() or not active:
		return
	_age += delta
	advance_window(delta)
	if is_instance_valid(target):
		advance_summon(delta)
	queue_redraw()  # shield glow and warning circle


func _draw() -> void:
	if is_shielded():
		var glow: float = 0.65 + 0.35 * sin(_age * 5.0)
		var ring: float = radius + shield_gap
		draw_arc(Vector2.ZERO, ring + 4.0, 0.0, TAU, 48, Color(shield_color, 0.25 * glow), 10.0, true)
		draw_arc(Vector2.ZERO, ring, 0.0, TAU, 48, Color(shield_color, shield_color.a * glow), 4.0, true)
	super._draw()
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, boss_outline_color, boss_outline_width, true)


## Walking time between slams, s (5 − 1 = 4).
func slam_chase_seconds() -> float:
	return maxf(slam_interval - slam_warning_seconds, 0.0)


## Contact damage is the low end of the damage column (T-010: 8); the range is the slam's.
func roll_contact_damage() -> int:
	return damage_min


## Slam damage: the damage column range through Dice (8–12 = 1d5+7).
func roll_slam_damage() -> int:
	return Dice.roll(1, damage_max - damage_min + 1, damage_min - 1)


func move(delta: float) -> void:
	match state:
		State.CHASE:
			super.move(delta)
			_state_left -= delta
			if _state_left <= TIME_EPSILON:
				start_slam_warning()
		State.SLAM_WARNING:
			velocity = Vector2.ZERO
			_state_left -= delta
			if _state_left <= TIME_EPSILON:
				slam()


func start_slam_warning() -> void:
	state = State.SLAM_WARNING
	_state_left = slam_warning_seconds
	if _warning != null:
		_warning.show_circle(slam_radius)
	queue_redraw()


## The slam lands: the hero takes the damage if its centre is inside slam_radius.
## Returns the damage dealt (0 — the hero was outside).
func slam() -> int:
	state = State.CHASE
	_state_left = slam_chase_seconds()
	slams_done += 1
	if _warning != null:
		_warning.visible = false
	queue_redraw()
	if not is_instance_valid(target) or not in_slam_area(target.global_position):
		return 0
	var amount: int = roll_slam_damage()
	target.take_damage(amount, enemy_id)
	return amount


func in_slam_area(point: Vector2) -> bool:
	return global_position.distance_squared_to(point) <= slam_radius * slam_radius


func is_slam_warning() -> bool:
	return state == State.SLAM_WARNING


## Ticks the summon timer; every summon_interval summons summon_count rats.
func advance_summon(delta: float) -> void:
	_summon_left -= delta
	while _summon_left <= TIME_EPSILON:
		_summon_left += summon_interval
		summon_rats()


## Asks for summon_count giant rats evenly on a circle around the boss.
func summon_rats() -> void:
	summons_done += 1
	for i: int in summon_count:
		var rat: Enemy = RAT_SCENE.instantiate() as Enemy
		if not rat.setup(RAT_ID, run_minutes):
			rat.free()
			continue
		var angle: float = TAU * i / float(summon_count)
		minion_summoned.emit(rat, global_position + Vector2.from_angle(angle) * summon_distance)


## Points of the totems: totem_distance from the boss, evenly round the circle.
func totem_points() -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i: int in totem_count:
		var angle: float = totem_start_angle + TAU * i / float(totem_count)
		points.append(global_position + Vector2.from_angle(angle) * totem_distance)
	return points


## Raises totem_count totems with full health around the boss; the shield is on.
func raise_totems() -> void:
	_window_left = 0.0
	_totems.clear()
	for point: Vector2 in totem_points():
		var totem: BoneTotem = TOTEM_SCENE.instantiate() as BoneTotem
		totem.setup_totem(totem_health)
		totem.died.connect(_on_totem_died)
		_totems.append(totem)
		minion_summoned.emit(totem, point)
	queue_redraw()


## Totems still standing.
func totems() -> Array[BoneTotem]:
	return _totems.duplicate()


func totems_standing() -> int:
	var count: int = 0
	for totem: BoneTotem in _totems:
		if is_instance_valid(totem) and not totem.is_dead():
			count += 1
	return count


## True while at least one totem stands: no damage gets through.
func is_shielded() -> bool:
	return totems_standing() > 0


func is_vulnerable() -> bool:
	return _window_left > 0.0


## Seconds left of the vulnerability window (0 while shielded).
func window_left() -> float:
	return _window_left


## Ticks the vulnerability window; when it ends the totems rise again.
func advance_window(delta: float) -> void:
	if _window_left <= 0.0:
		return
	_window_left -= delta
	if _window_left <= TIME_EPSILON:
		_window_left = 0.0
		raise_totems()
		shield_restored.emit()


## While shielded a hit does nothing: a blocked «0» for the damage number.
func take_damage(amount: int, is_crit: bool = false, style: HitStyle = HitStyle.NORMAL, source: String = "",
		damage_type: String = "") -> void:
	if is_dead() or amount <= 0:
		return
	if is_shielded():
		start_hit_flash()
		damaged.emit(self, 0, false, HitStyle.BLOCKED)
		damage_dealt.emit(self, 0, source)
		return
	super.take_damage(amount, is_crit, style, source, damage_type)


func _on_totem_died(totem: Enemy) -> void:
	_totems.erase(totem)
	if is_dead() or totems_standing() > 0:
		return
	_totems.clear()
	windows_opened += 1
	_window_left = window_seconds
	queue_redraw()
	shield_broken.emit(windows_opened)
