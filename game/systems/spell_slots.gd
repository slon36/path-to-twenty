class_name SpellSlots
extends Node
## Spell slots of the hero by circle (T-006, prototype.md §5, D-016).
## A circle opens at its hero level and starts full. While a circle is not full, it recharges
## one slot at a time (short rest): every recharge_seconds one slot comes back.
## Arrays below are indexed by circle − 1. Time is driven by _physics_process or advance().
## T-013: refund() gives a spent slot back (Fate crit); the subclass Fate sets the circle 1
## recharge to 12 s (Player.choose_subclass, data/subclasses.csv slot1_recharge_s).

signal changed

## Slots per circle (prototype.md §5: circle 1 — 2, circle 2 — 1, circle 3 — 1; стартовое).
@export var slot_counts: PackedInt32Array = [2, 1, 1]
## Seconds to recharge one slot (prototype.md §5: 15 / 20 / 25 s; стартовое).
@export var recharge_seconds: PackedFloat32Array = [15.0, 20.0, 25.0]
## Hero level that opens the circle (prototype.md §5: 1 / 3 / 5).
@export var unlock_levels: PackedInt32Array = [1, 3, 5]

var hero_level: int = 0

var _current: PackedInt32Array = []
## Seconds of the recharge in progress per circle.
var _timers: PackedFloat32Array = []


func _ready() -> void:
	if hero_level == 0:
		set_hero_level(1)


func _physics_process(delta: float) -> void:
	advance(delta)


## Number of circles with slots (3 in the prototype).
func circles() -> int:
	return slot_counts.size()


## Hero level that opens a circle; 99 for a circle without slots.
func unlock_level(circle: int) -> int:
	if circle < 1 or circle > circles():
		return 99
	return unlock_levels[circle - 1]


func is_unlocked(circle: int) -> bool:
	return hero_level >= unlock_level(circle)


## Slots of a circle at the current hero level (0 before it opens).
func maximum(circle: int) -> int:
	return slot_counts[circle - 1] if is_unlocked(circle) else 0


## Slots ready to spend now.
func current(circle: int) -> int:
	_ensure_arrays()
	if circle < 1 or circle > circles():
		return 0
	return _current[circle - 1]


## Share of the recharge of the next slot, 0..1; 1 when the circle is full (or closed).
func recharge_progress(circle: int) -> float:
	if current(circle) >= maximum(circle):
		return 1.0
	return clampf(_timers[circle - 1] / recharge_seconds[circle - 1], 0.0, 1.0)


## Applies a hero level: a newly opened circle comes full.
func set_hero_level(level: int) -> void:
	_ensure_arrays()
	var before: PackedInt32Array = []
	for circle: int in range(1, circles() + 1):
		before.append(maximum(circle))
	hero_level = level
	for circle: int in range(1, circles() + 1):
		var gained: int = maximum(circle) - before[circle - 1]
		if gained > 0:
			_current[circle - 1] += gained
	changed.emit()


## Spends `cost` slots of a circle. Returns false (and spends nothing) when there are too few.
func spend(circle: int, cost: int = 1) -> bool:
	if cost < 1 or current(circle) < cost:
		return false
	_current[circle - 1] -= cost
	changed.emit()
	return true


## Gives back `cost` slots of a circle at once, never above its maximum (T-013, Fate crit).
## The recharge in progress goes on; a circle that became full resets it.
func refund(circle: int, cost: int = 1) -> void:
	_ensure_arrays()
	if circle < 1 or circle > circles() or cost < 1:
		return
	_current[circle - 1] = mini(_current[circle - 1] + cost, maximum(circle))
	if _current[circle - 1] >= maximum(circle):
		_timers[circle - 1] = 0.0
	changed.emit()


## Fills every open circle at once (T-009, DM Roll «Inspiration»); recharges in progress reset.
func refill_all() -> void:
	_ensure_arrays()
	for i: int in circles():
		_current[i] = maximum(i + 1)
		_timers[i] = 0.0
	changed.emit()


## Ticks the recharge of every circle that is not full.
func advance(delta: float) -> void:
	_ensure_arrays()
	var any: bool = false
	for i: int in circles():
		var circle: int = i + 1
		if _current[i] >= maximum(circle):
			_timers[i] = 0.0
			continue
		_timers[i] += delta
		while _timers[i] >= recharge_seconds[i] and _current[i] < maximum(circle):
			_timers[i] -= recharge_seconds[i]
			_current[i] += 1
			any = true
		if _current[i] >= maximum(circle):
			_timers[i] = 0.0
	if any:
		changed.emit()


func _ensure_arrays() -> void:
	if _current.size() != circles():
		_current.resize(circles())
		_timers.resize(circles())
