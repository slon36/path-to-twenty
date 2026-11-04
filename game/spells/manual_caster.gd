class_name ManualCaster
extends Node2D
## Manual spells of the hero on keys 1 / 2 / 3 (T-006, prototype.md §4, §5, D-016, D-028).
## Button 1 — Thunderwave (circle 1), 2 — Misty Step (circle 2, from level 3),
## 3 — Fireball (circle 3, from level 5; T-007).
## A button opens with its circle of slots (SpellSlots.unlock_levels). A cast spends a slot;
## without a slot nothing happens and the HUD button blinks red (cast_failed).
## A spell with damage rolls a d20 in plain sight (CastDie over the hero, roll_seconds),
## the effect lands when the face is revealed; the game is not paused.
## Cast die modes (prototype.md §5, F2): «only up» — 11–19 ×1.1; «both ways» — 1 ×0.5 «fizzle»;
## natural 20 — dice ×2 in both. The mode is kept between runs of one session (static).
## T-007: Fireball aims at the densest crowd (the enemy within target_range_px of the hero with
## the most neighbours in the blast radius); no enemy in range — no cast, no slot spent.
## After the die the fire mote flies travel_s to the point and explodes (DEX save, half on success);
## the explosion asks for a strong camera shake (exploded). Saving throw bonus — Enemy.save_bonus.
## Synergy (D-031): Thunderwave on a Burning enemy always adds synergy_burning_dice fire damage,
## shown as a separate orange number. T-008 (prototype.md §4 v1.6): it is fire, so it gets the
## fire type bonus (Ruin +2), and a natural 20 of the cast doubles its dice too; T-009: and the
## face multiplier of the cast (×1.1 on 11–19).
## T-011: roll_started and thunderwave_released for the sounds; on a natural 20 the spell effect
## (wave, fire mote, blast rings) is gold and goes to gold_effects — a layer over the grey world —
## and the cast die lives there too (set_gold_layer), so both stay in colour during the slow motion.
## T-013 (D-034, subclass Fate): a cast crits from crit_from_face (Fate 16; otherwise only 20) —
## a crit doubles the dice and replaces the face multiplier in both die modes; with
## crit_refunds_slot the spent slot comes back at once (slot_refunded, the HUD pips flash).
## A Fate crit on 16–19 is purple (die, a short purple wave around the hero, fate_crit) — no slow
## motion, no grey world; gold and the slow motion stay with the natural 20 only (D-033).
## Auto attacks are not touched: they crit only on a natural 20 (DamageDice.roll_hit).
## T-015: the hero's effects are more transparent than enemy warnings (player_effect_alpha; the gold
## natural 20 effects stay as they are, D-033); the Fireball blast reaches full size in
## blast_grow_seconds and stays whole for blast_whole_seconds before it fades.

signal spell_cast(spell_id: String)
## A cast did not happen: button 0..2 and the reason (Result).
signal cast_failed(button: int, reason: Result)
## The cast die shows its face: face 1–20 and the mode it was rolled in.
signal roll_revealed(face: int, mode: DiceMode)
## Natural 20 on a manual cast: the main scene makes it loud (prototype.md §8).
signal natural_20
## A damaging cast started rolling its die (T-011: the dice sound).
signal roll_started(spell_id: String)
## Thunderwave went off at center (T-011: its sound).
signal thunderwave_released(center: Vector2, radius: float, natural_20: bool)
signal dice_mode_changed(mode: DiceMode)
## Fireball exploded at center (the main scene shakes the camera, prototype.md §8).
signal exploded(center: Vector2, radius: float, natural_20: bool)
## Misty Step moved the hero (T-012: its sound).
signal teleported(from: Vector2, to: Vector2)
## A Fate crit on a face below 20 (T-013): purple, no slow motion.
signal fate_crit(face: int)
## A crit gave back the slot of its circle (T-013, Fate).
signal slot_refunded(circle: int)

## NO_TARGET — Fireball with no enemy in range (T-007): nothing spent.
enum Result { CAST, INACTIVE, LOCKED, NO_TARGET, NO_SLOT, BUSY }
enum DiceMode { UP_ONLY, BOTH_WAYS }

## Spell of each button (prototype.md §4: manual 6–8).
const BUTTON_SPELLS: PackedStringArray = ["thunderwave", "misty_step", "fireball"]
const BUTTON_ACTIONS: Array[StringName] = [&"cast_1", &"cast_2", &"cast_3"]
## Translation key of each dice mode name.
const DICE_MODE_KEYS: Dictionary[int, String] = {
	DiceMode.UP_ONLY: "UI_DICE_MODE_UP",
	DiceMode.BOTH_WAYS: "UI_DICE_MODE_BOTH",
}
## Damage type of the Thunderwave synergy «огненная волна» (prototype.md §4): fire, so Ruin adds +2.
const SYNERGY_DAMAGE_TYPE: String = "fire"
## Damage source of the synergy for the bot stats (T-014, DamageStats).
const SYNERGY_SOURCE: String = "synergy"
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
## Fireball explosion looks (T-007): time, fill opacity; on a natural 20 an extra outer ring
## grows to natural_20_blast_scale × radius («взрыв крупнее»; the damage radius stays the same).
@export var blast_seconds: float = 0.55
## T-015 step 1и: the whole blast circle is visible for 0.3 s.
@export var blast_grow_seconds: float = 0.08
@export var blast_whole_seconds: float = 0.3
## Opacity of the hero's own effects (T-015 step 2: threats read better than our spells).
@export var player_effect_alpha: float = 0.7
@export var blast_fill_alpha: float = 0.5
@export var natural_20_blast_scale: float = 1.5
@export var natural_20_blast_color: Color = Color(1.0, 0.95, 0.6, 0.9)
## Spell effect of a natural 20 cast (T-011, D-033: «заклинание золотое»): the CastDie gold.
@export var natural_20_effect_color: Color = Color(1.0, 0.8, 0.15, 0.95)
## Fate crit on 16–19 (T-013: «фиолетовая вспышка кубика и короткая фиолетовая волна»), looks only.
@export var fate_color: Color = Color(0.72, 0.38, 1.0, 0.95)
@export var fate_wave_seconds: float = 0.25
## The purple wave grows from the hero's edge to this radius, px.
@export var fate_wave_radius: float = 90.0

## Hero, damage numbers source and slots — set by Player.setup through setup().
var hero: Player = null
var spell_caster: SpellCaster = null
var slots: SpellSlots = null
## Node for world effects (wave, trail). Without it no effects are drawn (tests).
var effects: Node = null
## Node for the effects of a natural 20 cast, on a layer over the grey world (T-011). Without it
## they go to effects.
var gold_effects: Node = null
## False — no casting (hero died).
var active: bool = true
## Lowest face of a manual cast that crits (D-028: 20; subclass Fate — cast_crit_from=16, T-013).
var crit_from_face: int = 20
## A crit of a cast gives its slot back (subclass Fate — crit_refunds_slot, T-013).
var crit_refunds_slot: bool = false

## Roll in progress: {"spell_id", "face", "mode", "left"}; empty when none.
var _pending: Dictionary = {}
var _die: CastDie = null
## Fireballs in flight: {"face", "mode", "from", "to", "left", "time", "node"}.
var _shots: Array[Dictionary] = []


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
		if is_unlocked(i) and spell_caster.base_damage(id) != null:
			spell_caster.learn_manual(id)


static func circle_of(button: int) -> int:
	return int(Data.spells[BUTTON_SPELLS[button]]["circle"])


## Hero level that opens a button (its slot circle).
func unlock_level(button: int) -> int:
	return slots.unlock_level(circle_of(button))


func is_unlocked(button: int) -> bool:
	return hero != null and hero.level >= unlock_level(button)


func is_rolling() -> bool:
	return not _pending.is_empty()


func die() -> CastDie:
	return _die


## Moves the cast die and natural 20 effects to a layer over the grey world (T-011). The die then
## follows this caster (the hero) at die_height.
func set_gold_layer(layer_node: Node2D) -> void:
	gold_effects = layer_node
	_die.reparent(layer_node, false)
	_die.anchor = self
	_die.anchor_offset = Vector2(0.0, -die_height)
	_die.follow_anchor()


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
	elif spell_caster.base_damage(id) != null and is_rolling():
		return Result.BUSY  # one die at a time; no blink, the die is already on screen
	elif id == "fireball" and fireball_target(hero.global_position) == null:
		reason = Result.NO_TARGET
	elif not slots.spend(circle_of(button), int(Data.spells[id]["slot_cost"])):
		reason = Result.NO_SLOT
	if reason != Result.CAST:
		cast_failed.emit(button, reason)
		return reason
	match id:
		"thunderwave", "fireball":
			_start_roll(id)
		"misty_step":
			misty_step()
	spell_cast.emit(id)
	return Result.CAST


## Ticks the cast die (at the end of the roll the effect lands) and the Fireballs in flight.
func advance(delta: float) -> void:
	_advance_shots(delta)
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
	_die.reveal(face, Dice.is_nat20(face), is_fizzle(face, mode), is_fate_crit(face))
	roll_revealed.emit(face, mode)
	if Dice.is_nat20(face):
		natural_20.emit()
	elif is_fate_crit(face):
		_fate_wave()
		fate_crit.emit(face)
	if is_crit(face) and crit_refunds_slot:
		refund_slot(pending["spell_id"])
	if not active or hero == null or hero.is_dead():
		return
	match pending["spell_id"]:
		"thunderwave":
			thunderwave(face, mode, hero.global_position)
		"fireball":
			# The crowd moved while the die rolled: aim again; nobody left — the old point.
			var target: Enemy = fireball_target(hero.global_position)
			var point: Vector2 = target.global_position if target != null else pending["point"]
			launch_fireball(face, mode, hero.global_position, point)


# --- Cast die ---------------------------------------------------------------------------------

## Damage multiplier of a face (prototype.md §5). A crit (natural 20, Fate 16–19) is ×1.0 here:
## it doubles the dice instead (T-013: the Fate crit replaces the face multiplier).
func multiplier(face: int, mode: DiceMode) -> float:
	if is_crit(face):
		return 1.0
	if mode == DiceMode.UP_ONLY:
		return up_bonus if face >= up_bonus_from_face else 1.0
	return fizzle_multiplier if face == 1 else 1.0


## True when a cast face crits: a natural 20, or from crit_from_face up (Fate: 16–20, T-013).
func is_crit(face: int) -> bool:
	return Dice.is_nat20(face) or face >= crit_from_face


## A crit of Fate below 20 (T-013): purple, without the natural 20 slow motion.
func is_fate_crit(face: int) -> bool:
	return is_crit(face) and not Dice.is_nat20(face)


## A crit doubles the damage dice (D&D; natural 20 and Fate crits).
func doubles_dice(face: int) -> bool:
	return is_crit(face)


## Gives back the slot a spell spent (T-013, Fate crit). The HUD flashes the pips (slot_refunded).
func refund_slot(spell_id: String) -> void:
	var circle: int = int(Data.spells[spell_id]["circle"])
	slots.refund(circle, int(Data.spells[spell_id]["slot_cost"]))
	slot_refunded.emit(circle)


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


## Living enemies whose circle touches a circle around center.
func enemies_in_radius(center: Vector2, radius: float) -> Array[Enemy]:
	return Enemy.in_radius(get_tree(), center, radius)


## Thunderwave (prototype.md §4): damage is rolled once; every enemy in the circle makes
## a saving throw (d20 + save_bonus ≥ DC — half damage) and is knocked back by knockback_px.
## Synergy (D-031): an enemy that was Burning also takes synergy_burning_dice fire damage
## (rolled once per cast, no save, always; + fire type bonus; dice ×2 on a natural 20;
## the face multiplier of the cast, T-009)
## as a separate orange number.
## Returns [{"enemy", "save", "saved", "amount", "synergy"}] in hit order (for tests).
func thunderwave(face: int, mode: DiceMode, center: Vector2) -> Array[Dictionary]:
	var id: String = "thunderwave"
	var row: Dictionary = Data.spells[id]
	var params: Dictionary = row["params"]
	var radius: float = spell_caster.radius_for(id)
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var dc: int = save_dc()
	var distance: float = float(params.get("knockback_px", 0))
	var targets: Array[Enemy] = enemies_in_radius(center, radius)
	var synergy: int = _roll_synergy(params, targets, face, mode)
	var result: Array[Dictionary] = []
	for enemy: Enemy in targets:
		var was_burning: bool = enemy.is_burning()
		var save: int = Dice.d20() + enemy.save_bonus
		var saved: bool = save >= dc
		var dealt: int = damage_after_save(amount, saved)
		enemy.take_damage(dealt, doubles_dice(face), Enemy.HitStyle.NORMAL, id)
		var extra: int = synergy if was_burning and not enemy.is_dead() else 0
		if extra > 0:
			enemy.take_damage(extra, false, Enemy.HitStyle.SYNERGY, SYNERGY_SOURCE)
		result.append({"enemy": enemy, "save": save, "saved": saved, "amount": dealt, "synergy": extra})
		if not enemy.is_dead() and distance > 0.0:
			knock_back(enemy, center, distance)
	var gold: bool = Dice.is_nat20(face)
	var color: Color = natural_20_effect_color if gold else DAMAGE_COLORS.get(row["damage_type"], Color.WHITE)
	_ring(center, radius * wave_start, radius, color, false, wave_seconds, gold)
	thunderwave_released.emit(center, radius, gold)
	return result


## Synergy damage of one Thunderwave: synergy_burning_dice rolled once when any target is Burning.
## Gets the fire type bonus (Ruin) and doubles its dice on a natural 20 of the cast (T-008).
## T-009: the synergy is part of the cast, so the face multiplier of the cast applies to it too
## (prototype.md §4: ×1.1 on 11–19 in «only up»; ×0.5 on a 1 in «both ways»), rounded like the cast.
func _roll_synergy(params: Dictionary, targets: Array[Enemy], face: int, mode: DiceMode) -> int:
	var text: String = str(params.get("synergy_burning_dice", ""))
	if text.is_empty() or not targets.any(func(enemy: Enemy) -> bool: return enemy.is_burning()):
		return 0
	var dice: DamageDice = synergy_dice(text)
	return roll_damage(dice, face, mode) if dice != null else 0


## Synergy dice with the fire type bonus of the hero (Ruin from level 3: 2d6 → 2d6+2).
func synergy_dice(text: String) -> DamageDice:
	var dice: DamageDice = DamageDice.parse(text)
	if dice == null:
		return null
	return dice.modified(0, spell_caster.type_bonus(SYNERGY_DAMAGE_TYPE))


## Fireball target (T-007): among living enemies within target_range_px of `from`, the one with
## the most other enemies within the blast radius (centre to centre); a tie goes to the nearer one.
## Null when no enemy is in range.
func fireball_target(from: Vector2) -> Enemy:
	var params: Dictionary = Data.spells["fireball"]["params"]
	var max_range: float = float(params.get("target_range_px", 0))
	var neighbour_radius: float = spell_caster.radius_for("fireball")
	var enemies: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy != null and not enemy.is_dead() and enemy.is_inside_tree():
			enemies.append(enemy)
	var best: Enemy = null
	var best_neighbours: int = -1
	var best_distance: float = INF
	for enemy: Enemy in enemies:
		var distance: float = from.distance_squared_to(enemy.global_position)
		if distance > max_range * max_range:
			continue
		var neighbours: int = count_neighbours(enemy, enemies, neighbour_radius)
		if neighbours > best_neighbours or (neighbours == best_neighbours and distance < best_distance):
			best = enemy
			best_neighbours = neighbours
			best_distance = distance
	return best


## Other enemies whose centres are within radius of the enemy's centre.
static func count_neighbours(enemy: Enemy, enemies: Array[Enemy], radius: float) -> int:
	var count: int = 0
	for other: Enemy in enemies:
		if other != enemy and enemy.global_position.distance_squared_to(other.global_position) <= radius * radius:
			count += 1
	return count


## Sends a Fireball from `from` to `to`: it explodes after travel_s (prototype.md §4: ~0.25 s).
func launch_fireball(face: int, mode: DiceMode, from: Vector2, to: Vector2) -> void:
	var travel: float = float(Data.spells["fireball"]["params"].get("travel_s", 0.0))
	var node: FireballShot = null
	var parent: Node = _effects_node(Dice.is_nat20(face))
	if parent != null:
		node = FireballShot.new()
		if Dice.is_nat20(face):
			node.color = natural_20_effect_color
		parent.add_child(node)
		node.global_position = from
	_shots.append({"face": face, "mode": mode, "from": from, "to": to, "left": travel, "time": travel, "node": node})
	if travel <= 0.0:
		_advance_shots(0.0)


func shots_in_flight() -> int:
	return _shots.size()


func _advance_shots(delta: float) -> void:
	var landed: Array[Dictionary] = []
	for shot: Dictionary in _shots:
		shot["left"] = float(shot["left"]) - delta
		var time: float = float(shot["time"])
		var t: float = 1.0 if time <= 0.0 else clampf(1.0 - float(shot["left"]) / time, 0.0, 1.0)
		var node: FireballShot = shot["node"]
		if is_instance_valid(node):
			node.global_position = (shot["from"] as Vector2).lerp(shot["to"], t)
		if float(shot["left"]) <= 0.0:
			landed.append(shot)
	for shot: Dictionary in landed:
		_shots.erase(shot)
		var node: FireballShot = shot["node"]
		if is_instance_valid(node):
			node.queue_free()
		fireball(shot["face"], shot["mode"], shot["to"])


## Fireball explosion (prototype.md §4): 8d6 fire (+ upgrades and Ruin) rolled once; every enemy
## touching the blast circle makes a DEX save (d20 + save_bonus ≥ DC — half, rounded down).
## Returns [{"enemy", "save", "saved", "amount"}] in hit order (for tests).
func fireball(face: int, mode: DiceMode, center: Vector2) -> Array[Dictionary]:
	var id: String = "fireball"
	var row: Dictionary = Data.spells[id]
	var radius: float = spell_caster.radius_for(id)
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var dc: int = save_dc()
	var result: Array[Dictionary] = []
	for enemy: Enemy in enemies_in_radius(center, radius):
		var save: int = Dice.d20() + enemy.save_bonus
		var saved: bool = save >= dc
		var dealt: int = damage_after_save(amount, saved)
		result.append({"enemy": enemy, "save": save, "saved": saved, "amount": dealt})
		enemy.take_damage(dealt, doubles_dice(face), Enemy.HitStyle.NORMAL, id)
	var gold: bool = Dice.is_nat20(face)
	var color: Color = natural_20_effect_color if gold else DAMAGE_COLORS.get(row["damage_type"], Color.WHITE)
	var grow: float = blast_grow_seconds
	var hold: float = blast_grow_seconds + blast_whole_seconds
	_ring(center, radius * wave_start, radius, Color(color, blast_fill_alpha), true, blast_seconds, gold, grow, hold)
	_ring(center, radius * wave_start, radius, color, false, blast_seconds, gold, grow, hold)
	if gold:
		_ring(center, radius, radius * natural_20_blast_scale, natural_20_blast_color, false, blast_seconds * 1.3, true)
	exploded.emit(center, radius, gold)
	return result


## Where a knockback from center sends a point: straight away from center by distance.
static func knockback_target(at: Vector2, center: Vector2, distance: float) -> Vector2:
	var away: Vector2 = at - center
	if away.is_zero_approx():
		away = Vector2.RIGHT
	return at + away.normalized() * distance


## Pushes an enemy away from center by distance over knockback_seconds. Returns the tween;
## null for an immovable enemy (T-010: boss totems stay in place).
func knock_back(enemy: Enemy, center: Vector2, distance: float) -> Tween:
	if enemy.immovable:
		return null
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
	teleported.emit(start, hero.global_position)


func _start_roll(id: String) -> void:
	_pending = {"spell_id": id, "face": Dice.d20(), "mode": dice_mode, "left": roll_seconds}
	if id == "fireball":
		var target: Enemy = fireball_target(hero.global_position)
		_pending["point"] = target.global_position if target != null else hero.global_position
	_die.start()
	roll_started.emit(id)


## Fate crit (T-013): a short purple wave from the hero's edge, on the normal effects layer.
func _fate_wave() -> void:
	if hero == null:
		return
	_ring(hero.global_position, hero.radius, fate_wave_radius, fate_color, false, fate_wave_seconds)


## Where an effect goes: a natural 20 one — to gold_effects when set (T-011), else effects.
func _effects_node(gold: bool) -> Node:
	if gold and gold_effects != null:
		return gold_effects
	return effects


## A ring effect; grow / fade_from — FadeRing.grow_seconds / fade_from (T-015). The hero's effects
## get player_effect_alpha, the gold ones of a natural 20 do not.
func _ring(center: Vector2, from: float, to: float, color: Color, filled: bool, seconds: float,
		gold: bool = false, grow: float = -1.0, fade_from: float = 0.0) -> void:
	var parent: Node = _effects_node(gold)
	if parent == null:
		return
	var ring: FadeRing = FadeRing.new()
	ring.radius_from = from
	ring.radius_to = to
	ring.color = color if gold else Color(color, color.a * player_effect_alpha)
	ring.grow_seconds = grow
	ring.fade_from = fade_from
	ring.filled = filled
	ring.duration = seconds
	parent.add_child(ring)
	ring.global_position = center
