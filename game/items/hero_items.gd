class_name HeroItems
extends Node2D
## Magic items of the hero (T-016, D-039, prototype.md §4a): items from the ogre chest, their
## charges and button 4 (action use_item). Numbers come from data/items.csv.
## Wand of Lightning Bolts: 1 charge = Lightning Bolt, a line line_length × line_width px from the
## hero through the nearest enemy by edge (in reach of the line); 8d6 lightning rolled once, every
## enemy whose circle touches the line makes a DEX save against the item DC (15) — half, rounded
## down. Using an item is not a cast (D-028, D-034): no cast die, no Fate crit, no Ruin +2.
## A pause of cooldown_s (1 s) between presses. No enemy in reach — nothing is spent.
## Charges: at most charges_max (7); regain «1d6@dm_roll» — +1d6 on every DM Roll.
## The last charge spent: a d20 in plain sight over the hero (CastDie) — the break face (1): the
## wand crumbles to ash (sound); a natural 20: golden world (D-033) and +1d6+1 charges;
## otherwise nothing (the wand waits for the next DM Roll).
## Staff of Power (T-017): while held, all damage the hero takes is ×damage_taken (0.84), rounded
## down, at least 1 (damage_after_staff). Hold 4 for hold_s (1 s) — Retributive Strike: a ring
## fills around the hero while held (released early — nothing); then the staff breaks (gone, the
## passive with it) and a d20 rolls in plain sight; on its face: retribution_per_charge × charges
## to every enemy touching a circle of area_px (225) around the hero, DEX save vs dc (17) — half,
## rounded down; faces self_damage_faces (1–10) — the hero takes self_damage (10, not reduced:
## the staff is gone); a natural 20 — damage ×2 and the golden world (D-033). Not a cast either.
## The staff never regains charges (regain «none»).

## The held items or their charges changed (HUD).
signal items_changed
## A Lightning Bolt went off: line ends and the number of enemies it hit.
signal bolt_fired(from: Vector2, to: Vector2, hits: int)
## The last-charge d20 started rolling (the dice sound).
signal last_charge_roll_started(id: String)
## The last-charge d20 shows its face.
signal last_charge_rolled(id: String, face: int)
## An item crumbled to ash on its last charge (sound).
signal item_crumbled(id: String, at: Vector2)
## Natural 20 on the last-charge d20: the main scene makes the golden world (D-033).
signal natural_20
## Charges came back (DM Roll or a natural 20): item, charges added.
signal charges_regained(id: String, added: int)
## A press of 4 did nothing (HUD blink).
signal use_failed(reason: Result)
## Holding 4 with the staff started / was released early (T-017).
signal hold_started
signal hold_cancelled
## The hold is complete: the staff broke, its d20 starts rolling (T-017).
signal staff_broken(charges: int)
## Retributive Strike went off on the d20 face: per-enemy damage (before saves), enemies hit,
## the hero's own damage (0 when none), the centre and the radius (T-017).
signal retribution(face: int, amount: int, hits: int, self_damage: int, center: Vector2, radius: float)

## NO_TARGET — no enemy in reach of the line: nothing spent.
enum Result { USED, INACTIVE, NO_ITEM, NO_CHARGE, COOLDOWN, NO_TARGET, BUSY }

const WAND: String = "wand_of_lightning_bolts"
const STAFF: String = "staff_of_power"
const USE_ACTION: StringName = &"use_item"
## Damage source of the wand for the bot stats (T-016, DamageStats).
const WAND_SOURCE: String = "item_wand"
## Damage source of the staff's Retributive Strike (T-017, DamageStats).
const STAFF_SOURCE: String = "item_staff"
## Regain rule in items.csv: «NdM@dm_roll» — dice added on every DM Roll.
const REGAIN_ON_DM_ROLL: String = "@dm_roll"

## Rolling time of the last-charge d20, s (looks, as the cast die ~0.3 s).
@export var last_roll_seconds: float = 0.4
## Where the item d20 hangs over the hero (beside the cast die), px.
@export var die_offset: Vector2 = Vector2(90.0, -100.0)
## Lightning Bolt look: band and core colours, fade time (looks).
@export var bolt_color: Color = Color(0.6, 0.8, 1.0, 0.45)
@export var bolt_core_color: Color = Color(1.0, 1.0, 0.85, 0.95)
@export var bolt_seconds: float = 0.3
## The hero's effects are more transparent than enemy warnings (T-015, as ManualCaster).
@export var player_effect_alpha: float = 0.7
@export var natural_20_effect_color: Color = Color(1.0, 0.8, 0.15, 0.95)
## Hold ring of the staff (T-017, looks): gap from the hero's edge, width, colours.
@export var hold_ring_gap: float = 14.0
@export var hold_ring_width: float = 6.0
@export var hold_ring_back_color: Color = Color(1.0, 1.0, 1.0, 0.18)
@export var hold_ring_color: Color = Color(0.72, 0.45, 1.0, 0.95)
## Retributive Strike blast (T-017, looks): colour, fill alpha, grow / whole / total seconds.
@export var retribution_color: Color = Color(0.72, 0.45, 1.0, 0.9)
@export var retribution_fill_alpha: float = 0.3
@export var retribution_grow_seconds: float = 0.12
@export var retribution_whole_seconds: float = 0.3
@export var retribution_seconds: float = 0.7

var hero: Player = null
## Node for world effects (bolt, ash). Without it nothing is drawn (tests).
var effects: Node = null
## Layer over the grey world for the natural 20 die (T-011); without it — effects.
var gold_effects: Node = null
## False — no use (hero died, run won).
var active: bool = true

## Held items in the order they came: id → charges now.
var _charges: Dictionary[String, int] = {}
var _cooldown_left: float = 0.0
## Last-charge roll in progress: {"id", "face", "left"}; empty when none.
var _last_roll: Dictionary = {}
var _die: CastDie = null
## Seconds left of the staff hold; below 0 — no hold (T-017).
var _hold_left: float = -1.0
## The hold follows the key 4 (a bot hold does not: it has no key to release).
var _hold_by_input: bool = false


func _ready() -> void:
	_die = CastDie.new()
	_die.position = die_offset
	add_child(_die)


func _physics_process(delta: float) -> void:
	# The release can come while the game is paused (no input then): check the key itself.
	if _hold_by_input and is_holding() and not Input.is_action_pressed(USE_ACTION):
		cancel_hold()
	advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(USE_ACTION):
		get_viewport().set_input_as_handled()
		press_use(true)
	elif event.is_action_released(USE_ACTION):
		get_viewport().set_input_as_handled()
		cancel_hold()


func _draw() -> void:
	if not is_holding() or hero == null:
		return
	var radius: float = hero.radius + hold_ring_gap
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 48, hold_ring_back_color, hold_ring_width, true)
	var progress: float = hold_progress()
	if progress > 0.0:
		draw_arc(Vector2.ZERO, radius, -PI / 2.0, -PI / 2.0 + TAU * progress, 48, hold_ring_color,
			hold_ring_width, true)


func setup(owner_hero: Player) -> void:
	hero = owner_hero


## Moves the item die to the layer over the grey world (as ManualCaster.set_gold_layer).
func set_gold_layer(layer_node: Node2D) -> void:
	gold_effects = layer_node
	_die.reparent(layer_node, false)
	_die.anchor = self
	_die.anchor_offset = die_offset
	_die.follow_anchor()


func die() -> CastDie:
	return _die


# --- Data -------------------------------------------------------------------------------------

static func row(id: String) -> Dictionary:
	return Data.items.get(id, {})


static func params(id: String) -> Dictionary:
	return row(id).get("params", {})


static func max_charges(id: String) -> int:
	return int(row(id).get("charges_max", "0"))


## Charges of a half-identified item (prototype.md §4a: half, rounded up): 7 → 4, 20 → 10.
static func half_charges(maximum: int) -> int:
	return ceili(maximum / 2.0)


## Line of the wand from area_px «750x38»: Vector2(length, width).
static func line_size(id: String = WAND) -> Vector2:
	var parts: PackedStringArray = str(row(id).get("area_px", "")).split("x")
	if parts.size() != 2:
		return Vector2.ZERO
	return Vector2(parts[0].to_float(), parts[1].to_float())


static func save_dc(id: String) -> int:
	return int(row(id).get("dc", "0"))


## Damage taken while the staff is held, percent of the hit (damage_taken 0.84 → 84).
static func staff_damage_percent() -> int:
	return roundi(float(params(STAFF).get("damage_taken", 1.0)) * 100.0)


## The staff passive as text percent: 16 (HUD «−16%»).
static func staff_reduction_percent() -> int:
	return 100 - staff_damage_percent()


## A hit on the hero under the staff (prototype.md §4a): ×0.84, rounded down, at least 1.
## Integer percent: no float error on exact products (25 × 84 / 100 = 21).
static func reduced_damage(amount: int) -> int:
	if amount <= 0:
		return 0
	return maxi(floori(amount * staff_damage_percent() / 100.0), 1)


## Damage the hero really takes from a hit: reduced while the staff is held.
func damage_after_staff(amount: int) -> int:
	return reduced_damage(amount) if has_item(STAFF) else amount


static func hold_seconds() -> float:
	return float(params(STAFF).get("hold_s", 1.0))


static func retribution_radius() -> float:
	return float(row(STAFF).get("area_px", "0"))


## Damage of Retributive Strike before saves: retribution_per_charge × charges, ×2 on a natural 20.
static func retribution_damage(charges_left: int, face: int) -> int:
	var amount: int = int(params(STAFF).get("retribution_per_charge", 0)) * charges_left
	return amount * 2 if Dice.is_nat20(face) else amount


## Hero's own damage on a d20 face: self_damage on self_damage_faces («1-10»), otherwise 0.
static func retribution_self_damage(face: int) -> int:
	var faces: PackedStringArray = str(params(STAFF).get("self_damage_faces", "")).split("-")
	if faces.size() != 2:
		return 0
	if face >= faces[0].to_int() and face <= faces[1].to_int():
		return int(params(STAFF).get("self_damage", 0))
	return 0


## Damage dice of the item from damage_dice (wand: 8d6). Nothing from the hero is added (D-039).
static func damage_dice(id: String = WAND) -> DamageDice:
	return DamageDice.parse(str(row(id).get("damage_dice", "")))


# --- Held items -------------------------------------------------------------------------------

## Gives an item: full charges, or half (rounded up) for a partly identified one. A second copy
## of a held item only refills it. Returns its charges.
func add_item(id: String, half: bool = false) -> int:
	if row(id).is_empty():
		push_error("HeroItems: unknown item '%s'" % id)
		return 0
	var maximum: int = max_charges(id)
	_charges[id] = half_charges(maximum) if half else maximum
	items_changed.emit()
	return _charges[id]


func remove_item(id: String) -> void:
	if _charges.erase(id):
		items_changed.emit()


func has_item(id: String) -> bool:
	return _charges.has(id)


func held() -> PackedStringArray:
	return PackedStringArray(_charges.keys())


func is_empty() -> bool:
	return _charges.is_empty()


func charges(id: String) -> int:
	return _charges.get(id, 0)


## Sets the charges of a held item within 0..charges_max (tests, debug).
func set_charges(id: String, value: int) -> void:
	if has_item(id):
		_charges[id] = clampi(value, 0, max_charges(id))
		items_changed.emit()


## Adds charges, never above charges_max. Returns how many were really added.
func add_charges(id: String, amount: int) -> int:
	if not has_item(id) or amount <= 0:
		return 0
	var before: int = _charges[id]
	_charges[id] = mini(before + amount, max_charges(id))
	var added: int = _charges[id] - before
	if added > 0:
		items_changed.emit()
	return added


## DM Roll (prototype.md §4a): every held item with regain «NdM@dm_roll» gets NdM charges
## (at most charges_max). Returns {id: charges added}.
func regain_on_dm_roll() -> Dictionary:
	var result: Dictionary = {}
	for id: String in held():
		var regain: String = str(row(id).get("regain", ""))
		if not regain.ends_with(REGAIN_ON_DM_ROLL):
			continue
		var dice: DamageDice = DamageDice.parse(regain.trim_suffix(REGAIN_ON_DM_ROLL))
		if dice == null:
			continue
		var added: int = add_charges(id, dice.roll())
		result[id] = added
		charges_regained.emit(id, added)
	return result


func cooldown_left() -> float:
	return _cooldown_left


func is_rolling() -> bool:
	return not _last_roll.is_empty()


# --- Use --------------------------------------------------------------------------------------

## A press of 4 (T-017): with the staff — starts the hold; with the wand — fires it (both held:
## the press fires the wand and the hold goes on). Without items — the HUD blink.
func press_use(from_input: bool = false) -> void:
	if has_item(STAFF):
		begin_hold(from_input)
	if has_item(WAND) or not has_item(STAFF):
		try_use()


## Button 4 with the wand: fires it. Returns what happened.
func try_use() -> Result:
	var reason: Result = _use_wand() if has_item(WAND) else Result.NO_ITEM
	if reason != Result.USED:
		use_failed.emit(reason)
	return reason


func _use_wand() -> Result:
	if not active or hero == null or hero.is_dead():
		return Result.INACTIVE
	if is_rolling():
		return Result.BUSY
	if charges(WAND) < 1:
		return Result.NO_CHARGE
	if _cooldown_left > 0.0:
		return Result.COOLDOWN
	var target: Enemy = wand_target(hero.global_position)
	if target == null:
		return Result.NO_TARGET
	_charges[WAND] -= 1
	_cooldown_left = float(params(WAND).get("cooldown_s", 0.0))
	lightning_bolt(hero.global_position, target.global_position)
	items_changed.emit()
	if _charges[WAND] == 0:
		start_last_roll(WAND)
	return Result.USED


## Wand target: the nearest living enemy by edge whose edge is within the line length; null if none.
func wand_target(from: Vector2) -> Enemy:
	var target: Enemy = SpellCaster.nearest_enemy(get_tree(), from)
	if target == null or SpellCaster.edge_distance(from, target) > line_size().x:
		return null
	return target


## End of the line from `from` through `through`, line_length long.
static func line_end(from: Vector2, through: Vector2, length: float) -> Vector2:
	var direction: Vector2 = through - from
	if direction.is_zero_approx():
		direction = Vector2.RIGHT
	return from + direction.normalized() * length


## True when a circle touches a line of `width` from a to b (distance to the segment ≤ half width + r).
static func line_touches_circle(a: Vector2, b: Vector2, width: float, center: Vector2, radius: float) -> bool:
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(center, a, b)
	return closest.distance_to(center) <= width / 2.0 + radius


## Living enemies whose circle touches the line from a to b of `width`.
func enemies_on_line(a: Vector2, b: Vector2, width: float) -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		var enemy: Enemy = node as Enemy
		if enemy == null or enemy.is_dead() or not enemy.is_inside_tree():
			continue
		if line_touches_circle(a, b, width, enemy.global_position, enemy.radius):
			result.append(enemy)
	return result


## Enemies the wand would hit now (bot: press 4 at 3+); empty without a target.
func wand_line_targets(from: Vector2) -> Array[Enemy]:
	var target: Enemy = wand_target(from)
	if target == null:
		return []
	var size: Vector2 = line_size()
	return enemies_on_line(from, line_end(from, target.global_position, size.x), size.y)


## Lightning Bolt (SRD 5.2.1, prototype.md §4a): damage_dice rolled once, no cast die and nothing
## from the subclass; every enemy on the line saves (d20 + save_bonus ≥ dc — half, rounded down).
## Returns [{"enemy", "save", "saved", "amount"}] in hit order (for tests).
func lightning_bolt(from: Vector2, through: Vector2) -> Array[Dictionary]:
	var size: Vector2 = line_size()
	var to: Vector2 = line_end(from, through, size.x)
	var amount: int = damage_dice().roll(false)
	var dc: int = save_dc(WAND)
	var result: Array[Dictionary] = []
	for enemy: Enemy in enemies_on_line(from, to, size.y):
		var save: int = Dice.d20() + enemy.save_bonus
		var saved: bool = save >= dc
		var dealt: int = ManualCaster.damage_after_save(amount, saved)
		result.append({"enemy": enemy, "save": save, "saved": saved, "amount": dealt})
		enemy.take_damage(dealt, false, Enemy.HitStyle.NORMAL, WAND_SOURCE)
	_spawn_bolt(from, to, size.y)
	bolt_fired.emit(from, to, result.size())
	return result


# --- Last charge ------------------------------------------------------------------------------

## The last charge is spent: a d20 rolls over the hero for last_roll_seconds.
func start_last_roll(id: String) -> void:
	_last_roll = {"id": id, "face": Dice.d20(), "left": last_roll_seconds}
	_die.start()
	last_charge_roll_started.emit(id)


## Ticks the pause between presses, the staff hold and the item die.
func advance(delta: float) -> void:
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	if not _last_roll.is_empty():
		_last_roll["left"] = float(_last_roll["left"]) - delta
		if float(_last_roll["left"]) <= 0.0:
			finish_last_roll()
	advance_hold(delta)  # after the die: a die the hold starts now rolls from the next tick


## Reveals the last-charge face now and applies it.
func finish_last_roll() -> void:
	if _last_roll.is_empty():
		return
	var roll: Dictionary = _last_roll
	_last_roll = {}
	if roll.has("retribution"):
		resolve_retribution(roll["face"], roll["retribution"])
	else:
		resolve_last_charge(roll["id"], roll["face"])


## Applies a last-charge face (prototype.md §4a): break face (1) — the item crumbles;
## natural 20 — golden world and last_charge_regain_nat20 (1d6+1) charges; else nothing.
## Returns the charges added (0 when none; -1 when the item crumbled).
func resolve_last_charge(id: String, face: int) -> int:
	var break_face: int = int(params(id).get("last_charge_break_face", 0))
	_die.reveal(face, Dice.is_nat20(face), false)
	last_charge_rolled.emit(id, face)
	if face == break_face:
		var at: Vector2 = hero.global_position if hero != null else global_position
		remove_item(id)
		_spawn_ash(at)
		item_crumbled.emit(id, at)
		return -1
	if Dice.is_nat20(face):
		natural_20.emit()
		var dice: DamageDice = DamageDice.parse(str(params(id).get("last_charge_regain_nat20", "")))
		var added: int = add_charges(id, dice.roll()) if dice != null else 0
		charges_regained.emit(id, added)
		return added
	return 0


# --- Staff of Power: Retributive Strike (T-017) -----------------------------------------------

## Starts holding 4 with the staff. from_input — the hold ends when the key is up (a bot hold
## does not). Returns USED when the hold started (or goes on).
func begin_hold(from_input: bool = false) -> Result:
	if not active or hero == null or hero.is_dead():
		return Result.INACTIVE
	if not has_item(STAFF):
		return Result.NO_ITEM
	if is_rolling():
		return Result.BUSY
	if is_holding():
		return Result.USED
	_hold_left = hold_seconds()
	_hold_by_input = from_input
	queue_redraw()
	hold_started.emit()
	return Result.USED


## Released before the hold is full: nothing happens.
func cancel_hold() -> void:
	if not is_holding():
		return
	_hold_left = -1.0
	_hold_by_input = false
	queue_redraw()
	hold_cancelled.emit()


func is_holding() -> bool:
	return _hold_left >= 0.0


## How full the hold ring is, 0..1 (0 when no hold).
func hold_progress() -> float:
	if not is_holding():
		return 0.0
	var total: float = hold_seconds()
	return 1.0 if total <= 0.0 else clampf(1.0 - _hold_left / total, 0.0, 1.0)


func advance_hold(delta: float) -> void:
	if not is_holding():
		return
	if not has_item(STAFF) or not active:
		cancel_hold()
		return
	_hold_left = maxf(_hold_left - delta, 0.0)
	queue_redraw()
	if _hold_left <= 0.0 and not is_rolling():  # a wand last-charge die first
		_hold_left = -1.0
		_hold_by_input = false
		break_staff()


## The hold is full: the staff breaks (gone with its passive) and its d20 starts rolling; the
## strike goes off when the die shows its face (finish_last_roll). Returns the charges it had.
func break_staff() -> int:
	var charges_left: int = charges(STAFF)
	remove_item(STAFF)
	_last_roll = {"id": STAFF, "face": Dice.d20(), "left": last_roll_seconds, "retribution": charges_left}
	_die.start()
	staff_broken.emit(charges_left)
	last_charge_roll_started.emit(STAFF)
	return charges_left


## Retributive Strike on a d20 face (prototype.md §4a), around the hero: every enemy touching the
## circle saves (d20 + save_bonus ≥ dc — half, rounded down); faces 1–10 hurt the hero by 10;
## a natural 20 doubles the damage and makes the golden world. No cast die, no subclass.
## Returns {"face", "amount", "self_damage", "hits": [{"enemy", "save", "saved", "amount"}]}.
func resolve_retribution(face: int, charges_left: int) -> Dictionary:
	var gold: bool = Dice.is_nat20(face)
	var center: Vector2 = hero.global_position if hero != null else global_position
	var radius: float = retribution_radius()
	var amount: int = retribution_damage(charges_left, face)
	var dc: int = save_dc(STAFF)
	_die.reveal(face, gold, false)
	if gold:
		natural_20.emit()
	var hits: Array[Dictionary] = []
	for enemy: Enemy in Enemy.in_radius(get_tree(), center, radius):
		var save: int = Dice.d20() + enemy.save_bonus
		var saved: bool = save >= dc
		var dealt: int = ManualCaster.damage_after_save(amount, saved)
		hits.append({"enemy": enemy, "save": save, "saved": saved, "amount": dealt})
		enemy.take_damage(dealt, false, Enemy.HitStyle.NORMAL, STAFF_SOURCE)
	var self_damage: int = retribution_self_damage(face)
	if self_damage > 0 and hero != null:
		hero.take_damage(self_damage)
	_spawn_blast(center, radius, gold)
	retribution.emit(face, amount, hits.size(), self_damage, center, radius)
	return {"face": face, "amount": amount, "self_damage": self_damage, "hits": hits}


# --- Effects ----------------------------------------------------------------------------------

func _spawn_bolt(from: Vector2, to: Vector2, width: float) -> void:
	if effects == null:
		return
	var bolt: LightningBoltLine = LightningBoltLine.new()
	bolt.end = to - from
	bolt.width = width
	bolt.color = Color(bolt_color, bolt_color.a * player_effect_alpha)
	bolt.core_color = Color(bolt_core_color, bolt_core_color.a * player_effect_alpha)
	bolt.duration = bolt_seconds
	effects.add_child(bolt)
	bolt.global_position = from


func _spawn_ash(at: Vector2) -> void:
	if effects == null:
		return
	var ash: ItemAsh = ItemAsh.new()
	effects.add_child(ash)
	ash.global_position = at


## Retributive Strike blast: a filled circle and a ring, as Fireball (T-015: whole for a moment).
## A natural 20 — gold, on the layer over the grey world.
func _spawn_blast(center: Vector2, radius: float, gold: bool) -> void:
	var parent: Node = gold_effects if gold and gold_effects != null else effects
	if parent == null:
		return
	var color: Color = natural_20_effect_color if gold else retribution_color
	var alpha: float = 1.0 if gold else player_effect_alpha
	var fill: Color = Color(color, retribution_fill_alpha * alpha)
	var edge: Color = Color(color, color.a * alpha)
	for filled: bool in [true, false]:
		var ring: FadeRing = FadeRing.new()
		ring.radius_from = hero.radius if hero != null else 0.0
		ring.radius_to = radius
		ring.color = fill if filled else edge
		ring.filled = filled
		ring.grow_seconds = retribution_grow_seconds
		ring.fade_from = retribution_grow_seconds + retribution_whole_seconds
		ring.duration = retribution_seconds
		parent.add_child(ring)
		ring.global_position = center
