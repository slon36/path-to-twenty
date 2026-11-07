class_name Player
extends CharacterBody2D
## Hero placeholder: a circle that moves in 8 directions (T-001); health and death (T-003);
## auto attacks through the child SpellCaster (T-004).
## T-005: experience through the child Experience, level growth (prototype.md §2, §3):
## +6 health per level, special rewards at levels 3, 4 and 5.
## T-006: spell slots (child SpellSlots) and manual spells on keys 1 / 2 / 3 (child ManualCaster);
## remembers the last moving direction for Misty Step.
## T-008: immortal (bot flag --immortal, measuring runs only) — damage does not lower health.
## T-011: damage makes the hero red for hurt_flash_seconds and emits hurt (sound, red screen edges).
## T-013 (D-034): the subclass is chosen on level 3 (the main scene shows the choice) and applied by
## choose_subclass from data/subclasses.csv: Ruin — +2 fire and lightning (direct hits); Fate —
## manual casts crit on 16–20, a crit gives the slot back, circle 1 slots recharge in 12 s.
## T-016: magic items of the ogre chest and button 4 — child HeroItems (D-039).
## T-020 (D-041, prototype.md §4c): apply_tempo sets the crystal magnet radius, the experience
## thresholds and the circle 1 slot recharge of a tempo mode; Fate keeps its share of the recharge
## (12 of 15 s → ×0.8 of the mode's recharge).

signal health_changed(current: int, maximum: int)
signal died
## Health went down by amount (T-011: the main scene plays a sound and reddens the screen edges).
signal hurt(amount: int)
## A new level is applied. rewards — special rewards of this level for the «Received: …» plaque,
## each {"key": translation key, "args": Array for the key's %-placeholders}.
signal leveled_up(level: int, rewards: Array[Dictionary])
## The subclass was chosen (T-013): the HUD shows its badge.
signal subclass_chosen(id: String)

## prototype.md §2: subclass on level 3, ability score improvement on 4, power jump on 5.
## Source of a hit on the hero that named none (T-023).
const UNKNOWN_SOURCE: String = "other"
const SUBCLASS_LEVEL: int = 3
const ASI_LEVEL: int = 4
const POWER_LEVEL: int = 5
## Subclasses in the order of the choice cards (T-013: 1 — Ruin, 2 — Fate).
const SUBCLASSES: PackedStringArray = ["ruin", "fate"]
## Damage types of the effect fire_lightning_flat (Ruin, prototype.md §4: «+2 к урону огнём и молнией»).
const RUIN_DAMAGE_TYPES: PackedStringArray = ["fire", "lightning"]

## Movement speed, px/s. Starting value (T-001: 220; T-012: 240 — owner's playtest), to be verified.
@export var move_speed: float = 240.0
## Circle radius, px. Placeholder visual.
@export var radius: float = 24.0
@export var body_color: Color = Color(0.36, 0.62, 1.0)
@export var outline_color: Color = Color(1.0, 1.0, 1.0)
## Hit points at level 1 (prototype.md §3: 6 + CON 2 = 8).
@export var max_health: int = 8
## Health per new level, current and maximum (prototype.md §3: d6 average 4 + CON 2 = 6).
@export var health_per_level: int = 6
## Radius in which experience crystals fly to the hero, px (prototype.md §3: 80, стартовое).
@export var pickup_radius: float = 80.0
## Intelligence score at level 1 (prototype.md §3: INT modifier +3 → score 16).
@export var intelligence: int = 16
## Intelligence added on ASI_LEVEL (prototype.md §2: +2 INT).
@export var asi_intelligence: int = 2
## Red flash of the body on damage (T-011: 0.1 s of game time).
@export var hurt_flash_seconds: float = 0.1
@export var hurt_color: Color = Color(1.0, 0.2, 0.2)

## Tempo mode applied to the hero (T-020).
var tempo: String = Tempo.DEFAULT
## Share of the tempo circle 1 recharge the hero gets (T-020: 1; Fate 12 / 15 = 0.8).
var slot1_recharge_factor: float = 1.0

var health: int = 0
## Bot flag --immortal (T-008): take_damage changes nothing. False in a normal game.
var immortal: bool = false
## Health the hero lost this run (T-019, bot «BOT hp lost»); with --immortal — what it would have
## lost (every hit counted at full, nothing applied).
var hp_lost_total: int = 0
## Health lost by source (T-023, run journal): enemy id of the attacker → HP (with --immortal — what the
## hero would lose). A hit without a source counts as UNKNOWN_SOURCE.
var hp_lost_by_source: Dictionary[String, int] = {}
var level: int = 1
## Subclass id, "" until chosen on SUBCLASS_LEVEL (T-013: ruin or fate).
var subclass: String = ""
## Marked on POWER_LEVEL: button 3 opens (T-018: its spell is chosen, Fireball or Lightning Bolt).
var fireball_learned: bool = false

## Last non-zero moving direction (Misty Step when standing; T-006). Starts facing right.
var _last_direction: Vector2 = Vector2.RIGHT
## Seconds left of the red hurt flash (T-011).
var _hurt_left: float = 0.0

@onready var spell_caster: SpellCaster = $SpellCaster
@onready var experience: Experience = $Experience
@onready var spell_slots: SpellSlots = $SpellSlots
@onready var manual_caster: ManualCaster = $ManualCaster
@onready var items: HeroItems = $Items


func _ready() -> void:
	experience.level_reached.connect(apply_level)
	manual_caster.setup(self, spell_caster, spell_slots)
	items.setup(self)
	apply_tempo(Tempo.current)
	reset_health()


func _process(delta: float) -> void:
	tick_hurt_flash(delta)


func _physics_process(_delta: float) -> void:
	if is_dead():
		velocity = Vector2.ZERO
		return
	velocity = compute_velocity(get_move_direction(), move_speed)
	facing_direction()  # remembers the moving direction for Misty Step
	move_and_slide()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, hurt_color if is_hurt_flashing() else body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, outline_color, 3.0, true)


## Direction from the Input Map. Input.get_vector already limits length to 1,
## so a keyboard diagonal is (0.707, 0.707), not (1, 1).
func get_move_direction() -> Vector2:
	return Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")


## Unit direction the hero faces: the moving direction now, or the last one when standing
## (Misty Step, prototype.md §4). Also remembers the moving direction.
func facing_direction() -> Vector2:
	var moving: Vector2 = get_move_direction()
	if not moving.is_zero_approx():
		_last_direction = moving.normalized()
	return _last_direction


## Velocity for a direction. Length is clamped to 1 so a diagonal is never faster
## than a straight line; partial stick tilt still gives slower movement.
static func compute_velocity(direction: Vector2, speed: float) -> Vector2:
	return direction.limit_length(1.0) * speed


## Lowers health by amount; at 0 emits died once. A dead or immortal hero takes no more damage.
## source — enemy id of the attacker (T-023: the run journal counts the health lost by source).
func take_damage(amount: int, source: String = "") -> void:
	if is_dead() or amount <= 0:
		return
	var lost: int = amount if immortal else mini(amount, health)
	var key: String = source if not source.is_empty() else UNKNOWN_SOURCE
	hp_lost_by_source[key] = hp_lost_by_source.get(key, 0) + lost
	if immortal:
		hp_lost_total += amount
		return
	hp_lost_total += mini(amount, health)
	health = maxi(health - amount, 0)
	_hurt_left = hurt_flash_seconds
	queue_redraw()
	health_changed.emit(health, max_health)
	hurt.emit(amount)
	if health == 0:
		died.emit()


func is_hurt_flashing() -> bool:
	return _hurt_left > 0.0


func tick_hurt_flash(delta: float) -> void:
	if _hurt_left <= 0.0:
		return
	_hurt_left = maxf(_hurt_left - delta, 0.0)
	if _hurt_left == 0.0:
		queue_redraw()


## Full health, as at the start of a run.
func reset_health() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func is_dead() -> bool:
	return health <= 0


## Adds experience (a collected crystal). New levels are applied through Experience.level_reached.
func add_xp(amount: int) -> void:
	if is_dead():
		return
	experience.add(amount)


## Applies one new level: health +health_per_level (current and maximum), cantrip scaling,
## special rewards (prototype.md §2). Emits leveled_up with the rewards.
func apply_level(new_level: int) -> void:
	level = new_level
	max_health += health_per_level
	health += health_per_level
	health_changed.emit(health, max_health)
	spell_caster.hero_level = new_level
	manual_caster.set_hero_level(new_level)
	var rewards: Array[Dictionary] = []
	if new_level == ASI_LEVEL:
		intelligence += asi_intelligence
		rewards.append({"key": "UI_REWARD_ASI", "args": [asi_intelligence, spell_save_dc()]})
	if new_level == POWER_LEVEL:
		fireball_learned = true
		rewards.append({"key": "UI_REWARD_CANTRIPS", "args": []})
		# T-018 (D-040): the spell of button 3 is chosen on this level (Fireball / Lightning Bolt);
		# the main scene adds «UI_REWARD_SPELL» with the chosen one.
	leveled_up.emit(new_level, rewards)


## True when the hero has reached SUBCLASS_LEVEL and has not chosen a subclass yet (T-013).
func needs_subclass() -> bool:
	return level >= SUBCLASS_LEVEL and subclass.is_empty()


## Applies a subclass from data/subclasses.csv once (T-013, D-034). Returns the reward line for
## the «Received: …» plaque ({"key", "args"}); empty for an unknown id or a second choice.
func choose_subclass(id: String) -> Dictionary:
	var row: Dictionary = Data.subclasses.get(id, {})
	if row.is_empty() or not subclass.is_empty():
		return {}
	subclass = id
	var params: Dictionary = row["effect_params"]
	var reward: Dictionary = {}
	if params.has("fire_lightning_flat"):
		var bonus: int = int(params["fire_lightning_flat"])
		for damage_type: String in RUIN_DAMAGE_TYPES:
			spell_caster.add_type_bonus(damage_type, bonus)
		reward = {"key": "UI_REWARD_RUIN", "args": [bonus]}
	if params.has("cast_crit_from"):
		manual_caster.crit_from_face = int(params["cast_crit_from"])
		reward = {"key": "UI_REWARD_FATE", "args": [manual_caster.crit_from_face]}
	if params.has("crit_refunds_slot"):
		manual_caster.crit_refunds_slot = bool(params["crit_refunds_slot"])
	if params.has("slot1_recharge_s"):
		# 12 s of the «now» 15 s; T-020: the same share of every tempo (fast 8 s, very fast 5.6 s).
		slot1_recharge_factor = float(params["slot1_recharge_s"]) / Tempo.slot1_recharge(Tempo.DEFAULT)
		_apply_slot1_recharge()
	subclass_chosen.emit(id)
	return reward


## Applies a tempo mode (T-020, prototype.md §4c): magnet radius, experience thresholds (levels the
## lower thresholds give come at once) and the circle 1 slot recharge.
func apply_tempo(id: String) -> void:
	tempo = id
	pickup_radius = Tempo.magnet_px(id)
	experience.set_thresholds(Tempo.xp_thresholds(id, Experience.BASE_THRESHOLDS))
	_apply_slot1_recharge()


func _apply_slot1_recharge() -> void:
	var recharge: PackedFloat32Array = spell_slots.recharge_seconds
	recharge[0] = Tempo.slot1_recharge(tempo) * slot1_recharge_factor
	spell_slots.recharge_seconds = recharge


## Proficiency bonus by level (D&D: +2 on 1–4, +3 on 5–8, +4 on 9–12; prototype.md §3).
static func proficiency_for(hero_level: int) -> int:
	return 2 + floori((hero_level - 1) / 4.0)


## INT modifier now (prototype.md §3: +3, +4 from level 4; the chest identification, T-016).
func intelligence_modifier() -> int:
	return ability_modifier(intelligence)


## Ability modifier: 16 → +3, 18 → +4.
static func ability_modifier(score: int) -> int:
	return floori((score - 10) / 2.0)


## Spell save DC = 8 + proficiency + INT modifier (prototype.md §3: 13 on 1, 14 on 4, 15 on 5).
func spell_save_dc() -> int:
	return 8 + proficiency_for(level) + ability_modifier(intelligence)
