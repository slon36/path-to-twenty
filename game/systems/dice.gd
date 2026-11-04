extends Node
## All dice rolls of the game go through here (conventions.md §4, D-016, D-028).
## Own RandomNumberGenerator: the same seed gives the same rolls (needed for the balance bot).
## Registered as autoload "Dice" (no class_name: Godot 4.7 forbids a class_name
## with the same name as an autoload — "Class hides an autoload singleton").
## Do not call randi()/randf() directly in game code.

const D20_SIDES: int = 20

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
## Looks-only randomness (T-011: sound pitch). A separate generator with the same seed, so
## sounds never shift the run's rolls (the balance bot gets the same rolls as before).
var _looks_rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	_rng.randomize()
	_looks_rng.randomize()


## Sets the run seed: from here on the roll sequence is repeatable.
func set_seed(value: int) -> void:
	_rng.seed = value
	_looks_rng.seed = value


## One d20 roll, 1–20.
func d20() -> int:
	return _rng.randi_range(1, D20_SIDES)


## Rolls n dice with the given number of sides and adds flat (for example 8d6 or 1d4+1).
func roll(n: int, sides: int, flat: int = 0) -> int:
	if n < 0 or sides < 1:
		push_error("Dice.roll: invalid dice %dd%d" % [n, sides])
		return flat
	var total: int = flat
	for i: int in n:
		total += _rng.randi_range(1, sides)
	return total


## Random float in [a, b] from the same generator (spawn angles and other non-dice randomness).
func float_range(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


## Random float in [a, b] for looks only (sound pitch, T-011): does not touch the run's rolls.
func looks_float_range(a: float, b: float) -> float:
	return _looks_rng.randf_range(a, b)


## Expected value of n dice with the given sides plus flat: 8d6 → 28.0, 1d4+1 → 3.5.
func average(n: int, sides: int, flat: int = 0) -> float:
	return n * (sides + 1) / 2.0 + flat


## True when a d20 shows a natural 20.
func is_nat20(value: int) -> bool:
	return value == D20_SIDES
