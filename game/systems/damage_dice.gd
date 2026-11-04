class_name DamageDice
extends RefCounted
## Damage of a spell from the damage_dice column (templates.md «Заклинание», T-004):
## "1d10", "2d8", "3x1d4+1" (3 projectiles of 1d4+1 each), "3x2d6".
## Rolls go through the Dice autoload (conventions.md §4).

## Number of projectiles (the part before "x"; 1 when absent).
var count: int = 1
## Dice per projectile: 1d4+1 → dice 1, sides 4, flat 1.
var dice: int = 0
var sides: int = 0
var flat: int = 0


## Parses damage_dice. Returns null and reports an error for text it cannot read.
static func parse(text: String) -> DamageDice:
	var regex: RegEx = RegEx.create_from_string("^(?:(\\d+)x)?(\\d+)d(\\d+)(?:([+-])(\\d+))?$")
	var found: RegExMatch = regex.search(text.strip_edges())
	if found == null or found.get_string(2).to_int() < 1 or found.get_string(3).to_int() < 1:
		push_error("DamageDice: cannot parse '%s'" % text)
		return null
	var result: DamageDice = DamageDice.new()
	if not found.get_string(1).is_empty():
		result.count = found.get_string(1).to_int()
	result.dice = found.get_string(2).to_int()
	result.sides = found.get_string(3).to_int()
	if not found.get_string(5).is_empty():
		result.flat = found.get_string(5).to_int() * (-1 if found.get_string(4) == "-" else 1)
	if result.count < 1:
		push_error("DamageDice: cannot parse '%s'" % text)
		return null
	return result


## Damage of one projectile. A critical hit doubles the dice, not the flat bonus (D-028).
func roll(is_crit: bool = false) -> int:
	return Dice.roll(dice * 2 if is_crit else dice, sides, flat)


## One hit of an auto attack (D-028): it always hits; when can_crit, a d20 is rolled
## and a natural 20 doubles the dice. Magic Missile passes can_crit = false (prototype.md §4).
## Returns {"amount": int, "is_crit": bool}.
func roll_hit(can_crit: bool) -> Dictionary:
	var is_crit: bool = can_crit and Dice.is_nat20(Dice.d20())
	return {"amount": roll(is_crit), "is_crit": is_crit}


## Expected damage of one projectile without crits: 1d4+1 → 3.5.
func average() -> float:
	return Dice.average(dice, sides, flat)


## Smallest damage of one projectile: 1d4+1 → 2.
func minimum() -> int:
	return dice + flat


## Largest damage of one projectile without crits: 1d4+1 → 5.
func maximum() -> int:
	return dice * sides + flat


## Expected damage of the whole cast without crits: 3x1d4+1 → 10.5.
func total_average() -> float:
	return count * average()


## A copy with more dice per projectile and a bigger flat bonus (upgrades, Ruin, cantrip scaling, T-005).
func modified(extra_dice: int, extra_flat: int) -> DamageDice:
	var result: DamageDice = DamageDice.new()
	result.count = count
	result.dice = dice + extra_dice
	result.sides = sides
	result.flat = flat + extra_flat
	return result


## A copy whose dice have `new_sides` sides (T-014, D-034: the card «bigger die» d10 → d12).
func with_sides(new_sides: int) -> DamageDice:
	var result: DamageDice = modified(0, 0)
	result.sides = new_sides
	return result


## "1d10", "3x1d4+1" — the same text format as the damage_dice column.
func to_text() -> String:
	var text: String = "%dd%d" % [dice, sides]
	if flat != 0:
		text += "%+d" % flat
	return text if count == 1 else "%dx%s" % [count, text]
