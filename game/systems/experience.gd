class_name Experience
extends Node
## Hero experience and level (T-005, prototype.md §2). Enemies drop experience crystals
## (xp column of data/enemies.csv); the hero collects them and the total grows.
## Level = 1 + number of thresholds reached. The last level of the prototype is 9.

## Total experience changed: total, level, progress 0..1 inside the current level.
signal changed(total: int, level: int, progress: float)
## A new level is reached; emitted once per level, also when several come at once.
signal level_reached(level: int)

## Total experience needed for levels 2…9 at the tempo «now» (prototype.md §2 via T-005); T-020: the
## other tempo modes scale them (Tempo.xp_thresholds).
const BASE_THRESHOLDS: PackedInt32Array = [10, 25, 50, 85, 140, 240, 340, 450]

## Total experience needed for levels 2…9 now (T-020: set by the tempo, set_thresholds).
@export var thresholds: PackedInt32Array = BASE_THRESHOLDS

var total: int = 0
var level: int = 1


## Level for a total experience: thresholds [10, 25] → 0..9 → 1, 10..24 → 2, 25+ → 3.
static func level_for(total_xp: int, level_thresholds: PackedInt32Array) -> int:
	var result: int = 1
	for threshold: int in level_thresholds:
		if total_xp < threshold:
			break
		result += 1
	return result


func max_level() -> int:
	return thresholds.size() + 1


func is_max_level() -> bool:
	return level >= max_level()


## Adds experience and emits level_reached for every new level. Returns the number of new levels.
func add(amount: int) -> int:
	if amount <= 0:
		return 0
	total += amount
	var target_level: int = level_for(total, thresholds)
	var gained: int = 0
	while level < target_level:
		level += 1
		gained += 1
		level_reached.emit(level)
	changed.emit(total, level, progress())
	return gained


## Replaces the thresholds (T-020: F7 tempo, at once). Levels already reached stay; when the new
## thresholds are lower, every level they now give comes at once (level_reached each). Returns them.
func set_thresholds(value: PackedInt32Array) -> int:
	thresholds = value
	var target_level: int = level_for(total, thresholds)
	var gained: int = 0
	while level < target_level:
		level += 1
		gained += 1
		level_reached.emit(level)
	changed.emit(total, level, progress())
	return gained


## Share of the way from the current level threshold to the next one, 0..1; 1 at the last level.
func progress() -> float:
	if is_max_level():
		return 1.0
	var start: int = 0 if level == 1 else thresholds[level - 2]
	var finish: int = thresholds[level - 1]
	return clampf(float(total - start) / float(finish - start), 0.0, 1.0)
