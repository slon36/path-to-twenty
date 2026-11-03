extends GdUnitTestSuite
## Spell slots (T-006, test а): circles open by level and start full, a spent slot recharges
## one at a time (prototype.md §5: 15 / 20 / 25 s), an empty circle cannot be spent.

const FRAME: float = 1.0 / 60.0


func _slots() -> SpellSlots:
	var slots: SpellSlots = auto_free(SpellSlots.new()) as SpellSlots
	add_child(slots)
	slots.set_physics_process(false)  # the test drives time through advance()
	return slots


func _run(slots: SpellSlots, seconds: float) -> void:
	for i: int in roundi(seconds / FRAME):
		slots.advance(FRAME)


func test_circles_open_by_level_full() -> void:
	var slots: SpellSlots = _slots()
	assert_int(slots.maximum(1)).is_equal(2)
	assert_int(slots.current(1)).is_equal(2)
	assert_int(slots.maximum(2)).is_equal(0)
	assert_int(slots.maximum(3)).is_equal(0)
	slots.set_hero_level(3)
	assert_int(slots.current(2)).is_equal(1)
	assert_int(slots.maximum(3)).is_equal(0)
	slots.set_hero_level(5)
	assert_int(slots.current(3)).is_equal(1)
	assert_int(slots.unlock_level(2)).is_equal(3)
	assert_int(slots.unlock_level(3)).is_equal(5)


# (а) Spend two slots of circle 1: the third spend fails; one comes back after 15 s, the other after 30 s.
func test_spend_and_recharge_one_at_a_time() -> void:
	var slots: SpellSlots = _slots()
	assert_bool(slots.spend(1)).is_true()
	assert_bool(slots.spend(1)).is_true()
	assert_bool(slots.spend(1)).is_false()
	assert_int(slots.current(1)).is_equal(0)
	_run(slots, 14.5)
	assert_int(slots.current(1)).is_equal(0)
	assert_float(slots.recharge_progress(1)).is_between(0.95, 0.99)
	_run(slots, 1.0)
	assert_int(slots.current(1)).is_equal(1)
	_run(slots, 15.0)
	assert_int(slots.current(1)).is_equal(2)
	# Full: no more recharge.
	_run(slots, 60.0)
	assert_int(slots.current(1)).is_equal(2)
	assert_float(slots.recharge_progress(1)).is_equal(1.0)


func test_recharge_times_by_circle() -> void:
	var slots: SpellSlots = _slots()
	slots.set_hero_level(5)
	assert_bool(slots.spend(2)).is_true()
	assert_bool(slots.spend(3)).is_true()
	_run(slots, 19.5)
	assert_int(slots.current(2)).is_equal(0)
	_run(slots, 1.0)
	assert_int(slots.current(2)).is_equal(1)
	assert_int(slots.current(3)).is_equal(0)
	_run(slots, 5.0)
	assert_int(slots.current(3)).is_equal(1)


func test_closed_circle_cannot_be_spent() -> void:
	var slots: SpellSlots = _slots()
	assert_bool(slots.spend(2)).is_false()
	assert_bool(slots.spend(3)).is_false()
	assert_bool(slots.spend(4)).is_false()
