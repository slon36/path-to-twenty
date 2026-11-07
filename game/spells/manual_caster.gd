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
## T-018 (D-040, prototype.md §4b, «Книга заклинаний»): the spell of a button is chosen when the
## button opens — button 1 (level 1): Thunderwave / Burning Hands, button 3 (level 5): Fireball /
## Lightning Bolt; button 2 has one option for now (Misty Step). button_spells holds the spells
## of this hero; until a choice is made a button keeps its first option (BUTTON_SPELLS).
## Burning Hands (SRD 5.2.1): a 15 ft cone (cone length radius_px) in the moving direction
## (standing — towards the nearest enemy), DEX save, half on success. Lightning Bolt (SRD 5.2.1):
## a line line_length_px × line_width_px from the hero through the nearest enemy by edge (the line
## of the T-016 wand, HeroItems), DEX save, half. Both are casts: cast die, Fate crit, Ruin +2.
## T-019 (D-041, prototype.md §4b): Thunderwave and Burning Hands are out of the choice (code kept,
## spells.csv status «выключено»). Button 1: Chromatic Orb / Ice Knife / Grease; button 3: Fireball /
## Lightning Bolt (line 750 × 76) / Ice Storm / Vitriolic Sphere. Until a choice the HUD shows «?».
## Chromatic Orb: a mote flies to the nearest enemy, 3d8 of the element chosen on the card
## (orb_element: fire, cold, lightning, acid); the d8s show over the target (OrbDice); a double —
## the orb leaps once to the nearest other enemy within leap_px of the target, a new damage roll.
## Ice Knife: a shard flies to the nearest enemy, 1d10 piercing, then a 2d6 cold burst radius_px
## (56) around it — the target and everyone near, DEX save, half. Grease: a GreasePool of 150 px at the
## centre of the crowd_size nearest enemies — no die (no damage), saves and Prone are the pool's.
## Ice Storm: 2d10 bludgeoning + 4d6 cold r150 at the densest crowd, DEX half; the ground slows by
## ground_slow for ground_s. Vitriolic Sphere: 8d4 acid r150, DEX half; who failed takes later_dice
## acid later_s after (rolled with the cast: crit and face multiplier apply). All damaging ones are
## casts: cast die, Fate crit, Ruin +2 (fire / lightning only), «+1 die» on damage_dice.
## T-021 (D-040, D-041, prototype.md §4b): button 2 (level 3) — Misty Step / Web / Hold Person; Lightning
## Bolt line 114 px wide. Web: a WebPool of 150 px at the centre of the crowd_size nearest enemies, no
## die; saves, Restrained and the fire are the pool's. Hold Person: the nearest humanoid within range_px
## by edge (not already Paralyzed), WIS save, a failure — Paralyzed paralyzed_s with a repeat save every
## resave_every_s (Enemy). No humanoid — no cast, the slot stays, «immune» over the nearest enemy.
## Saves go through Enemy.save_against (Restrained: DEX with Disadvantage; Paralyzed: DEX fails).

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
## Burning Hands went off from origin towards direction (T-018: its sound).
signal burning_hands_released(origin: Vector2, direction: Vector2, natural_20: bool)
## Lightning Bolt went off along the line from → to (T-018: its sound).
signal lightning_bolt_released(from: Vector2, to: Vector2, natural_20: bool)
## The spell of a button was chosen (T-018).
signal spell_chosen(button: int, spell_id: String)
## Chromatic Orb hit a target: the d8 faces and the damage (T-019).
signal orb_struck(target: Enemy, faces: PackedInt32Array, amount: int, natural_20: bool)
## Chromatic Orb rolled a double and leaps to `to` (T-019, bot «BOT orb leap»).
signal orb_leaped(from: Vector2, to: Enemy)
## Ice Knife burst at center (T-019: its sound).
signal ice_knife_released(center: Vector2, natural_20: bool)
## Grease puddle made (T-019: its sound).
signal grease_created(pool: GreasePool)
## Web made (T-021: its sound, the bot log).
signal web_created(web: WebPool)
## Hold Person went off (T-021): its target and the save; saved — the target resisted.
signal hold_cast(target: Enemy, saved: bool)
## Hold Person found no humanoid (T-021): «immune» shows over `enemy` (the nearest one; null — none).
signal hold_immune(enemy: Enemy)
## Ice Storm / Vitriolic Sphere went off at center (T-019: shake and sound like Fireball's).
signal blast_released(spell_id: String, center: Vector2, radius: float, natural_20: bool)
## A Fate crit on a face below 20 (T-013): purple, no slow motion.
signal fate_crit(face: int)
## A crit gave back the slot of its circle (T-013, Fate).
signal slot_refunded(circle: int)

## NO_TARGET — no enemy for the spell (Fireball, Lightning Bolt, T-019: all new ones): nothing spent.
enum Result { CAST, INACTIVE, LOCKED, NO_TARGET, NO_SLOT, BUSY }
enum DiceMode { UP_ONLY, BOTH_WAYS }

## Spell of each button before any choice — the first option (prototype.md §4: manual 6–8).
## T-019: the HUD shows «?» on a button with a choice until it is made (UI_CAST_UNKNOWN).
const BUTTON_SPELLS: PackedStringArray = ["chromatic_orb", "misty_step", "fireball"]
## Options of each button when it opens (T-018, D-040; T-019, D-041, prototype.md §4b); one option —
## no choice. Thunderwave and Burning Hands are off (D-041): their code stays, they are not offered.
const BUTTON_OPTIONS: Array = [
	["chromatic_orb", "ice_knife", "grease"], ["misty_step", "web", "hold_person"],
	["fireball", "lightning_bolt", "ice_storm", "vitriolic_sphere"],
]
## Elements of Chromatic Orb on its card (SRD 5.2.1: our four of six; prototype.md §4b), the first —
## the default.
const ORB_ELEMENTS: PackedStringArray = ["fire", "cold", "lightning", "acid"]
## Spells that fly to the densest crowd and explode there (Fireball, T-019: Ice Storm, Vitriolic Sphere).
const AREA_SPELLS: PackedStringArray = ["fireball", "ice_storm", "vitriolic_sphere"]
## Spells that fly as a mote to the nearest enemy (T-019).
const SHOT_SPELLS: PackedStringArray = ["chromatic_orb", "ice_knife"]
## Slot circle of each button (prototype.md §5: 1 / 2 / 3; every option has its button's circle).
const BUTTON_CIRCLES: PackedInt32Array = [1, 2, 3]
## Spells that roll the cast die (damage) and their effect.
const ROLLED_SPELLS: PackedStringArray = [
	"thunderwave", "fireball", "burning_hands", "lightning_bolt",
	"chromatic_orb", "ice_knife", "ice_storm", "vitriolic_sphere",
]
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
	"lightning": Color(0.75, 0.9, 1.0, 0.9),
	"cold": Color(0.6, 0.88, 1.0, 0.9),
	"acid": Color(0.55, 0.95, 0.25, 0.9),
	"piercing": Color(0.85, 0.95, 1.0, 0.9),
	"bludgeoning": Color(0.85, 0.92, 1.0, 0.9),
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
## Burning Hands cone look (T-018): fill and edge colours come from DAMAGE_COLORS; time, opacity.
@export var cone_seconds: float = 0.35
@export var cone_fill_alpha: float = 0.45
## Lightning Bolt look (T-018, the line of the T-016 wand): band, core, fade time.
@export var bolt_color: Color = Color(0.6, 0.8, 1.0, 0.45)
@export var bolt_core_color: Color = Color(1.0, 1.0, 0.85, 0.95)
@export var bolt_seconds: float = 0.3
## T-019: an Ice Storm ground refreshes Slowed for this long on each enemy on it every tick, s
## (leaving the ground ends the slow quickly).
@export var ground_slow_refresh: float = 0.1
## Size of the Chromatic Orb / Ice Knife mote, px (looks).
@export var mote_radius: float = 8.0
## Hold Person ring over its target (T-021, looks).
@export var hold_color: Color = Color(0.85, 0.7, 1.0, 0.9)
## Status words over enemies (T-021, looks): this far above the enemy edge, px.
@export var word_height: float = 18.0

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
## Spell of each button for this hero (T-018: the choice when the button opens).
var button_spells: PackedStringArray = BUTTON_SPELLS.duplicate()
## Element of Chromatic Orb (T-019: chosen on its card; fire by default).
var orb_element: String = ORB_ELEMENTS[0]

## Buttons whose spell was chosen (T-018).
var _chosen: Array[bool] = [false, false, false]
## «+1 die» upgrades a button keeps while its spell cannot take them (T-023: a scroll put a spell without
## damage there — Grease, Misty Step, Web, Hold Person); they go to the next damage spell on that button.
var _held_dice: Array[int] = [0, 0, 0]

## Roll in progress: {"spell_id", "face", "mode", "left"}; empty when none.
var _pending: Dictionary = {}
var _die: CastDie = null
## Fireballs in flight: {"face", "mode", "from", "to", "left", "time", "node"}; T-019: + "spell".
var _shots: Array[Dictionary] = []
## Chromatic Orb / Ice Knife motes in flight (T-019): {"spell", "face", "mode", "pos", "target",
## "leaped", "node"}.
var _motes: Array[Dictionary] = []
## Ice Storm grounds (T-019): {"center", "radius", "left"}.
var _grounds: Array[Dictionary] = []
## Vitriolic Sphere second hits waiting (T-019): {"enemies", "amount", "crit", "left", "center"}.
var _later_hits: Array[Dictionary] = []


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
	for i: int in button_spells.size():
		var id: String = button_spells[i]
		if is_unlocked(i) and spell_caster.base_damage(id) != null:
			spell_caster.learn_manual(id)


static func circle_of(button: int) -> int:
	return BUTTON_CIRCLES[button]


## Spell on a button now (T-018).
func spell_of(button: int) -> String:
	return button_spells[button]


## Options of a button (T-018); one option means no choice.
static func options(button: int) -> PackedStringArray:
	return PackedStringArray(BUTTON_OPTIONS[button])


## True when a button is open, has more than one option and its spell is not chosen yet (T-018).
func needs_choice(button: int) -> bool:
	return is_unlocked(button) and options(button).size() > 1 and not _chosen[button]


## First button waiting for its choice, or -1 (T-018). at_level ≥ 1 — only buttons that open on
## that level or earlier (several levels at once: the choice comes with its own level).
func next_choice_button(at_level: int = 0) -> int:
	for i: int in button_spells.size():
		if needs_choice(i) and (at_level < 1 or unlock_level(i) <= at_level):
			return i
	return -1


func is_chosen(button: int) -> bool:
	return _chosen[button]


## Puts an option on a button once (T-018). The first option that the button held by default is
## forgotten by the SpellCaster (its upgrades too: the choice comes before the cards of its level).
## Returns false for a wrong button, an id that is not an option, or a second choice.
func choose_spell(button: int, id: String) -> bool:
	if button < 0 or button >= button_spells.size() or _chosen[button] or not options(button).has(id):
		return false
	var old: String = button_spells[button]
	if old != id:
		spell_caster.forget_manual(old)
	button_spells[button] = id
	_chosen[button] = true
	if is_unlocked(button) and spell_caster.base_damage(id) != null:
		spell_caster.learn_manual(id)
	spell_chosen.emit(button, id)
	return true


## A spell scroll (T-022, D-040, SRD 5.2.1 Spell Scroll; prototype.md §4b) puts another option on an open
## button: the spell there now is forgotten, the new one is learned; slots stay as they are.
## T-023 (prototype.md §4b): the button's «+1 die» upgrades go to the new spell (a late scroll must not
## weaken the button); a spell without damage cannot take them — the button keeps them (held_dice) for the
## next damage spell there. Returns the old spell id, or "" for a closed button, an id that is not an
## option or the same spell.
func replace_spell(button: int, id: String) -> String:
	if button < 0 or button >= button_spells.size() or not is_unlocked(button) or not options(button).has(id):
		return ""
	var old: String = button_spells[button]
	if old == id:
		return ""
	var carried: int = spell_caster.upgrade_level(old, SpellCaster.UPGRADE_DICE) + _held_dice[button]
	spell_caster.forget_manual(old)
	button_spells[button] = id
	_chosen[button] = true
	if spell_caster.base_damage(id) != null:
		spell_caster.learn_manual(id)
	var moved: int = 0
	while moved < carried and spell_caster.upgrade(id, SpellCaster.UPGRADE_DICE):
		moved += 1
	_held_dice[button] = carried - moved
	spell_chosen.emit(button, id)
	return old


## «+1 die» upgrades the button keeps for its next damage spell (T-023).
func held_dice(button: int) -> int:
	return _held_dice[button] if button >= 0 and button < _held_dice.size() else 0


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
	if button < 0 or button >= button_spells.size():
		return Result.INACTIVE
	if not active or hero == null or hero.is_dead():
		return Result.INACTIVE
	var id: String = button_spells[button]
	var reason: Result = Result.CAST
	if not is_unlocked(button):
		reason = Result.LOCKED
	elif spell_caster.base_damage(id) != null and is_rolling():
		return Result.BUSY  # one die at a time; no blink, the die is already on screen
	elif not has_target(id, hero.global_position):
		reason = Result.NO_TARGET
	elif not slots.spend(circle_of(button), int(Data.spells[id]["slot_cost"])):
		reason = Result.NO_SLOT
	if reason != Result.CAST:
		if reason == Result.NO_TARGET and id == "hold_person":
			_show_immune(SpellCaster.nearest_enemy(get_tree(), hero.global_position))
		cast_failed.emit(button, reason)
		return reason
	if ROLLED_SPELLS.has(id):
		_start_roll(id)
	elif id == "misty_step":
		misty_step()
	elif id == "grease":
		grease(grease_center(hero.global_position))
	elif id == "web":
		web(web_center(hero.global_position))
	elif id == "hold_person":
		hold_person(hold_target(hero.global_position))
	spell_cast.emit(id)
	return Result.CAST


## True when a spell has something to aim at from `from` (T-019: NO_TARGET otherwise). Spells
## without a target (Misty Step, Thunderwave, Burning Hands) always can.
func has_target(id: String, from: Vector2) -> bool:
	if AREA_SPELLS.has(id):
		return area_target(id, from) != null
	if id == "lightning_bolt":
		return bolt_direction(from) != Vector2.ZERO
	if SHOT_SPELLS.has(id):
		return shot_target(id, from) != null
	if id == "grease" or id == "web":
		return SpellCaster.nearest_enemy(get_tree(), from) != null
	if id == "hold_person":
		return hold_target(from) != null
	return true


## Ticks the cast die (at the end of the roll the effect lands), the Fireballs in flight and
## (T-019) the motes, the Ice Storm grounds and the Vitriolic Sphere second hits.
func advance(delta: float) -> void:
	_advance_shots(delta)
	_advance_motes(delta)
	_advance_grounds(delta)
	_advance_later_hits(delta)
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
		"fireball", "ice_storm", "vitriolic_sphere":
			# The crowd moved while the die rolled: aim again; nobody left — the old point.
			var id: String = pending["spell_id"]
			var target: Enemy = area_target(id, hero.global_position)
			var point: Vector2 = target.global_position if target != null else pending["point"]
			launch_area(id, face, mode, hero.global_position, point)
		"chromatic_orb", "ice_knife":
			var target: Enemy = shot_target(pending["spell_id"], hero.global_position)
			if target != null:
				launch_mote(pending["spell_id"], face, mode, hero.global_position, target)
		"burning_hands":
			burning_hands(face, mode, hero.global_position, cone_direction())
		"lightning_bolt":
			# The crowd moved while the die rolled: the densest direction again; none — the old one.
			var direction: Vector2 = bolt_direction(hero.global_position)
			var point: Vector2 = hero.global_position + direction if direction != Vector2.ZERO else pending["point"]
			lightning_bolt(face, mode, hero.global_position, point)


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
	return area_target("fireball", from)


## Target of an area spell (Fireball; T-019: Ice Storm, Vitriolic Sphere) — the densest crowd by
## its own target_range_px and radius.
func area_target(id: String, from: Vector2) -> Enemy:
	var params: Dictionary = Data.spells[id]["params"]
	var max_range: float = float(params.get("target_range_px", 0))
	var neighbour_radius: float = spell_caster.radius_for(id)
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
	launch_area("fireball", face, mode, from, to)


## Sends an area spell (Fireball, Ice Storm, Vitriolic Sphere) from `from` to `to`; it lands after
## its travel_s.
func launch_area(id: String, face: int, mode: DiceMode, from: Vector2, to: Vector2) -> void:
	var travel: float = float(Data.spells[id]["params"].get("travel_s", 0.0))
	var node: FireballShot = null
	var parent: Node = _effects_node(Dice.is_nat20(face))
	if parent != null:
		node = FireballShot.new()
		node.color = natural_20_effect_color if Dice.is_nat20(face) \
			else Color(DAMAGE_COLORS.get(_look_type(id), Color.WHITE), 1.0)
		parent.add_child(node)
		node.global_position = from
	_shots.append({"spell": id, "face": face, "mode": mode, "from": from, "to": to, "left": travel,
		"time": travel, "node": node})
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
		match str(shot.get("spell", "fireball")):
			"ice_storm":
				ice_storm(shot["face"], shot["mode"], shot["to"])
			"vitriolic_sphere":
				vitriolic_sphere(shot["face"], shot["mode"], shot["to"])
			_:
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
		var throw: Dictionary = enemy.save_against("DEX", dc)
		var saved: bool = throw["saved"]
		var dealt: int = damage_after_save(amount, saved)
		result.append({"enemy": enemy, "save": throw["save"], "saved": saved, "amount": dealt})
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


# --- Burning Hands and Lightning Bolt (T-018, D-040, prototype.md §4b) ------------------------

## Half angle of a cone, radians. SRD 5.2.1: a Cone's width at a point equals that point's distance
## from the origin (cone_width_ratio 1) → half angle atan(ratio / 2) ≈ 26.6°.
static func cone_half_angle(id: String = "burning_hands") -> float:
	var ratio: float = float(Data.spells[id]["params"].get("cone_width_ratio", 1.0))
	return atan(ratio / 2.0)


## True when an enemy circle touches a cone from origin along direction (length, half_angle):
## its edge is within the length and the circle reaches inside the angle (the angle grows by
## asin(r / d) for a circle of radius r at distance d). A circle over the origin is always hit.
static func cone_touches_circle(origin: Vector2, direction: Vector2, length: float, half_angle: float,
		center: Vector2, radius: float) -> bool:
	var to: Vector2 = center - origin
	var distance: float = to.length()
	if distance <= radius:
		return true
	if distance - radius > length:
		return false
	var spread: float = half_angle + asin(clampf(radius / distance, 0.0, 1.0))
	return absf(direction.angle_to(to)) <= spread


## Living enemies whose circle touches the cone.
func enemies_in_cone(origin: Vector2, direction: Vector2, length: float, half_angle: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		if cone_touches_circle(origin, direction, length, half_angle, enemy.global_position, enemy.radius):
			result.append(enemy)
	return result


## Direction of Burning Hands (prototype.md §4b): the moving direction; standing — towards the
## nearest enemy by edge; nobody around — the last facing direction.
func cone_direction() -> Vector2:
	var moving: Vector2 = hero.get_move_direction()
	if not moving.is_zero_approx():
		return moving.normalized()
	var nearest: Enemy = SpellCaster.nearest_enemy(get_tree(), hero.global_position)
	if nearest != null and not nearest.global_position.is_equal_approx(hero.global_position):
		return hero.global_position.direction_to(nearest.global_position)
	return hero.facing_direction()


## Burning Hands (SRD 5.2.1): 3d6 fire (+ «+1 die» cards and Ruin) rolled once; every enemy
## touching the cone of radius_px makes a DEX save against the hero DC — half, rounded down.
## Returns [{"enemy", "save", "saved", "amount"}] in hit order (for tests).
func burning_hands(face: int, mode: DiceMode, origin: Vector2, direction: Vector2) -> Array[Dictionary]:
	var id: String = "burning_hands"
	var row: Dictionary = Data.spells[id]
	var length: float = spell_caster.radius_for(id)
	var half_angle: float = cone_half_angle(id)
	var aim: Vector2 = direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var result: Array[Dictionary] = _save_for_half(enemies_in_cone(origin, aim, length, half_angle), id, amount, face)
	var gold: bool = Dice.is_nat20(face)
	var color: Color = natural_20_effect_color if gold else DAMAGE_COLORS.get(row["damage_type"], Color.WHITE)
	var parent: Node = _effects_node(gold)
	if parent != null:
		var cone: FireCone = FireCone.new()
		cone.length = length
		cone.half_angle = half_angle
		cone.rotation = aim.angle()
		cone.duration = cone_seconds
		var alpha: float = 1.0 if gold else player_effect_alpha
		cone.fill_color = Color(color, cone_fill_alpha * alpha)
		cone.edge_color = Color(color, color.a * alpha)
		parent.add_child(cone)
		cone.global_position = origin
	burning_hands_released.emit(origin, aim, gold)
	return result


## Line of Lightning Bolt from params: Vector2(length, width) (SRD 5.2.1: 100 × 5 ft = 750 × 38 px).
static func bolt_size() -> Vector2:
	var params: Dictionary = Data.spells["lightning_bolt"]["params"]
	return Vector2(float(params.get("line_length_px", 0)), float(params.get("line_width_px", 0)))


## Number of directions Lightning Bolt chooses from (T-020, prototype.md §4b: 16).
static func bolt_directions() -> int:
	return maxi(int(Data.spells["lightning_bolt"]["params"].get("directions", 16)), 1)


## Lightning Bolt direction (T-020, prototype.md §4b): of bolt_directions() even directions around the
## hero (the first — right), the one whose line hits the most enemies; a tie — the first of them.
## Vector2.ZERO when no line hits an enemy (no cast, the slot stays).
func bolt_direction(from: Vector2) -> Vector2:
	var size: Vector2 = bolt_size()
	var count: int = bolt_directions()
	var best: Vector2 = Vector2.ZERO
	var best_hits: int = 0
	for i: int in count:
		var direction: Vector2 = Vector2.from_angle(TAU * i / count)
		var hits: int = HeroItems.enemies_on_line_in(get_tree(), from, from + direction * size.x, size.y).size()
		if hits > best_hits:
			best_hits = hits
			best = direction
	return best


## Enemies Lightning Bolt would hit now (bot); empty without a direction.
func bolt_line_targets(from: Vector2) -> Array[Enemy]:
	var direction: Vector2 = bolt_direction(from)
	if direction == Vector2.ZERO:
		return []
	var size: Vector2 = bolt_size()
	return HeroItems.enemies_on_line_in(get_tree(), from, from + direction * size.x, size.y)


## Lightning Bolt (SRD 5.2.1): 8d6 lightning (+ cards and Ruin) rolled once; every enemy touching the
## line from `from` through `through` makes a DEX save against the hero DC — half, rounded down.
## Returns [{"enemy", "save", "saved", "amount"}] in hit order (for tests).
func lightning_bolt(face: int, mode: DiceMode, from: Vector2, through: Vector2) -> Array[Dictionary]:
	var id: String = "lightning_bolt"
	var size: Vector2 = bolt_size()
	var to: Vector2 = HeroItems.line_end(from, through, size.x)
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var result: Array[Dictionary] = _save_for_half(HeroItems.enemies_on_line_in(get_tree(), from, to, size.y), id, amount, face)
	var gold: bool = Dice.is_nat20(face)
	var parent: Node = _effects_node(gold)
	if parent != null:
		var bolt: LightningBoltLine = LightningBoltLine.new()
		bolt.end = to - from
		bolt.width = size.y
		var alpha: float = 1.0 if gold else player_effect_alpha
		var band: Color = natural_20_effect_color if gold else bolt_color
		var core: Color = natural_20_blast_color if gold else bolt_core_color
		bolt.color = Color(band, band.a * alpha)
		bolt.core_color = Color(core, core.a * alpha)
		bolt.duration = bolt_seconds
		parent.add_child(bolt)
		bolt.global_position = from
	lightning_bolt_released.emit(from, to, gold)
	return result


## Every target makes a DEX save against the hero DC (d20 + save_bonus ≥ DC — half, rounded down)
## and takes the damage of `id`. Returns [{"enemy", "save", "saved", "amount"}].
func _save_for_half(targets: Array[Enemy], id: String, amount: int, face: int) -> Array[Dictionary]:
	var dc: int = save_dc()
	var result: Array[Dictionary] = []
	for enemy: Enemy in targets:
		var throw: Dictionary = enemy.save_against("DEX", dc)
		var saved: bool = throw["saved"]
		var dealt: int = damage_after_save(amount, saved)
		result.append({"enemy": enemy, "save": throw["save"], "saved": saved, "amount": dealt})
		enemy.take_damage(dealt, doubles_dice(face), Enemy.HitStyle.NORMAL, id, _look_type(id))
	return result


# --- Spellbook part 2 (T-019, D-041, prototype.md §4b) ----------------------------------------

## Colour family of a spell's look: Chromatic Orb — its element; Ice Knife and Ice Storm — cold;
## others — their damage_type.
func _look_type(id: String) -> String:
	if id == "chromatic_orb":
		return orb_element
	if id == "ice_storm" or id == "ice_knife":
		return "cold"
	return str(Data.spells[id]["damage_type"])


## Sets the element of Chromatic Orb (T-019: from its card). Returns false for an unknown element.
func set_orb_element(element: String) -> bool:
	if not ORB_ELEMENTS.has(element):
		return false
	orb_element = element
	return true


## Damage of Chromatic Orb now: 3d8 with «+1 die» cards; the type bonus (Ruin) goes by the chosen
## element, not by the spells.csv type (fire, lightning: +2; cold, acid: 0).
func orb_damage() -> DamageDice:
	var id: String = "chromatic_orb"
	var dice: DamageDice = spell_caster.damage_for(id)
	var row_bonus: int = spell_caster.type_bonus(str(Data.spells[id]["damage_type"]))
	return dice.modified(0, spell_caster.type_bonus(orb_element) - row_bonus)


## True when a face repeats (SRD Chromatic Orb: the same number on two of the d8s — it leaps).
static func has_double(faces: PackedInt32Array) -> bool:
	for i: int in faces.size():
		for j: int in range(i + 1, faces.size()):
			if faces[i] == faces[j]:
				return true
	return false


## Chance of a double on n dice of `sides` sides: 1 − (sides·(sides−1)·…) / sides^n (3d8 → 34.4%,
## tools/key_choice.py).
static func double_chance(n: int, sides: int) -> float:
	var all_different: float = 1.0
	for i: int in n:
		all_different *= float(maxi(sides - i, 0)) / sides
	return 1.0 - all_different


## Where the orb leaps from a target standing at `at`: the nearest other living enemy by edge
## within leap_px (225). Null when there is none — no leap.
func orb_leap_target(from_enemy: Enemy, at: Vector2) -> Enemy:
	var reach: float = float(Data.spells["chromatic_orb"]["params"].get("leap_px", 0))
	var best: Enemy = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy == from_enemy or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		var distance: float = SpellCaster.edge_distance(at, enemy)
		if distance <= reach and distance < best_distance:
			best = enemy
			best_distance = distance
	return best


## Reach of a mote spell, px (T-020, prototype.md §4b: Chromatic Orb 675 = SRD 90 ft, Ice Knife 450 = 60 ft);
## INF when the spell has no range_px.
static func shot_range(id: String) -> float:
	var params: Dictionary = Data.spells.get(id, {}).get("params", {})
	return float(params["range_px"]) if params.has("range_px") else INF


## Target of a mote spell (Chromatic Orb, Ice Knife): the nearest living enemy by edge within
## shot_range(id); null when there is none (no cast, the slot stays).
func shot_target(id: String, from: Vector2) -> Enemy:
	var target: Enemy = SpellCaster.nearest_enemy(get_tree(), from)
	if target == null or SpellCaster.edge_distance(from, target) > shot_range(id):
		return null
	return target


## Sends a Chromatic Orb / Ice Knife mote from `from` to a target; it follows the target and hits on
## arrival (projectile_speed). leaped — the second flight of the orb (it does not leap again).
func launch_mote(id: String, face: int, mode: DiceMode, from: Vector2, target: Enemy, leaped: bool = false) -> void:
	var gold: bool = Dice.is_nat20(face)
	var node: FireballShot = null
	var parent: Node = _effects_node(gold)
	if parent != null:
		node = FireballShot.new()
		node.radius = mote_radius
		node.color = natural_20_effect_color if gold else Color(DAMAGE_COLORS.get(_look_type(id), Color.WHITE), 1.0)
		parent.add_child(node)
		node.global_position = from
	_motes.append({"spell": id, "face": face, "mode": mode, "pos": from, "target": target, "leaped": leaped,
		"node": node})


func motes_in_flight() -> int:
	return _motes.size()


func _advance_motes(delta: float) -> void:
	var landed: Array[Dictionary] = []
	for mote: Dictionary in _motes:
		var target: Variant = mote["target"]
		if not is_instance_valid(target) or (target as Enemy).is_dead():
			# The target died in flight: the living enemy nearest to the mote; nobody — it is gone.
			target = SpellCaster.nearest_enemy(get_tree(), mote["pos"])
			mote["target"] = target
			if target == null:
				landed.append(mote)
				continue
		var enemy: Enemy = target as Enemy
		var speed: float = float(Data.spells[mote["spell"]]["params"].get("projectile_speed", 0))
		var pos: Vector2 = mote["pos"]
		var step: float = speed * delta
		if speed <= 0.0 or pos.distance_to(enemy.global_position) - enemy.radius <= step:
			mote["pos"] = enemy.global_position
			landed.append(mote)
		else:
			mote["pos"] = pos.move_toward(enemy.global_position, step)
		if is_instance_valid(mote["node"]):
			(mote["node"] as Node2D).global_position = mote["pos"]
	for mote: Dictionary in landed:
		_motes.erase(mote)
		if is_instance_valid(mote["node"]):
			(mote["node"] as Node).queue_free()
		var target: Variant = mote["target"]
		if not active or not is_instance_valid(target) or (target as Enemy).is_dead():
			continue
		if mote["spell"] == "chromatic_orb":
			orb_hit(mote["face"], mote["mode"], target as Enemy, mote["leaped"])
		else:
			ice_knife(mote["face"], mote["mode"], target as Enemy)


## Chromatic Orb hit (SRD 5.2.1, prototype.md §4b): 3d8 of orb_element (+ cards, + Ruin by element)
## rolled die by die (dice ×2 on a crit), × the face multiplier of the cast, no save; the d8s show over
## the target for dice_show_s. A double and not leaped yet — the orb leaps once to orb_leap_target
## (not the same target) and rolls its damage anew there. Returns {"faces", "amount", "leap_target"}.
func orb_hit(face: int, mode: DiceMode, target: Enemy, leaped: bool = false) -> Dictionary:
	var id: String = "chromatic_orb"
	var params: Dictionary = Data.spells[id]["params"]
	var damage: DamageDice = orb_damage()
	var count: int = damage.dice * (2 if doubles_dice(face) else 1)
	var faces: PackedInt32Array = []
	var rolled: int = damage.flat
	for i: int in count:
		var die_face: int = Dice.roll(1, damage.sides)
		faces.append(die_face)
		rolled += die_face
	var amount: int = maxi(roundi(rolled * multiplier(face, mode)), 0)
	var at: Vector2 = target.global_position
	target.take_damage(amount, doubles_dice(face), Enemy.HitStyle.NORMAL, id, orb_element)
	var gold: bool = Dice.is_nat20(face)
	orb_struck.emit(target, faces, amount, gold)
	var color: Color = natural_20_effect_color if gold else DAMAGE_COLORS.get(orb_element, Color.WHITE)
	_ring(at, target.radius * 0.5, target.radius * 2.2, color, false, wave_seconds * 0.6, gold)
	var parent: Node = _effects_node(gold)
	if parent != null:
		var dice_node: OrbDice = OrbDice.new()
		dice_node.faces = faces
		dice_node.duration = float(params.get("dice_show_s", 0.6))
		dice_node.color = Color(color, 1.0)
		parent.add_child(dice_node)
		dice_node.global_position = at + Vector2(0.0, -target.radius - 26.0)
	var next: Enemy = null
	if not leaped and has_double(faces):
		next = orb_leap_target(target, at)
		if next != null:
			orb_leaped.emit(at, next)
			launch_mote(id, face, mode, at, next, true)
	return {"faces": faces, "amount": amount, "leap_target": next}


## Ice Knife (SRD 5.2.1, prototype.md §4b): 1d10 piercing (+ cards) on the target, no save; then a
## burst_dice cold burst of radius_px (56 px — our 7.5 ft) around it: the target and everyone near
## make a DEX save, half. One roll for the burst; crit and the face multiplier apply to both.
## Returns {"hit": amount, "burst": [{"enemy", "save", "saved", "amount"}]}.
func ice_knife(face: int, mode: DiceMode, target: Enemy) -> Dictionary:
	var id: String = "ice_knife"
	var params: Dictionary = Data.spells[id]["params"]
	var center: Vector2 = target.global_position
	var hit: int = roll_damage(spell_caster.damage_for(id), face, mode)
	target.take_damage(hit, doubles_dice(face), Enemy.HitStyle.NORMAL, id, "piercing")
	var burst_type: String = str(params.get("burst_type", "cold"))
	var burst_dice: DamageDice = spell_caster.burst_damage_for(id)
	var burst: int = 0
	if burst_dice != null:
		burst = roll_damage(burst_dice, face, mode)
	var radius: float = spell_caster.radius_for(id)
	var result: Array[Dictionary] = _save_for_half(enemies_in_radius(center, radius), id, burst, face)
	var gold: bool = Dice.is_nat20(face)
	var color: Color = natural_20_effect_color if gold else DAMAGE_COLORS.get(burst_type, Color.WHITE)
	_ring(center, radius * wave_start, radius, Color(color, blast_fill_alpha), true, blast_seconds * 0.7, gold)
	_ring(center, radius * wave_start, radius, color, false, blast_seconds * 0.7, gold)
	ice_knife_released.emit(center, gold)
	return {"hit": hit, "burst": result}


## Centre of a Grease puddle (prototype.md §4b): the mean position of the crowd_size (5) enemies
## nearest to `from` by edge; `from` itself when there is nobody. T-020: between the hero and the
## crowd — never further than max_center_px (100) from `from`.
func grease_center(from: Vector2) -> Vector2:
	var params: Dictionary = Data.spells["grease"]["params"]
	var count: int = int(params.get("crowd_size", 5))
	var near: Array[Enemy] = SpellCaster.nearest_enemies(get_tree(), from, count)
	if near.is_empty():
		return from
	var sum: Vector2 = Vector2.ZERO
	for enemy: Enemy in near:
		sum += enemy.global_position
	var crowd: Vector2 = sum / near.size()
	if params.has("max_center_px"):
		return from + (crowd - from).limit_length(float(params["max_center_px"]))
	return crowd


## Side of the Grease square, px (radius_px column: 150).
static func grease_size() -> float:
	return float(Data.spells["grease"]["radius_px"])


## Enemies a Grease puddle cast now would cover (bot); empty when there is no enemy.
func grease_targets(from: Vector2) -> Array[Enemy]:
	if SpellCaster.nearest_enemy(get_tree(), from) == null:
		return []
	return GreasePool.enemies_on(get_tree(), grease_center(from), grease_size())


## Grease (SRD 5.2.1, prototype.md §4b): a GreasePool of grease_size() at center for duration_s with
## the hero's DC now; enemies already on it save at once (they «enter»). No damage, no cast die.
## Returns the pool (on the effects layer; without it — on this caster, top_level).
func grease(center: Vector2) -> GreasePool:
	var params: Dictionary = Data.spells["grease"]["params"]
	var pool: GreasePool = GreasePool.new()
	pool.size = grease_size()
	pool.duration = float(params.get("duration_s", 0))
	pool.save_every = float(params.get("save_every_s", 1))
	pool.prone_seconds = float(params.get("prone_s", 0))
	pool.prone_speed = float(params.get("prone_speed", 1))
	pool.dc = save_dc()
	var parent: Node = effects if effects != null else self
	if parent == self:
		pool.top_level = true
	parent.add_child(pool)
	pool.global_position = center
	pool.advance(0.0)
	grease_created.emit(pool)
	return pool


# --- Spellbook part 3: button 2 (T-021, D-041, prototype.md §4b) -----------------------------

## Centre of a Web (prototype.md §4b): the mean position of the crowd_size (5) enemies nearest to `from`
## by edge; `from` itself when there is nobody.
func web_center(from: Vector2) -> Vector2:
	var count: int = int(Data.spells["web"]["params"].get("crowd_size", 5))
	var near: Array[Enemy] = SpellCaster.nearest_enemies(get_tree(), from, count)
	if near.is_empty():
		return from
	var sum: Vector2 = Vector2.ZERO
	for enemy: Enemy in near:
		sum += enemy.global_position
	return sum / near.size()


## Side of the Web square, px (radius_px column: 150).
static func web_size() -> float:
	return float(Data.spells["web"]["radius_px"])


## Enemies a Web cast now would cover (bot); empty when there is no enemy.
func web_targets(from: Vector2) -> Array[Enemy]:
	if SpellCaster.nearest_enemy(get_tree(), from) == null:
		return []
	return GreasePool.enemies_on(get_tree(), web_center(from), web_size())


## Web (SRD 5.2.1, prototype.md §4b): a WebPool of web_size() at center for duration_s with the hero's
## DC now; enemies already in it save at once. No damage, no cast die. Returns the web (on the effects
## layer; without it — on this caster, top_level).
func web(center: Vector2) -> WebPool:
	var params: Dictionary = Data.spells["web"]["params"]
	var pool: WebPool = WebPool.new()
	pool.size = web_size()
	pool.duration = float(params.get("duration_s", 0))
	pool.save_every = float(params.get("save_every_s", 1))
	pool.burn_seconds = float(params.get("burn_s", 1))
	pool.burn_dice = DamageDice.parse(str(params.get("burn_dice", "2d4")))
	pool.dc = save_dc()
	pool.save_made.connect(_on_web_save)
	var parent: Node = effects if effects != null else self
	if parent == self:
		pool.top_level = true
	parent.add_child(pool)
	pool.global_position = center
	pool.advance(0.0)
	web_created.emit(pool)
	return pool


## Reach of Hold Person by edge, px (prototype.md §4b: 400).
static func hold_range() -> float:
	return float(Data.spells["hold_person"]["params"].get("range_px", 0))


## Hold Person target (prototype.md §4b): the nearest living humanoid by edge within hold_range() that
## is not Paralyzed yet; null when there is none.
func hold_target(from: Vector2) -> Enemy:
	var best: Enemy = null
	var best_distance: float = INF
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		if not enemy.is_humanoid() or enemy.is_paralyzed():
			continue
		var distance: float = SpellCaster.edge_distance(from, enemy)
		if distance <= hold_range() and distance < best_distance:
			best = enemy
			best_distance = distance
	return best


## Hold Person (SRD 5.2.1, prototype.md §4b): a WIS save against the hero DC; a failure — Paralyzed for
## paralyzed_s with a repeat save every resave_every_s. No damage, no cast die. Returns {"save", "saved"}.
func hold_person(target: Enemy) -> Dictionary:
	if target == null:
		return {}
	var params: Dictionary = Data.spells["hold_person"]["params"]
	var dc: int = save_dc()
	var throw: Dictionary = target.save_against("WIS", dc)
	if not throw["saved"]:
		target.apply_paralyzed(float(params.get("paralyzed_s", 0)), dc, float(params.get("resave_every_s", 0)))
		show_word(target, "UI_STATUS_PARALYZED")
	_ring(target.global_position, target.radius * 0.6, target.radius * 2.2, hold_color, false, wave_seconds)
	hold_cast.emit(target, throw["saved"])
	return throw


## A status word (translation key) over an enemy on the effects layer (T-021). Returns it (null without
## the effects layer or the enemy).
func show_word(enemy: Enemy, key: String) -> StatusWord:
	if effects == null or enemy == null or not is_instance_valid(enemy):
		return null
	var word: StatusWord = StatusWord.new()
	word.key = key
	effects.add_child(word)
	word.global_position = enemy.global_position + Vector2(0.0, -enemy.radius - word_height)
	return word


## Hold Person pressed without a target: «immune» over the nearest enemy, unless the only humanoids in
## reach are Paralyzed already (then there is nothing to say).
func _show_immune(enemy: Enemy) -> void:
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var other: Enemy = node as Enemy
		if other != null and not other.is_dead() and other.is_humanoid() \
				and SpellCaster.edge_distance(hero.global_position, other) <= hold_range():
			return
	if enemy != null:
		show_word(enemy, "UI_STATUS_IMMUNE")
	hold_immune.emit(enemy)


func _on_web_save(enemy: Enemy, saved: bool) -> void:
	if not saved:
		show_word(enemy, "UI_STATUS_RESTRAINED")


## Ice Storm (SRD 5.2.1, prototype.md §4b): 2d10 bludgeoning (+ cards) + cold_dice cold rolled once,
## every enemy touching the circle makes a DEX save — half. The ground stays ground_s and slows
## everyone on it by ground_slow (refreshed every tick for ground_slow_refresh).
## Returns [{"enemy", "save", "saved", "amount"}].
func ice_storm(face: int, mode: DiceMode, center: Vector2) -> Array[Dictionary]:
	var id: String = "ice_storm"
	var params: Dictionary = Data.spells[id]["params"]
	var radius: float = spell_caster.radius_for(id)
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var cold: DamageDice = DamageDice.parse(str(params.get("cold_dice", "")))
	if cold != null:
		amount += roll_damage(cold.modified(0, spell_caster.type_bonus("cold")), face, mode)
	var result: Array[Dictionary] = _save_for_half(enemies_in_radius(center, radius), id, amount, face)
	var seconds: float = float(params.get("ground_s", 0))
	_grounds.append({"center": center, "radius": radius, "left": seconds,
		"slow": float(params.get("ground_slow", 0))})
	_advance_grounds(0.0)
	var gold: bool = Dice.is_nat20(face)
	var parent: Node = _effects_node(gold)
	if parent != null:
		var ground: IceStormGround = IceStormGround.new()
		ground.radius = radius
		ground.duration = seconds
		if gold:
			ground.ground_color = Color(natural_20_effect_color, 0.3)
		parent.add_child(ground)
		ground.global_position = center
	_blast_rings(center, radius, natural_20_effect_color if gold else DAMAGE_COLORS["cold"], gold)
	blast_released.emit(id, center, radius, gold)
	return result


## Ice Storm grounds on the field now (tests).
func grounds_now() -> int:
	return _grounds.size()


func _advance_grounds(delta: float) -> void:
	var gone: Array[Dictionary] = []
	for ground: Dictionary in _grounds:
		ground["left"] = float(ground["left"]) - delta
		if float(ground["left"]) <= 0.0:
			gone.append(ground)
			continue
		for enemy: Enemy in enemies_in_radius(ground["center"], ground["radius"]):
			enemy.apply_slow(ground["slow"], ground_slow_refresh)
	for ground: Dictionary in gone:
		_grounds.erase(ground)


## Vitriolic Sphere (SRD 5.2.1, our translation D-041: 8d4 + 4d4): 8d4 acid (+ cards) rolled once,
## every enemy touching the circle makes a DEX save — half; who failed takes later_dice acid later_s
## after (rolled now with the cast: crit and the face multiplier apply). Returns
## [{"enemy", "save", "saved", "amount", "later"}] — later: the second hit waiting for it (0 — none).
func vitriolic_sphere(face: int, mode: DiceMode, center: Vector2) -> Array[Dictionary]:
	var id: String = "vitriolic_sphere"
	var params: Dictionary = Data.spells[id]["params"]
	var radius: float = spell_caster.radius_for(id)
	var amount: int = roll_damage(spell_caster.damage_for(id), face, mode)
	var later_dice: DamageDice = DamageDice.parse(str(params.get("later_dice", "")))
	var later: int = 0
	if later_dice != null:
		later = roll_damage(later_dice.modified(0, spell_caster.type_bonus("acid")), face, mode)
	var result: Array[Dictionary] = _save_for_half(enemies_in_radius(center, radius), id, amount, face)
	var failed: Array = []
	for hit: Dictionary in result:
		var waits: bool = later > 0 and not hit["saved"] and not (hit["enemy"] as Enemy).is_dead()
		hit["later"] = later if waits else 0
		if waits:
			failed.append(hit["enemy"])
	var gold: bool = Dice.is_nat20(face)
	if not failed.is_empty():
		_later_hits.append({"enemies": failed, "amount": later, "crit": doubles_dice(face),
			"left": float(params.get("later_s", 0)), "center": center, "radius": radius, "gold": gold})
	_blast_rings(center, radius, natural_20_effect_color if gold else DAMAGE_COLORS["acid"], gold)
	blast_released.emit(id, center, radius, gold)
	return result


## Second hits of Vitriolic Sphere waiting now (tests).
func later_hits_waiting() -> int:
	return _later_hits.size()


func _advance_later_hits(delta: float) -> void:
	var done: Array[Dictionary] = []
	for later: Dictionary in _later_hits:
		later["left"] = float(later["left"]) - delta
		if float(later["left"]) > Enemy.TIME_EPSILON:
			continue
		done.append(later)
		for target: Variant in later["enemies"]:
			if is_instance_valid(target) and not (target as Enemy).is_dead():
				(target as Enemy).take_damage(later["amount"], later["crit"], Enemy.HitStyle.NORMAL, "vitriolic_sphere")
		var gold: bool = later["gold"]
		var color: Color = natural_20_effect_color if gold else DAMAGE_COLORS["acid"]
		_ring(later["center"], float(later["radius"]) * 0.6, later["radius"], color, false, wave_seconds, gold)
	for later: Dictionary in done:
		_later_hits.erase(later)


## Blast look of an area spell (as Fireball's): a filled circle and its ring; a natural 20 — gold and
## a bigger outer ring.
func _blast_rings(center: Vector2, radius: float, color: Color, gold: bool) -> void:
	var grow: float = blast_grow_seconds
	var hold: float = blast_grow_seconds + blast_whole_seconds
	_ring(center, radius * wave_start, radius, Color(color, blast_fill_alpha), true, blast_seconds, gold, grow, hold)
	_ring(center, radius * wave_start, radius, color, false, blast_seconds, gold, grow, hold)
	if gold:
		_ring(center, radius, radius * natural_20_blast_scale, natural_20_blast_color, false, blast_seconds * 1.3, true)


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
	if AREA_SPELLS.has(id):
		var target: Enemy = area_target(id, hero.global_position)
		_pending["point"] = target.global_position if target != null else hero.global_position
	elif id == "lightning_bolt":
		var direction: Vector2 = bolt_direction(hero.global_position)
		_pending["point"] = hero.global_position + (direction if direction != Vector2.ZERO else Vector2.RIGHT)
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
