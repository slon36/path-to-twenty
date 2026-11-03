class_name Spawner
extends Node2D
## Run clock and enemy spawning (T-003, prototype.md §6 «Появление»).
## Enemies appear on a ring around the hero, beyond the screen edge. Each enemy from spawn_ids
## comes in from its first_minute (data/enemies.csv). Alive enemies are capped (conventions.md §8).

signal enemy_spawned(enemy: Enemy)

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
## Steps of the spawn angle on the ring (Dice works with integers).
const ANGLE_STEPS: int = 3600

## Ring radius around the hero, px (prototype.md §6: 1100 px, beyond a 1920×1080 screen).
@export var spawn_radius: float = 1100.0
## Swarm (giant rat) interval at 0:00, s (prototype.md §6).
@export var swarm_interval_start: float = 1.5
## Swarm interval at swarm_ramp_seconds and later, s (prototype.md §6).
@export var swarm_interval_end: float = 0.5
## Time over which the swarm interval shrinks linearly, s (prototype.md §6: to 6:00).
@export var swarm_ramp_seconds: float = 360.0
## Interval of the other roles, s (prototype.md §6: «по 1 каждые 4 с»). Used from T-008.
@export var other_interval: float = 4.0
## Alive enemies at most (prototype.md §6, conventions.md §8).
@export var max_alive: int = 150
## Enemies this spawner uses; each starts at its first_minute from enemies.csv.
## T-003: only giant_rat.
@export var spawn_ids: PackedStringArray = ["giant_rat"]

var target: Player = null
## Seconds since the run started. Stops when the run stops.
var run_time: float = 0.0
var running: bool = true

var _timers: Dictionary[String, float] = {}
var _alive: Array[Enemy] = []


func _physics_process(delta: float) -> void:
	advance(delta)


## Point on the ring around center at an angle, radians.
static func ring_point(center: Vector2, ring_radius: float, angle: float) -> Vector2:
	return center + Vector2.from_angle(angle) * ring_radius


## Moves the run clock forward and spawns everything that is due.
func advance(delta: float) -> void:
	if not running:
		return
	run_time += delta
	for id: String in available_ids(run_time / 60.0):
		var timer: float = _timers.get(id, 0.0) + delta
		var interval: float = interval_for(id, run_time)
		while timer >= interval:
			timer -= interval
			spawn(id)
		_timers[id] = timer


## Ids from spawn_ids whose first_minute has come.
func available_ids(run_minutes: float) -> PackedStringArray:
	var result: PackedStringArray = []
	var enemies: Dictionary[String, Dictionary] = Enemy.game_data().enemies
	for id: String in spawn_ids:
		if not enemies.has(id):
			push_error("Spawner: unknown enemy id '%s'" % id)
			continue
		if float(enemies[id]["first_minute"]) <= run_minutes:
			result.append(id)
	return result


## Spawn interval of an enemy at a run time, s.
func interval_for(id: String, seconds: float) -> float:
	var row: Dictionary = Enemy.game_data().enemies.get(id, {})
	if row.get("role", "") == "swarm":
		return swarm_interval(seconds)
	return other_interval


## Swarm interval: linear from swarm_interval_start at 0 s to swarm_interval_end at swarm_ramp_seconds.
func swarm_interval(seconds: float) -> float:
	var t: float = clampf(seconds / swarm_ramp_seconds, 0.0, 1.0)
	return lerpf(swarm_interval_start, swarm_interval_end, t)


## Spawns one enemy on the ring at a random angle. Returns null at the cap or for a bad id.
func spawn(id: String) -> Enemy:
	if _alive.size() >= max_alive:
		return null
	var enemy: Enemy = ENEMY_SCENE.instantiate() as Enemy
	if not enemy.setup(id, run_time / 60.0):
		enemy.free()
		return null
	enemy.target = target
	var center: Vector2 = target.global_position if is_instance_valid(target) else global_position
	enemy.position = to_local(ring_point(center, spawn_radius, random_angle()))
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	_alive.append(enemy)
	enemy_spawned.emit(enemy)
	return enemy


## Random angle on the ring, radians, through Dice (conventions.md §4).
func random_angle() -> float:
	return Dice.roll(1, ANGLE_STEPS) * TAU / ANGLE_STEPS


func alive_count() -> int:
	return _alive.size()


## Stops the clock and spawning; all alive enemies stand still.
func stop() -> void:
	running = false
	for enemy: Enemy in _alive:
		if is_instance_valid(enemy):
			enemy.active = false


func _on_enemy_died(enemy: Enemy) -> void:
	_alive.erase(enemy)
