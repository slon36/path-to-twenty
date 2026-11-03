extends GdUnitTestSuite
## Dice autoload (T-002): range of d20, repeatable seed, averages (conventions.md §4).

const DICE_SCRIPT: GDScript = preload("res://game/systems/dice.gd")


func test_autoload_is_registered() -> void:
	assert_object(Dice).is_not_null()
	assert_object(Dice.get_script()).is_equal(DICE_SCRIPT)


func test_d20_is_always_from_1_to_20() -> void:
	Dice.set_seed(20)
	var seen: Dictionary = {}
	for i: int in 10000:
		var value: int = Dice.d20()
		assert_int(value).is_between(1, 20)
		seen[value] = true
	assert_int(seen.size()).override_failure_message("every face 1–20 should appear").is_equal(20)


func test_same_seed_gives_same_100_rolls() -> void:
	Dice.set_seed(12345)
	var first: Array[int] = []
	for i: int in 100:
		first.append(Dice.d20())
	Dice.set_seed(12345)
	var second: Array[int] = []
	for i: int in 100:
		second.append(Dice.d20())
	assert_array(second).is_equal(first)


func test_same_seed_gives_same_rolls_in_separate_instances() -> void:
	var a: Node = auto_free(DICE_SCRIPT.new())
	var b: Node = auto_free(DICE_SCRIPT.new())
	a.set_seed(777)
	b.set_seed(777)
	for i: int in 100:
		assert_int(b.roll(3, 6, 1)).is_equal(a.roll(3, 6, 1))


func test_different_seeds_give_different_rolls() -> void:
	Dice.set_seed(1)
	var first: Array[int] = []
	for i: int in 100:
		first.append(Dice.d20())
	Dice.set_seed(2)
	var second: Array[int] = []
	for i: int in 100:
		second.append(Dice.d20())
	assert_array(second).is_not_equal(first)


func test_mean_of_10000_8d6_is_28_plus_minus_half() -> void:
	Dice.set_seed(8)
	var total: int = 0
	for i: int in 10000:
		var value: int = Dice.roll(8, 6)
		assert_int(value).is_between(8, 48)
		total += value
	assert_float(total / 10000.0).is_equal_approx(28.0, 0.5)


func test_roll_adds_flat_and_respects_range() -> void:
	Dice.set_seed(4)
	for i: int in 1000:
		assert_int(Dice.roll(1, 4, 1)).is_between(2, 5)
	assert_int(Dice.roll(0, 6, 3)).is_equal(3)


func test_average() -> void:
	assert_float(Dice.average(8, 6)).is_equal(28.0)
	assert_float(Dice.average(1, 10)).is_equal(5.5)
	assert_float(Dice.average(1, 4, 1)).is_equal(3.5)
	assert_float(Dice.average(1, 20)).is_equal(10.5)


func test_is_nat20() -> void:
	assert_bool(Dice.is_nat20(20)).is_true()
	assert_bool(Dice.is_nat20(19)).is_false()
	assert_bool(Dice.is_nat20(1)).is_false()
