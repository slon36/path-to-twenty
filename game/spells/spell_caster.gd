class_name SpellCaster
extends Node2D
## Auto attacks of the hero (T-004, prototype.md §4, D-028).
## Each known spell has its own cooldown (cooldown_s from data/spells.csv); when it is ready,
## the spell fires at the nearest living enemy. No enemies — no shot, the spell waits ready.
## Projectiles are added to `world` (set by the main scene), so they do not move with the hero.

signal spell_cast(spell_id: String)

const PROJECTILE_SCENE: PackedScene = preload("res://game/spells/projectile.tscn")
## Order of auto spells for the debug key F4 (T-004: before levels exist).
const DEBUG_LEARN_ORDER: PackedStringArray = ["fire_bolt", "ray_of_frost", "magic_missile"]
## Projectile colour by damage_type (T-004: Fire Bolt orange, Ray of Frost light blue).
const DAMAGE_COLORS: Dictionary[String, Color] = {
	"fire": Color(1.0, 0.55, 0.15),
	"cold": Color(0.55, 0.85, 1.0),
	"force": Color(0.8, 0.6, 1.0),
}
## Side gap between projectiles of one cast at launch, px (looks only: Magic Missile darts fan out).
const VOLLEY_GAP: float = 16.0

## Spells known at the start (prototype.md §2: level 1 — Fire Bolt).
@export var start_spells: PackedStringArray = ["fire_bolt"]

## Node that receives projectiles. Without it the caster does not fire.
var world: Node = null
## False — no more casting (hero died).
var active: bool = true

var _known: PackedStringArray = []
## spell id → seconds until ready
var _cooldowns: Dictionary[String, float] = {}
## spell id → parsed damage_dice
var _damage: Dictionary[String, DamageDice] = {}


func _ready() -> void:
	for id: String in start_spells:
		learn(id)


func _physics_process(delta: float) -> void:
	advance(delta)


## Nearest living enemy to a point, or null when there is none.
static func nearest_enemy(tree: SceneTree, from: Vector2) -> Enemy:
	var best: Enemy = null
	var best_distance: float = INF
	for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		var distance: float = from.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## Adds an auto spell from spells.csv. Returns false for an unknown, manual or known spell.
func learn(id: String) -> bool:
	if _known.has(id):
		return false
	var row: Dictionary = Data.spells.get(id, {})
	if row.is_empty():
		push_error("SpellCaster: unknown spell id '%s'" % id)
		return false
	if row["trigger"] != "auto" or not (row["params"] as Dictionary).has("projectile_speed"):
		push_error("SpellCaster: spell '%s' is not a projectile auto attack" % id)
		return false
	var damage: DamageDice = DamageDice.parse(row["damage_dice"])
	if damage == null:
		return false
	_damage[id] = damage
	_cooldowns[id] = 0.0
	_known.append(id)
	return true


## Debug F4: learns the next spell of DEBUG_LEARN_ORDER. Returns its id, or "" when all are known.
func learn_next_debug() -> String:
	for id: String in DEBUG_LEARN_ORDER:
		if not _known.has(id):
			learn(id)
			return id
	return ""


func known_spells() -> PackedStringArray:
	return _known.duplicate()


func cooldown_left(id: String) -> float:
	return _cooldowns.get(id, 0.0)


## Ticks cooldowns and fires every ready spell at the nearest enemy.
## A ready spell with no target waits at 0 (no stored shots).
func advance(delta: float) -> void:
	if not active or world == null:
		return
	for id: String in _known:
		var left: float = _cooldowns[id] - delta
		if left > 0.0:
			_cooldowns[id] = left
			continue
		var target: Enemy = nearest_enemy(get_tree(), global_position)
		if target == null:
			_cooldowns[id] = 0.0
			continue
		cast(id, target)
		_cooldowns[id] = left + float(Data.spells[id]["cooldown_s"])


## Launches the projectiles of a spell at a target. Returns them (for tests).
func cast(id: String, target: Enemy) -> Array[Projectile]:
	var row: Dictionary = Data.spells[id]
	var params: Dictionary = row["params"]
	var damage: DamageDice = _damage[id]
	var homing: bool = params.get("homing", false)
	var count: int = int(params.get("darts", damage.count))
	var aim: Vector2 = global_position.direction_to(target.global_position)
	var result: Array[Projectile] = []
	for i: int in count:
		var projectile: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
		projectile.speed = float(params["projectile_speed"])
		projectile.damage = damage
		projectile.homing = homing
		projectile.target = target
		# prototype.md §4: Magic Missile never misses and never crits.
		projectile.can_crit = not homing
		projectile.slow_fraction = float(params.get("slow", 0.0))
		projectile.slow_seconds = float(params.get("slow_s", 0.0))
		projectile.color = DAMAGE_COLORS.get(row["damage_type"], Color.WHITE)
		projectile.direction = aim
		projectile.rotation = aim.angle()
		world.add_child(projectile)
		projectile.global_position = global_position + aim.orthogonal() * (i - (count - 1) / 2.0) * VOLLEY_GAP
		result.append(projectile)
	spell_cast.emit(id)
	return result
