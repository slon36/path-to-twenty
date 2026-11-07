class_name GoblinArcher
extends Enemy
## Goblin archer, the ranged role (T-008, prototype.md §6): keeps about keep_distance from the
## hero (comes closer when farther, backs off when nearer) and shoots an arrow every
## shot_interval. Before a shot it stands still and visibly draws the bow for draw_seconds
## (a bigger bright bow and an aim line), then the arrow flies at the point where the hero is.
## Arrows (EnemyArrow) go to attacks_parent, set by the spawner.

signal arrow_fired(arrow: EnemyArrow)

const ARROW_SCENE: PackedScene = preload("res://game/enemies/enemy_arrow.tscn")

## Distance to the hero it keeps, px (prototype.md §6: 300).
@export var keep_distance: float = 300.0
## Inside keep_distance ± this it stands (no jitter back and forth), px (looks; test 300 ± 40).
@export var distance_slack: float = 20.0
## One shot per this many seconds, the draw included (T-008: 2.5 s).
@export var shot_interval: float = 2.5
## Visible bow draw before a shot, s (T-008: 0.3 s).
@export var draw_seconds: float = 0.3
## Arrow speed, px/s (T-008: 350). Arrow damage is the damage column (2).
@export var arrow_speed: float = 350.0
## Shoots only when the hero is this close, px (стартовое: about the screen half-height
## + keep_distance, so arrows do not come from far beyond the screen edge).
@export var shoot_range: float = 450.0
@export var bow_color: Color = Color(0.55, 0.35, 0.15)
@export var draw_color: Color = Color(1.0, 0.9, 0.3)
@export var aim_line_color: Color = Color(1.0, 0.9, 0.3, 0.6)

## Node the arrows are added to (Main/EnemyAttacks). Without it arrows are not added (tests).
var attacks_parent: Node = null

var _shot_cooldown: float = 0.0
var _draw_left: float = 0.0


func _ready() -> void:
	_shot_cooldown = shot_interval - draw_seconds


func _draw() -> void:
	super._draw()
	var drawing: bool = is_drawing_bow()
	var angle: float = aim_angle()
	var size: float = radius * (1.0 if drawing else 0.7)
	var base: float = radius + (2.0 if drawing else 1.0)
	var tip: Vector2 = Vector2.from_angle(angle) * (base + size * 1.2)
	var side: Vector2 = Vector2.from_angle(angle + PI / 2.0) * size
	var root: Vector2 = Vector2.from_angle(angle) * base
	draw_colored_polygon(PackedVector2Array([tip, root + side, root - side]), draw_color if drawing else bow_color)
	if drawing:
		draw_line(tip, Vector2.from_angle(angle) * (base + 90.0), aim_line_color, 2.0, true)


## Keeps the distance; stands while drawing the bow. Also ticks the shot.
func move(delta: float) -> void:
	velocity = Vector2.ZERO if is_drawing_bow() else keep_distance_velocity()
	move_and_slide()
	advance_attack(delta)
	queue_redraw()


## Restrained (T-021, Web): stands, but still draws the bow and shoots (SRD: a Restrained creature attacks).
func hold(delta: float) -> void:
	advance_attack(delta)
	queue_redraw()


## Velocity that keeps keep_distance: to the hero when farther, away when nearer, else 0.
func keep_distance_velocity() -> Vector2:
	var to_hero: Vector2 = target.global_position - global_position
	var distance: float = to_hero.length()
	if distance > keep_distance + distance_slack:
		return to_hero.normalized() * current_speed()
	if distance < keep_distance - distance_slack:
		return -to_hero.normalized() * current_speed() if distance > 0.0 else Vector2.RIGHT * current_speed()
	return Vector2.ZERO


## Shot clock: waits, draws the bow for draw_seconds, shoots. Returns the arrow on the shot.
func advance_attack(delta: float) -> EnemyArrow:
	if is_drawing_bow():
		_draw_left -= delta
		if _draw_left <= TIME_EPSILON:
			_draw_left = 0.0
			_shot_cooldown = shot_interval - draw_seconds
			return shoot()
		return null
	_shot_cooldown = maxf(_shot_cooldown - delta, 0.0)
	if _shot_cooldown <= TIME_EPSILON and is_instance_valid(target) \
			and global_position.distance_to(target.global_position) <= shoot_range:
		_draw_left = draw_seconds
	return null


func is_drawing_bow() -> bool:
	return _draw_left > 0.0


## Angle towards the hero, radians.
func aim_angle() -> float:
	if is_instance_valid(target):
		return (target.global_position - global_position).angle()
	return 0.0


## Shoots an arrow at the hero's current position.
func shoot() -> EnemyArrow:
	if not is_instance_valid(target) or is_dead() or not active:
		return null
	var arrow: EnemyArrow = ARROW_SCENE.instantiate() as EnemyArrow
	arrow.direction = (target.global_position - global_position).normalized()
	arrow.speed = arrow_speed
	arrow.damage = damage_min
	arrow.source_id = enemy_id
	arrow.position = global_position + arrow.direction * (radius + 4.0)
	if attacks_parent != null:
		attacks_parent.add_child(arrow)
	arrow_fired.emit(arrow)
	return arrow
