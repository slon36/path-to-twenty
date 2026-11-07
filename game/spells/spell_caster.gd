class_name SpellCaster
extends Node2D
## Auto attacks of the hero (T-004, prototype.md §4, D-028).
## Each known spell has its own cooldown (cooldown_s from data/spells.csv); when it is ready,
## the spell fires at the nearest living enemy. No enemies — no shot, the spell waits ready.
## Projectiles are added to `world` (set by the main scene), so they do not move with the hero.
## T-005: upgrades from the level-up choice (+1 damage die, cooldown −15%, radius +20%; at most
## MAX_UPGRADES per spell), damage bonus by damage type (subclass Ruin) and cantrip scaling
## (params cantrip_scale_lvl: from that hero level a cantrip rolls one die more — 1d10 → 2d10).
## T-007: Scorching Ray (params spread_targets: each ray homes on its own nearest enemy, different
## ones while there are enough; burning_dps / burning_s — Burning on hit) and Shocking Grasp
## (area circle: an aura that hits every enemy in radius_px around the hero, waits ready until
## an enemy is close).
## T-009: «nearest» means nearest by the enemy's edge (edge_distance), for every auto attack,
## Magic Missile and Scorching Ray included.
## T-012: Shocking Grasp (params shocked_s) makes the enemies it hit Shocked; it shows lightning
## arcs from the hero to each of them (LightningArc) instead of the flash circle.
## T-014 (D-034, честные карточки): auto attacks take «bigger die» (UPGRADE_DIE_SIZE: the damage
## die grows a step d4 → d6 → d8 → d10 → d12; d12 is the cap, then the card is not offered)
## instead of «+1 die»; «+1 die» (UPGRADE_DICE) is for manual spells only (Thunderwave, Fireball).
## The cantrip scaling on level 5 (+1 die) is not touched.
## T-013 (D-034): the type bonus (Ruin) is for direct hits only — an aura (Shocking Grasp) does not
## get it; Burning ticks never had it (Enemy burns for burning_dps).
## T-021: the Shocking Grasp aura on a Paralyzed enemy (Hold Person) always crits (SRD: dice ×2).

signal spell_cast(spell_id: String)

const PROJECTILE_SCENE: PackedScene = preload("res://game/spells/projectile.tscn")
## Order of auto spells for the debug key F4 (T-004: before levels exist).
const DEBUG_LEARN_ORDER: PackedStringArray = ["fire_bolt", "ray_of_frost", "magic_missile"]
## Projectile colour by damage_type (T-004: Fire Bolt orange, Ray of Frost light blue).
const DAMAGE_COLORS: Dictionary[String, Color] = {
	"fire": Color(1.0, 0.55, 0.15),
	"cold": Color(0.55, 0.85, 1.0),
	"force": Color(0.8, 0.6, 1.0),
	"lightning": Color(0.75, 0.9, 1.0),
}
## Side gap between projectiles of one cast at launch, px (looks only: Magic Missile darts fan out).
const VOLLEY_GAP: float = 16.0
## Upgrade kinds of the level-up choice (prototype.md §4 «Выбор уровня»).
## UPGRADE_DICE «+1 die» — manual spells only; UPGRADE_DIE_SIZE «bigger die» — auto attacks only (D-034).
const UPGRADE_DICE: String = "dice"
const UPGRADE_DIE_SIZE: String = "die_size"
const UPGRADE_COOLDOWN: String = "cooldown"
const UPGRADE_RADIUS: String = "radius"
const UPGRADE_KINDS: PackedStringArray = [UPGRADE_DICE, UPGRADE_DIE_SIZE, UPGRADE_COOLDOWN, UPGRADE_RADIUS]
## Steps of the «bigger die» card (D-034, prototype.md §4): the last one is the cap.
const DIE_STEPS: PackedInt32Array = [4, 6, 8, 10, 12]
## Upgrades per spell at most, all kinds together (T-005; templates.md: «до 5 ступеней»).
const MAX_UPGRADES: int = 5
## Lightning arcs of Shocking Grasp, seconds (T-012: «короткие молнии-дуги»).
const AURA_FLASH_SECONDS: float = 0.18

## Spells known at the start (prototype.md §2: level 1 — Fire Bolt).
@export var start_spells: PackedStringArray = ["fire_bolt"]
## Cooldown multiplier of one cooldown upgrade (prototype.md §4: −15%). Upgrades multiply: 0.85².
@export var cooldown_upgrade_factor: float = 0.85
## Radius multiplier of one radius upgrade (prototype.md §4: +20%). Upgrades multiply: 1.2².
@export var radius_upgrade_factor: float = 1.2

## Node that receives projectiles. Without it the caster does not fire.
var world: Node = null
## False — no more casting (hero died).
var active: bool = true
## Hero level: cantrips scale with it (params cantrip_scale_lvl). Set by the Player.
var hero_level: int = 1

var _known: PackedStringArray = []
## Manual spells with damage (T-006): not fired here, but take «+1 damage die» upgrades.
var _manual: PackedStringArray = []
## spell id → seconds until ready
var _cooldowns: Dictionary[String, float] = {}
## spell id → parsed damage_dice from spells.csv (before upgrades and bonuses)
var _base_damage: Dictionary[String, DamageDice] = {}
## spell id → {upgrade kind: count}
var _upgrades: Dictionary[String, Dictionary] = {}
## damage_type → flat bonus to every direct hit of that type (subclass Ruin: fire +2, lightning +2;
## not auras, not Burning ticks — D-034)
var _type_bonus: Dictionary[String, int] = {}


func _ready() -> void:
	for id: String in start_spells:
		learn(id)


func _physics_process(delta: float) -> void:
	advance(delta)


## Distance from a point to the edge of an enemy's circle, px (negative inside the circle).
## Auto attacks aim by the edge, not the centre (T-009, prototype.md §4 «Правила попадания»):
## otherwise a big ogre behind small rats never becomes the target.
static func edge_distance(from: Vector2, enemy: Enemy) -> float:
	return from.distance_to(enemy.global_position) - enemy.radius


## Nearest living enemy to a point by edge distance, or null when there is none.
static func nearest_enemy(tree: SceneTree, from: Vector2) -> Enemy:
	var best: Enemy = null
	var best_distance: float = INF
	for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		var distance: float = edge_distance(from, enemy)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


## Up to `count` living enemies nearest to a point by edge distance, nearest first.
static func nearest_enemies(tree: SceneTree, from: Vector2, count: int) -> Array[Enemy]:
	var found: Array[Enemy] = []
	for node: Node in tree.get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and enemy.is_inside_tree():
			found.append(enemy)
	found.sort_custom(func(a: Enemy, b: Enemy) -> bool:
		return edge_distance(from, a) < edge_distance(from, b))
	return found.slice(0, count)


## Adds an auto spell from spells.csv. Returns false for an unknown, manual or known spell.
func learn(id: String) -> bool:
	if _known.has(id):
		return false
	var row: Dictionary = Data.spells.get(id, {})
	if row.is_empty():
		push_error("SpellCaster: unknown spell id '%s'" % id)
		return false
	if not is_castable(id):
		push_error("SpellCaster: spell '%s' is not an auto attack" % id)
		return false
	if base_damage(id) == null:
		return false
	_cooldowns[id] = 0.0
	_upgrades[id] = {}
	_known.append(id)
	return true


## True when this caster can fire the spell: an auto attack with a projectile, or an aura
## (area circle around the hero — Shocking Grasp, T-007).
static func is_castable(id: String) -> bool:
	var row: Dictionary = Data.spells.get(id, {})
	if row.is_empty() or row["trigger"] != "auto":
		return false
	return (row["params"] as Dictionary).has("projectile_speed") or is_aura(id)


## True for an auto spell that hits everyone around the hero (area circle, no projectile).
static func is_aura(id: String) -> bool:
	var row: Dictionary = Data.spells.get(id, {})
	return not row.is_empty() and row["trigger"] == "auto" and row["area"] == "circle" \
		and not (row["params"] as Dictionary).has("projectile_speed")


func knows(id: String) -> bool:
	return _known.has(id)


## Registers a manual spell with damage (Thunderwave, T-006): the caster does not fire it
## (ManualCaster does), but keeps its damage, Ruin bonus and «+1 damage die» upgrades.
## Returns false for an unknown, auto, damageless or already registered spell.
func learn_manual(id: String) -> bool:
	if _manual.has(id):
		return false
	var row: Dictionary = Data.spells.get(id, {})
	if row.is_empty() or row["trigger"] != "manual" or base_damage(id) == null:
		return false
	_upgrades[id] = {}
	_manual.append(id)
	return true


## Forgets a manual spell and its upgrades (T-018: another option was chosen for its button).
func forget_manual(id: String) -> bool:
	if not _manual.has(id):
		return false
	_manual.remove_at(_manual.find(id))
	_upgrades.erase(id)
	return true


func knows_manual(id: String) -> bool:
	return _manual.has(id)


## Spells that level-up cards can upgrade: auto spells, then manual ones with damage.
func upgradable_spells() -> PackedStringArray:
	var result: PackedStringArray = _known.duplicate()
	result.append_array(_manual)
	return result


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


## Ticks cooldowns and fires every ready spell at the nearest enemy (an aura — at everyone
## in its radius). A ready spell with no target waits at 0 (no stored shots).
func advance(delta: float) -> void:
	if not active or world == null:
		return
	for id: String in _known:
		var left: float = _cooldowns[id] - delta
		if left > 0.0:
			_cooldowns[id] = left
			continue
		if is_aura(id):
			if pulse(id).is_empty():
				_cooldowns[id] = 0.0
				continue
		else:
			var target: Enemy = nearest_enemy(get_tree(), global_position)
			if target == null:
				_cooldowns[id] = 0.0
				continue
			cast(id, target)
		_cooldowns[id] = left + cooldown_for(id)


## Aura (Shocking Grasp, prototype.md §4): every living enemy whose circle touches radius_for(id)
## around the hero takes its own hit (always hits, natural 20 — crit, D-028) and, with params
## shocked_s, becomes Shocked for that long (T-012); a lightning arc goes from the hero to each
## of them. Nobody in reach — nothing happens. Returns [{"enemy", "amount", "is_crit"}].
func pulse(id: String) -> Array[Dictionary]:
	var row: Dictionary = Data.spells[id]
	var radius: float = radius_for(id)
	var damage: DamageDice = damage_for(id)
	var shocked_seconds: float = float((row["params"] as Dictionary).get("shocked_s", 0.0))
	var result: Array[Dictionary] = []
	var ends: Array[Vector2] = []
	for enemy: Enemy in Enemy.in_radius(get_tree(), global_position, radius):
		# T-021 (SRD Paralyzed): a hit within reach on a Paralyzed enemy is a crit — dice ×2, yellow number.
		var hit: Dictionary = {"amount": damage.roll(true), "is_crit": true} if enemy.takes_auto_crit() \
			else damage.roll_hit(true)
		result.append({"enemy": enemy, "amount": hit["amount"], "is_crit": hit["is_crit"]})
		ends.append(enemy.global_position)
		enemy.apply_shocked(shocked_seconds)
		enemy.take_damage(hit["amount"], hit["is_crit"], Enemy.HitStyle.NORMAL, id)
	if result.is_empty():
		return result
	var arcs: LightningArc = LightningArc.new()
	arcs.ends = ends
	arcs.color = Color(DAMAGE_COLORS.get(row["damage_type"], Color.WHITE), arcs.color.a)  # T-015: keep the arc opacity
	arcs.duration = AURA_FLASH_SECONDS
	add_child(arcs)
	spell_cast.emit(id)
	return result


## Launches the projectiles of a spell at a target. Returns them (for tests).
## The number of projectiles comes from damage_dice: "3x1d4+1" → 3 (T-005: no darts param).
## spread_targets (Scorching Ray): projectile i homes on the i-th of the nearest enemies
## (target first), different ones while there are enough, then they repeat.
func cast(id: String, target: Enemy) -> Array[Projectile]:
	var row: Dictionary = Data.spells[id]
	var params: Dictionary = row["params"]
	var damage: DamageDice = damage_for(id)
	var homing: bool = params.get("homing", false)
	var count: int = damage.count
	var spread: bool = params.get("spread_targets", false)
	var targets: Array[Enemy] = [target]
	if spread:
		targets = spread_targets(target, count)
	var aim: Vector2 = global_position.direction_to(target.global_position)
	var result: Array[Projectile] = []
	for i: int in count:
		var projectile: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
		var own_target: Enemy = targets[i % targets.size()]
		var own_aim: Vector2 = global_position.direction_to(own_target.global_position)
		projectile.speed = float(params["projectile_speed"])
		projectile.damage = damage
		projectile.source = id
		projectile.homing = homing or spread  # a spread ray follows its own target
		projectile.target = own_target
		# prototype.md §4: Magic Missile never misses and never crits.
		projectile.can_crit = not homing
		projectile.slow_fraction = float(params.get("slow", 0.0))
		projectile.slow_seconds = float(params.get("slow_s", 0.0))
		projectile.burning_damage = int(params.get("burning_dps", 0))
		projectile.burning_seconds = float(params.get("burning_s", 0.0))
		projectile.color = DAMAGE_COLORS.get(row["damage_type"], Color.WHITE)
		projectile.direction = own_aim
		projectile.rotation = own_aim.angle()
		world.add_child(projectile)
		projectile.global_position = global_position + aim.orthogonal() * (i - (count - 1) / 2.0) * VOLLEY_GAP
		result.append(projectile)
	spell_cast.emit(id)
	return result


## Targets of a multi-target volley: `target` first, then the other nearest enemies;
## at most `count`, never empty.
func spread_targets(target: Enemy, count: int) -> Array[Enemy]:
	var result: Array[Enemy] = [target]
	for enemy: Enemy in nearest_enemies(get_tree(), global_position, count + 1):
		if result.size() >= count:
			break
		if enemy != target:
			result.append(enemy)
	return result


## damage_dice of a spell as in spells.csv, parsed once. Null when the spell has no damage.
func base_damage(id: String) -> DamageDice:
	if not _base_damage.has(id):
		var text: String = Data.spells.get(id, {}).get("damage_dice", "")
		if text.is_empty():
			return null
		var parsed: DamageDice = DamageDice.parse(text)
		if parsed == null:
			return null
		_base_damage[id] = parsed
	return _base_damage[id]


## Damage of a spell now: base dice + cantrip scaling + dice upgrades, die size after its steps;
## flat + type bonus (Ruin). The type bonus is for direct hits only (D-034): an aura (Shocking
## Grasp) does not get it. extra_dice_upgrades / extra_size_upgrades preview the cards «+1 die» /
## «bigger die» without buying them. Works for unknown spells too (the card of a new spell shows
## its numbers). Null when the spell has no damage.
func damage_for(id: String, extra_dice_upgrades: int = 0, extra_size_upgrades: int = 0) -> DamageDice:
	var base: DamageDice = base_damage(id)
	if base == null:
		return null
	var row: Dictionary = Data.spells[id]
	var extra_dice: int = 0 if dice_go_to_burst(id) else upgrade_level(id, UPGRADE_DICE) + extra_dice_upgrades
	if cantrip_scaled(id):
		extra_dice += 1
	var bonus: int = 0 if is_aura(id) else _type_bonus.get(row["damage_type"], 0)
	var steps: int = upgrade_level(id, UPGRADE_DIE_SIZE) + extra_size_upgrades
	return base.modified(extra_dice, bonus).with_sides(step_die(base.sides, steps))


## True when the «+1 die» cards of a spell go to its burst_dice, not to damage_dice (T-020, params
## dice_to=burst; Ice Knife — SRD: the higher-level dice go to the cold burst).
static func dice_go_to_burst(id: String) -> bool:
	return str(Data.spells.get(id, {}).get("params", {}).get("dice_to", "")) == "burst"


## Burst damage of a spell now (Ice Knife: burst_dice 2d6 + type bonus of burst_type; T-020: + «+1 die»
## cards when dice_go_to_burst). extra_dice_upgrades previews a card. Null without burst_dice.
func burst_damage_for(id: String, extra_dice_upgrades: int = 0) -> DamageDice:
	var params: Dictionary = Data.spells.get(id, {}).get("params", {})
	if not params.has("burst_dice"):
		return null
	var burst: DamageDice = DamageDice.parse(str(params["burst_dice"]))
	if burst == null:
		return null
	var extra_dice: int = upgrade_level(id, UPGRADE_DICE) + extra_dice_upgrades if dice_go_to_burst(id) else 0
	return burst.modified(extra_dice, type_bonus(str(params.get("burst_type", ""))))


## Die after `steps` steps of DIE_STEPS, never above the cap: step_die(4, 1) → 6, step_die(10, 5) → 12.
## A die outside DIE_STEPS does not change.
static func step_die(sides: int, steps: int) -> int:
	var index: int = DIE_STEPS.find(sides)
	if index < 0:
		return sides
	return DIE_STEPS[mini(index + maxi(steps, 0), DIE_STEPS.size() - 1)]


## True when the damage die of a spell is already the largest step (d12): no more «bigger die».
func die_at_cap(id: String) -> bool:
	var damage: DamageDice = damage_for(id)
	return damage == null or damage.sides >= DIE_STEPS[DIE_STEPS.size() - 1] \
		or not DIE_STEPS.has(damage.sides)


## True when the spell is a cantrip whose cantrip_scale_lvl has been reached (prototype.md §2: 5).
func cantrip_scaled(id: String) -> bool:
	var row: Dictionary = Data.spells.get(id, {})
	if row.is_empty() or int(row["circle"]) != 0:
		return false
	var params: Dictionary = row["params"]
	return params.has("cantrip_scale_lvl") and hero_level >= int(params["cantrip_scale_lvl"])


## Cooldown of a spell with its cooldown upgrades, s (extra previews more upgrades).
func cooldown_for(id: String, extra_upgrades: int = 0) -> float:
	var base: float = float(Data.spells[id]["cooldown_s"])
	return base * pow(cooldown_upgrade_factor, upgrade_level(id, UPGRADE_COOLDOWN) + extra_upgrades)


## Radius of a spell with its radius upgrades, px; 0 for spells without a radius.
func radius_for(id: String, extra_upgrades: int = 0) -> float:
	var base: float = float(Data.spells[id]["radius_px"])
	return base * pow(radius_upgrade_factor, upgrade_level(id, UPGRADE_RADIUS) + extra_upgrades)


## How many upgrades of one kind a spell has.
func upgrade_level(id: String, kind: String) -> int:
	return int(_upgrades.get(id, {}).get(kind, 0))


## All upgrades of a spell, every kind together.
func upgrade_count(id: String) -> int:
	var total: int = 0
	for kind: String in _upgrades.get(id, {}):
		total += int(_upgrades[id][kind])
	return total


## True when a known spell can take this upgrade: under MAX_UPGRADES, and radius only
## for spells with a radius (radius_px > 0). Manual spells (T-006) — only UPGRADE_DICE;
## auto attacks — not UPGRADE_DICE, and UPGRADE_DIE_SIZE only below d12 (T-014, D-034).
func can_upgrade(id: String, kind: String) -> bool:
	if not UPGRADE_KINDS.has(kind) or upgrade_count(id) >= MAX_UPGRADES:
		return false
	if _manual.has(id):
		return kind == UPGRADE_DICE  # T-006 step 9: manual spells take only «+1 damage die»
	if not _known.has(id):
		return false
	match kind:
		UPGRADE_DICE:
			return false
		UPGRADE_DIE_SIZE:
			return not die_at_cap(id)
		UPGRADE_RADIUS:
			return float(Data.spells[id]["radius_px"]) > 0.0
	return true


## Buys one upgrade. A cooldown in progress is shortened in proportion. Returns false when not allowed.
func upgrade(id: String, kind: String) -> bool:
	if not can_upgrade(id, kind):
		return false
	var before: float = cooldown_for(id)
	_upgrades[id][kind] = upgrade_level(id, kind) + 1
	if kind == UPGRADE_COOLDOWN and before > 0.0:
		_cooldowns[id] = _cooldowns[id] * cooldown_for(id) / before
	return true


## Adds a flat bonus to every hit of a damage type (subclass Ruin, prototype.md §2).
func add_type_bonus(damage_type: String, amount: int) -> void:
	_type_bonus[damage_type] = _type_bonus.get(damage_type, 0) + amount


func type_bonus(damage_type: String) -> int:
	return _type_bonus.get(damage_type, 0)
