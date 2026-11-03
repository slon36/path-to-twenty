extends GdUnitTestSuite
## DamageDice (T-004): every form of damage_dice and the natural-20 crit of auto attacks (D-028).

const DICE_SCRIPT: GDScript = preload("res://game/systems/dice.gd")


func _parsed(text: String) -> DamageDice:
	var damage: DamageDice = DamageDice.parse(text)
	assert_object(damage).override_failure_message("cannot parse %s" % text).is_not_null()
	return damage


func _assert_dice(text: String, count: int, dice: int, sides: int, flat: int) -> void:
	var damage: DamageDice = _parsed(text)
	assert_int(damage.count).override_failure_message("%s: count" % text).is_equal(count)
	assert_int(damage.dice).override_failure_message("%s: dice" % text).is_equal(dice)
	assert_int(damage.sides).override_failure_message("%s: sides" % text).is_equal(sides)
	assert_int(damage.flat).override_failure_message("%s: flat" % text).is_equal(flat)


## A Dice copy with the same seed shows which rolls the autoload will make.
func _mirror(seed_value: int) -> Node:
	var mirror: Node = auto_free(DICE_SCRIPT.new())
	mirror.set_seed(seed_value)
	return mirror


## First seed from `from` whose first d20 is (or is not) a natural 20.
func _seed_with_first_d20(nat20: bool, from: int = 1) -> int:
	for s: int in range(from, from + 10000):
		if (_mirror(s).d20() == 20) == nat20:
			return s
	return -1


# (а) all forms of the column.
func test_parse_all_forms() -> void:
	_assert_dice("1d10", 1, 1, 10, 0)
	_assert_dice("2d8", 1, 2, 8, 0)
	_assert_dice("3x1d4+1", 3, 1, 4, 1)
	_assert_dice("3x2d6", 3, 2, 6, 0)
	_assert_dice("8d6", 1, 8, 6, 0)
	_assert_dice("1d6-1", 1, 1, 6, -1)
	_assert_dice(" 1d8 ", 1, 1, 8, 0)


func test_every_damage_dice_in_spells_csv_parses() -> void:
	for id: String in Data.spells:
		var text: String = Data.spells[id]["damage_dice"]
		if text.is_empty():
			continue  # misty_step: no damage
		_parsed(text)


func test_broken_text_is_reported() -> void:
	for text: String in ["", "d6", "1d", "x1d4", "3x", "1d0", "0d6", "abc"]:
		var result: Array = []
		await assert_error(func() -> void: result.append(DamageDice.parse(text))) \
			.is_push_error("DamageDice: cannot parse '%s'" % text)
		assert_object(result[0]).is_null()


func test_roll_range_and_average() -> void:
	Dice.set_seed(10)
	var damage: DamageDice = _parsed("3x1d4+1")
	assert_float(damage.average()).is_equal(3.5)
	for i: int in 1000:
		assert_int(damage.roll()).is_between(2, 5)


# (д) known sequence: with this seed the first d20 is 20 → the dice are doubled.
func test_crit_doubles_dice_on_known_sequence() -> void:
	var crit_seed: int = _seed_with_first_d20(true)
	assert_int(crit_seed).is_greater(0)
	var mirror: Node = _mirror(crit_seed)
	assert_int(mirror.d20()).is_equal(20)
	var expected: int = mirror.roll(2, 10, 0)

	Dice.set_seed(crit_seed)
	var hit: Dictionary = _parsed("1d10").roll_hit(true)
	assert_bool(hit["is_crit"]).is_true()
	assert_int(hit["amount"]).is_equal(expected)


func test_no_crit_on_other_faces() -> void:
	var plain_seed: int = _seed_with_first_d20(false)
	var mirror: Node = _mirror(plain_seed)
	assert_int(mirror.d20()).is_not_equal(20)
	var expected: int = mirror.roll(1, 10, 0)

	Dice.set_seed(plain_seed)
	var hit: Dictionary = _parsed("1d10").roll_hit(true)
	assert_bool(hit["is_crit"]).is_false()
	assert_int(hit["amount"]).is_equal(expected)


func test_crit_doubles_dice_not_flat() -> void:
	Dice.set_seed(4)
	var damage: DamageDice = _parsed("1d4+1")
	var seen_max: int = 0
	for i: int in 2000:
		var value: int = damage.roll(true)
		assert_int(value).is_between(3, 9)  # 2d4+1
		seen_max = maxi(seen_max, value)
	assert_int(seen_max).is_equal(9)


func test_crit_rate_is_about_5_percent() -> void:
	Dice.set_seed(2020)
	var damage: DamageDice = _parsed("1d10")
	var crits: int = 0
	for i: int in 20000:
		if damage.roll_hit(true)["is_crit"]:
			crits += 1
	assert_float(crits / 20000.0).is_equal_approx(0.05, 0.006)


func test_no_crit_when_not_allowed_and_no_d20_spent() -> void:
	var crit_seed: int = _seed_with_first_d20(true)
	var mirror: Node = _mirror(crit_seed)
	var expected: int = mirror.roll(1, 4, 1)  # no d20 before the damage roll
	Dice.set_seed(crit_seed)
	var hit: Dictionary = _parsed("1d4+1").roll_hit(false)
	assert_bool(hit["is_crit"]).is_false()
	assert_int(hit["amount"]).is_equal(expected)
