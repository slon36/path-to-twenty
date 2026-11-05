class_name Spawner
extends Node2D
## Run clock and enemy spawning (T-003, prototype.md §6 «Появление»).
## Enemies appear on a ring around the hero, beyond the screen edge. Each enemy from spawn_ids
## comes in from its first_minute (data/enemies.csv). Alive enemies are capped (conventions.md §8).
## T-008: column spawn — stream: rats by the swarm curve, other roles one every other_interval
## starting right at their first_minute; once: a single enemy exactly at first_minute (the ogre).
## A once enemy comes even at the cap (one extra body) — the elite must not be skipped.
## Roles with their own behaviour have their own scene (SCENES); archers get attacks_parent.
## T-009 (DM Roll): spawn_rate_multiplier — enemies come that many times more often (Ambush 1.5);
## set_enemy_speed_multiplier — speed of alive and new enemies (Restless Dead 1.2).
## T-010: the boss bone_warden comes once at its first_minute (5:30); from that moment the
## streams stop (alive enemies stay), the run clock goes on (DM Roll keeps rolling). The boss's
## totems and summoned rats come through its minion_summoned and are adopted here (alive list,
## stop, enemy_spawned). skip_to — debug start later in the run (main: --start-at=SECONDS).
## T-020 (D-041, prototype.md §4c): tempo_multiplier k of the F7 tempo — every stream interval is
## divided by it (rats 1.5 → 0.5 s by 6:00 become 1.5/k → 0.5/k, other roles 4/k); it multiplies with
## the DM Roll spawn_rate_multiplier. The cap stays; a stream enemy refused at the cap emits cap_hit.

signal enemy_spawned(enemy: Enemy)
## A stream enemy did not come: max_alive enemies are alive (T-020, bot «BOT cap hit»).
signal cap_hit

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
## Enemies with their own behaviour script; the rest use ENEMY_SCENE.
const SCENES: Dictionary[String, PackedScene] = {
	"goblin_archer": preload("res://game/enemies/goblin_archer.tscn"),
	"ogre": preload("res://game/enemies/ogre.tscn"),
	"bone_warden": preload("res://game/enemies/bone_warden.tscn"),
}
const SPAWN_STREAM: String = "stream"
const SPAWN_ONCE: String = "once"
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
## T-008: all four roles and the ogre; T-010: the boss bone_warden.
@export var spawn_ids: PackedStringArray = ["giant_rat", "wolf", "goblin_archer", "zombie", "ogre", "bone_warden"]

var target: Player = null
## Node for enemy arrows (Main/EnemyAttacks); handed to every archer.
var attacks_parent: Node = null
## Seconds since the run started. Stops when the run stops.
var run_time: float = 0.0
var running: bool = true
## Spawn rate multiplier of a DM Roll event (T-009): every interval is divided by it; 1 — none.
var spawn_rate_multiplier: float = 1.0
## Speed multiplier of a DM Roll event for alive and new enemies (T-009); 1 — none.
var enemy_speed_multiplier: float = 1.0
## Tempo multiplier of the stream (T-020): every interval is divided by it; 1 — tempo «now».
var tempo_multiplier: float = 1.0
## True from the moment the boss came: stream enemies stop coming (T-010).
var streams_stopped: bool = false

var _timers: Dictionary[String, float] = {}
## Stream of other roles: run time of the next enemy, s.
var _next_at: Dictionary[String, float] = {}
## once enemies that have already come.
var _spawned_once: Dictionary[String, bool] = {}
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
		var row: Dictionary = Data.enemies[id]
		if spawn_kind(id) == SPAWN_ONCE:
			if not _spawned_once.get(id, false):
				_spawned_once[id] = true
				spawn(id, true)
		elif streams_stopped:
			continue
		elif row["role"] == "swarm":
			var timer: float = _timers.get(id, 0.0) + delta
			var interval: float = interval_for(id, run_time)
			while timer >= interval:
				timer -= interval
				spawn(id)
			_timers[id] = timer
		else:
			var next_at: float = _next_at.get(id, start_seconds(id))
			while run_time + Enemy.TIME_EPSILON >= next_at:
				next_at += interval_for(id, run_time)
				spawn(id)
			_next_at[id] = next_at


## Column spawn: "stream" or "once" (an empty value counts as stream).
static func spawn_kind(id: String) -> String:
	var kind: String = Data.enemies.get(id, {}).get("spawn", SPAWN_STREAM)
	return SPAWN_ONCE if kind == SPAWN_ONCE else SPAWN_STREAM


## Run time an enemy starts coming, s (first_minute × 60).
static func start_seconds(id: String) -> float:
	return float(Data.enemies.get(id, {}).get("first_minute", "0")) * 60.0


func has_spawned_once(id: String) -> bool:
	return _spawned_once.get(id, false)


## Ids from spawn_ids whose first_minute has come.
func available_ids(run_minutes: float) -> PackedStringArray:
	var result: PackedStringArray = []
	var enemies: Dictionary[String, Dictionary] = Data.enemies
	for id: String in spawn_ids:
		if not enemies.has(id):
			push_error("Spawner: unknown enemy id '%s'" % id)
			continue
		if float(enemies[id]["first_minute"]) * 60.0 <= run_minutes * 60.0 + Enemy.TIME_EPSILON:
			result.append(id)
	return result


## Spawn interval of an enemy at a run time, s (with spawn_rate_multiplier, T-009).
func interval_for(id: String, seconds: float) -> float:
	var row: Dictionary = Data.enemies.get(id, {})
	var interval: float = swarm_interval(seconds) if row.get("role", "") == "swarm" else other_interval
	return interval / maxf(spawn_rate_multiplier * tempo_multiplier, 0.01)


## Sets the tempo multiplier at once (T-020, F7): the waits already counted for other roles shrink or
## grow by the same ratio, so the new stream starts now, not after the old interval.
func set_tempo_multiplier(value: float) -> void:
	var ratio: float = tempo_multiplier / maxf(value, 0.01)
	tempo_multiplier = value
	for id: String in _next_at:
		var wait: float = _next_at[id] - run_time
		if wait > 0.0 and start_seconds(id) <= run_time:  # a role that has not come yet keeps its minute
			_next_at[id] = run_time + wait * ratio


## Sets the speed multiplier of every alive enemy and of the next ones (T-009, DM Roll).
func set_enemy_speed_multiplier(value: float) -> void:
	enemy_speed_multiplier = value
	for enemy: Enemy in _alive:
		if is_instance_valid(enemy):
			enemy.speed_multiplier = value


## Swarm interval: linear from swarm_interval_start at 0 s to swarm_interval_end at swarm_ramp_seconds.
func swarm_interval(seconds: float) -> float:
	var t: float = clampf(seconds / swarm_ramp_seconds, 0.0, 1.0)
	return lerpf(swarm_interval_start, swarm_interval_end, t)


## Spawns one enemy on the ring at a random angle. Returns null at the cap (unless ignore_cap)
## or for a bad id.
func spawn(id: String, ignore_cap: bool = false) -> Enemy:
	if _alive.size() >= max_alive and not ignore_cap:
		cap_hit.emit()
		return null
	var enemy: Enemy = (SCENES.get(id, ENEMY_SCENE) as PackedScene).instantiate() as Enemy
	if not enemy.setup(id, run_time / 60.0):
		enemy.free()
		return null
	enemy.target = target
	enemy.speed_multiplier = enemy_speed_multiplier
	var archer: GoblinArcher = enemy as GoblinArcher
	if archer != null:
		archer.attacks_parent = attacks_parent
	var center: Vector2 = target.global_position if is_instance_valid(target) else global_position
	enemy.position = to_local(ring_point(center, spawn_radius, random_angle()))
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	_alive.append(enemy)
	var boss: BoneWarden = enemy as BoneWarden
	if boss != null:
		streams_stopped = true
		boss.run_minutes = run_time / 60.0
		boss.minion_summoned.connect(adopt)
	enemy_spawned.emit(enemy)
	if boss != null:
		boss.raise_totems()
	return enemy


## Adds an enemy made elsewhere (boss totems and summoned rats) at a global point, like spawn().
## Rats respect max_alive (they are freed at the cap); totems always come. Returns false when freed.
func adopt(enemy: Enemy, at: Vector2) -> bool:
	if _alive.size() >= max_alive and not (enemy is BoneTotem):
		enemy.free()
		return false
	enemy.target = target
	enemy.speed_multiplier = enemy_speed_multiplier
	enemy.position = to_local(at)
	enemy.died.connect(_on_enemy_died)
	add_child(enemy)
	_alive.append(enemy)
	enemy_spawned.emit(enemy)
	return true


## Debug start later in the run (main: --start-at=SECONDS): the clock jumps to seconds, stream
## enemies go on from there (no catch-up burst), once enemies whose time passed are skipped.
func skip_to(seconds: float) -> void:
	run_time = maxf(seconds, 0.0)
	for id: String in spawn_ids:
		if not Data.enemies.has(id):
			continue
		if spawn_kind(id) == SPAWN_ONCE:
			if start_seconds(id) < run_time - Enemy.TIME_EPSILON:
				_spawned_once[id] = true
		else:
			_next_at[id] = maxf(start_seconds(id), run_time)
			_timers[id] = 0.0


## Random angle on the ring, radians, through Dice (conventions.md §4).
func random_angle() -> float:
	return Dice.float_range(0.0, TAU)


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
