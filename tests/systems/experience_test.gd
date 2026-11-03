extends GdUnitTestSuite
## Experience (T-005, test а): thresholds of total experience from prototype.md §2 give the level.

const THRESHOLDS: PackedInt32Array = [10, 25, 50, 85, 140, 240, 340, 450]


func _experience() -> Experience:
	var experience: Experience = auto_free(Experience.new()) as Experience
	add_child(experience)
	return experience


func test_default_thresholds_match_prototype() -> void:
	var experience: Experience = _experience()
	assert_array(Array(experience.thresholds)).is_equal(Array(THRESHOLDS))
	assert_int(experience.max_level()).is_equal(9)


# (а) Each threshold gives its level; one less stays on the previous level.
func test_thresholds_give_levels() -> void:
	assert_int(Experience.level_for(0, THRESHOLDS)).is_equal(1)
	for i: int in THRESHOLDS.size():
		assert_int(Experience.level_for(THRESHOLDS[i] - 1, THRESHOLDS)).is_equal(i + 1)
		assert_int(Experience.level_for(THRESHOLDS[i], THRESHOLDS)).is_equal(i + 2)
	assert_int(Experience.level_for(100000, THRESHOLDS)).is_equal(9)


func test_add_emits_every_level_once() -> void:
	var experience: Experience = _experience()
	var levels: Array[int] = []
	experience.level_reached.connect(func(level: int) -> void: levels.append(level))
	assert_int(experience.add(9)).is_equal(0)
	assert_int(experience.add(1)).is_equal(1)
	assert_array(levels).is_equal([2])
	# 10 → 60 passes 25 and 50 at once: levels 3 and 4, in order.
	assert_int(experience.add(50)).is_equal(2)
	assert_array(levels).is_equal([2, 3, 4])
	assert_int(experience.level).is_equal(4)


func test_level_9_is_the_last() -> void:
	var experience: Experience = _experience()
	experience.add(10000)
	assert_int(experience.level).is_equal(9)
	assert_bool(experience.is_max_level()).is_true()
	assert_float(experience.progress()).is_equal(1.0)
	assert_int(experience.add(500)).is_equal(0)


func test_progress_inside_level() -> void:
	var experience: Experience = _experience()
	experience.add(5)
	assert_float(experience.progress()).is_equal_approx(0.5, 0.0001)
	experience.add(10)  # 15: level 2, 5 of 15 towards 25
	assert_float(experience.progress()).is_equal_approx(1.0 / 3.0, 0.0001)
