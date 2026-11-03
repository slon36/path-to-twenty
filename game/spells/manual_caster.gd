class_name ManualCaster
extends Node2D
## Manual spells of the hero on keys 1 / 2 / 3 (T-006, prototype.md §4, §5, D-016, D-028).
## Button 1 — Thunderwave (circle 1), 2 — Misty Step (circle 2, from level 3),
## 3 — Fireball (circle 3, from level 5; the spell itself is T-007, the button says «soon»).
## A button opens with its circle of slots (SpellSlots.unlock_levels). A cast spends a slot;
## without a slot nothing happens and the HUD button blinks red (cast_failed).
## A spell with damage rolls a d20 in plain sight (CastDie over the hero, roll_seconds),
## the effect lands when the face is revealed; the game is not paused.
## Cast die modes (prototype.md §5, F2): «only up» — 11–19 ×1.1; «both ways» — 1 ×0.5 «fizzle»;
## natural 20 — dice ×2 in both. The mode is kept between runs of one session (static).

signal spell_cast(spell_id: String)
## A cast did not happen: button 0..2 and the reason (Result).
signal cast_failed(button: int, reason: Result)
## The cast die shows its face: face 1–20 and the mode it was rolled in.
signal roll_revealed(face: int, mode: DiceMode)
## Natural 20 on a manual cast: the main scene makes it loud (prototype.md §8).
signal natural_20
signal dice_mode_changed(mode: DiceMode)

enum Result { CAST, INACTIVE, LOCKED, NOT_READY, NO_SLOT, BUSY }
enum DiceMode { UP_ONLY, BOTH_WAYS }

## Spell of each button (prototype.md §4: manual 6–8).
const BUTTON_SPELLS: PackedStringArray = ["thunderwave", "misty_step", "fireball"]
const BUTTON_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2", &"cast_3"]
## Manual spells with behaviour in this build; Fireball comes in T-007.
const READY_SPELLS: PackedStringArray = ["thunderwave", "misty_step"]
## Translation key of each dice mode name.
const DICE_MODE_KEYS: Dictionary[int, String] = {
	DiceMode.UP_ONLY: "UI_DICE_MODE_UP",
	DiceMode.BOTH_WAYS: "UI_DICE_MODE_BOTH",
}
const DAMAGE_COLORS: Dictionary[String, Color] = {
	"thunder": Color(0.7, 0.8, 1.0, 0.9),
	"fire": Color(1.0, 0.55, 0.15, 0.9),
}

## Cast die mode of this session (prototype.md §5: «only up» by default); survives «play again».
static var dice_mode: DiceMode = DiceMode.UP_ONLY

## Rolling time of the cast die, s (prototype.md §5: ~0.3 s).
@export var roll_seconds: float = 0.3
## «Only up»: faces from this one up to 19 multiply damage (prototype.md §5: 11–19 ×1.1).
@export var up_bonus_from_face: int = 11
@export var up_bonus: float = 1.1
## «Both ways»: face 1 multiplies damage (prototype.md §5: ×0.5 «fizzle»).
@export var fizzle_multiplier: float = 0.5
## Knockback time, s (looks: the enemy slides back instead of jumping).
@export var knockback_seconds: float = 0.15
## Cast die height over the hero centre, px.
@export var die_height: float = 110.0
@export var wave_seconds: float = 0.4
## The wave ring starts at this share of the radius (looks).
@export var wave_start: float = 0.2
@export var trail_seconds: float = 0.45
@export var trail_color: Color = Color(0.75, 0.85, 1.0, 0.55)

## Hero, damage numbers source and slots — set by Player.setup through setup().
var hero: Player = null
var spell_caster: SpellCaster = null
var slots: SpellSlots = null
## Node for world effects (wave, trail). Without it no effects are drawn (tests).
var effects: Node = null
## False — no casting (hero died).
var active: bool = true

## Roll in progress: {"spell_id", "face", "mode", "left"}; empty when none.
var _pending: Dictionary = {}
var _die: CastDie = null


func _ready() -> void:
	_die = CastDie.new()
	_die.position = Vector2(0.0, -die_height)
	add_child(_die)


func _physics_process(delta: float) -> void:
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	for i: int in BUTTON_ACTIONS.size():
		if event.is_action_pressed(BUTTON_ACTIONS[i]):
			get_viewport().set_input_as_handled()
			try_cast(i)
			return


## Connects the caster to its hero (called by Player._ready).
func setup(owner_hero: Player, caster: SpellCaster, hero_slots: SpellSlots) -> void:
	hero = owner_hero
	spell_caster = caster
	slots = hero_slots
	set_hero_level(hero.level)


## Applies a hero level: opens slot circles; damaging manual spells become upgradable
## by the level-up card «+1 damage die» (T-006 step 9).
func set_hero_level(level: int) -> void:
	slots.set_hero_level(level)
	for i: int in BUTTON_SPELLS.size():
		var id: String = BUTTON_SPELLS[i]
		if is_unlocked(i) and READY_SPELLS.has(id) and spell_caster.base_damage(id) != null:
			spell_caster.learn_manual(id)


static func circle_of(button: int) -> int:
	return int(Data.spells[BUTTON_SPELLS[button]]["circle"])


## Hero level that opens a button (its slot circle).
func unlock_level(button: int) -> int:
	return slots.unlock_level(circle_of(button))


func is_unlocked(button: int) -> bool:
	return hero != null and hero.level >= unlock_level(button)


## True when the button's spell exists in this build (Fireball — T-007).
static func is_implemented(button: int) -> bool:
	return READY_SPELLS.has(BUTTON_SPELLS[button])


func is_rolling() -> bool:
	return not _pending.is_empty()


func die() -> CastDie:
	return _die


## Presses a button: checks level, slot and the roll in progress, spends a slot and casts.
func try_cast(button: int) -> Result:
	if button < 0 or button >= BUTTON_SPELLS.size():
		return Result.INACTIVE
	if not active or hero == null or hero.is_dead():
		return Result.INACTIVE
	var id: String = BUTTON_SPELLS[button]
	var reason: Result = Result.CAST
	if not is_unlocked(button):
		reason = Result.LOCKED
	elif not is_implemented(button):
		reason = Result.NOT_READY
	elif spell_caster.base_damage(id) != null and is_rolling():
		return Result.BUSY  # one die at a time; no blink, the die is already on screen
	elif not slots.spend(circle_of(button), int(Data.spells[id]["slot_cost"])):
		reason = Result.NO_SLOT
	if reason != Result.CAST:
		cast_failed.emit(button, reason)
		return reason
	match id:
		"thunderwave":
			_start_roll(id)
		"misty_step":
			misty_step()
	spell_cast.emit(id)
	return Result.CAST


## Ticks the cast die; at the end of the roll the effect lands.
func advance(delta: float) -> void:
	if _pending.is_empty():
		return
	_pending["left"] = float(_pending["left"]) - delta
	if float(_pending["left"]) <= 0.0:
		finish_roll()


## Reveals the rolled face and applies the spell now (also used by tests).
func finish_roll() -> void:
	if _pending.is_empty():
		return
	var pending: Dictionary = _pending
	_pending = {}
	var face: int = pending["face"]
	var mode: DiceMode = pending["mode"]
	_die.reveal(face, Dice.is_nat20(face), is_fizzle(face, mode))
	roll_revealed.emit(face, mode)
	if Dice.is_nat20(face):
		natural_20.emit()
	if not active or hero == null or hero.is_dead():
		return
	if pending["spell_id"] == "thunderwave":
		thunderwave(face, mode, hero.global_position)


# --- Cast die ---------------------------------------------------------------------------------

## Damage multiplier of a face (prototype.md §5). Natural 20 is ×1.0 here: it doubles the dice.
func multiplier(face: int, mode: DiceMode) -> float:
	if Dice.is_nat20(face):
		return 1.0
	if mode == DiceMode.UP_ONLY:
		return up_bonus if face >= up_bonus_from_face else 1.0
	return fizzle_multiplier if face == 1 else 1.0


static func doubles_dice(face: int) -> bool:
	return Dice.is_nat20(face)


static func is_fizzle(face: int, mode: DiceMode) -> bool:
	return mode == DiceMode.BOTH_WAYS and face == 1


## Damage of a cast for a face: dice (×2 on a natural 20) + flat, then the face multiplier, rounded.
func roll_damage(damage: DamageDice, face: int, mode: DiceMode) -> int:
	var rolled: int = damage.roll(doubles_dice(face))
	return maxi(roundi(rolled * multiplier(face, mode)), 0)


## Saving throw (glossary: success — half damage, rounded down as in D&D).
static func damage_after_save(amount: int, saved: bool) -> int:
	return floori(amount / 2.0) if saved else amount


static func next_dice_mode(mode: DiceMode) -> DiceMode:
	return DiceMode.BOTH_WAYS if mode == DiceMode.UP_ONLY else DiceMode.UP_ONLY


## F2: switches the cast die mode of the session. Returns the new mode.
func toggle_dice_mode() -> DiceMode:
	dice_mode = next_dice_mode(dice_mode)
	dice_mode_changed.emit(dice_mode)
	return dice_mode


static func dice_mode_key(mode: DiceMode) -> String:
	return DICE_MODE_KEYS[mode]


# --- Spells -----------------------------------------------------------------------------------

## Spell save DC of the hero (prototype.md §3: 13 → 14 on level 4 → 15 on level 5).
func save_dc() -> int:
	return hero.spell_save_dc()


## Saving throw bonus of an enemy (column save_bonus of data/enemies.csv).
static func save_bonus(enemy: Enemy) -> int:
	return int(Data.enemies.get(enemy.enemy_id, {}).get("save_bonus", "0"))


## Living enemies whose circle touches a circle around center.
func enemies_in_radius(center: Vector2, radius: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		var reach: float = radius + enemy.radius
		if center.distance_squared_to(enemy.global_position) <= reach * reach:
			result.append(enemy)
	return result


## Thunderwave (prototype.md §4): damage is rolled once; every enemy in the circle makes
## a saving throw (d20 + save_bonus ≥ DC — half damage) and is knocked back by knockback_px.
## Returns [{"enemy", "save", "saved", "amount"}] in hit order (for tests).
func thunderwave(face: int, mode: DiceMode, center: Vector2) -> Array[Dictionary]:
	var id: String = "thunderwave"
	var row: Dictionary = Data.spells[id]
	var radius: float = spell_caster.radius_for(id)
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var dc: int = save_dc()
	var distance: float = float((row["params"] as Dictionary).get("knockback_px", 0))
	var result: Array[Dictionary] = []
	for enemy: Enemy in enemies_in_radius(center, radius):
		var save: int = Dice.d20() + save_bonus(enemy)
		var saved: bool = save >= dc
		var dealt: int = damage_after_save(amount, saved)
		result.append({"enemy": enemy, "save": save, "saved": saved, "amount": dealt})
		enemy.take_damage(dealt, doubles_dice(face))
		if not enemy.is_dead() and distance > 0.0:
			knock_back(enemy, center, distance)
	_ring(center, radius * wave_start, radius, DAMAGE_COLORS.get(row["damage_type"], Color.WHITE), false, wave_seconds)
	return result


## Where a knockback from center sends a point: straight away from center by distance.
static func knockback_target(at: Vector2, center: Vector2, distance: float) -> Vector2:
	var away: Vector2 = at - center
	if away.is_zero_approx():
		away = Vector2.RIGHT
	return at + away.normalized() * distance


## Pushes an enemy away from center by distance over knockback_seconds. Returns the tween.
func knock_back(enemy: Enemy, center: Vector2, distance: float) -> Tween:
	var target: Vector2 = knockback_target(enemy.global_position, center, distance)
	var tween: Tween = enemy.create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(enemy, "global_position", target, knockback_seconds) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tween


## Misty Step (prototype.md §4): teleport by teleport_px in the moving direction
## (standing — the last one), a short trail at the start point, no roll.
func misty_step() -> void:
	var params: Dictionary = Data.spells["misty_step"]["params"]
	var start: Vector2 = hero.global_position
	hero.global_position = start + hero.facing_direction() * float(params.get("teleport_px", 0))
	_ring(start, hero.radius * 1.4, hero.radius * 0.4, trail_color, true, trail_seconds)


func _start_roll(id: String) -> void:
	_pending = {"spell_id": id, "face": Dice.d20(), "mode": dice_mode, "left": roll_seconds}
	_die.start()


func _ring(center: Vector2, from: float, to: float, color: Color, filled: bool, seconds: float) -> void:
	if effects == null:
		return
	var ring: FadeRing = FadeRing.new()
	ring.radius_from = from
	ring.radius_to = to
	ring.color = color
	ring.filled = filled
	ring.duration = seconds
	effects.add_child(ring)
	ring.global_position = center
