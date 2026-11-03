extends GdUnitTestSuite
## Enemy (T-003): health growth from enemies.csv, contact damage at most once per second.

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const FRAME: float = 1.0 / 60.0


func _rat(run_minutes: float) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(enemy.setup("giant_rat", run_minutes)).is_true()
	return enemy


func _player() -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	return player


func test_rat_health_at_0_and_5_minutes() -> void:
	assert_float(_rat(0.0).max_health).is_equal_approx(7.0, 0.0001)
	assert_float(_rat(0.0).health).is_equal_approx(7.0, 0.0001)
	# 7 × 1.2^5 = 17.418
	assert_float(_rat(5.0).max_health).is_equal_approx(17.418, 0.01)


func test_health_formula() -> void:
	assert_float(Enemy.health_at(7.0, 0.2, 1.0)).is_equal_approx(8.4, 0.0001)
	assert_float(Enemy.health_at(200.0, 0.0, 3.0)).is_equal_approx(200.0, 0.0001)


func test_rat_row_values() -> void:
	var rat: Enemy = _rat(0.0)
	assert_str(rat.enemy_id).is_equal("giant_rat")
	assert_float(rat.speed).is_equal(120.0)
	assert_int(rat.damage_min).is_equal(1)
	assert_int(rat.damage_max).is_equal(1)
	assert_float(rat.radius).is_equal(12.0)


func test_parse_damage() -> void:
	assert_that(Enemy.parse_damage("1")).is_equal(Vector2i(1, 1))
	assert_that(Enemy.parse_damage("8-12")).is_equal(Vector2i(8, 12))


func test_unknown_id_is_reported() -> void:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	var result: Array = []
	await assert_error(func() -> void: result.append(enemy.setup("dragon", 0.0))) \
		.is_push_error("Enemy: unknown enemy id 'dragon'")
	assert_bool(result[0]).is_false()


func test_contact_damage_at_most_once_per_second() -> void:
	var player: Player = _player()
	var rat: Enemy = _rat(0.0)
	rat.target = player
	var hits: int = 0
	# 2.5 s of constant touching: hits at 0 s, 1 s, 2 s.
	for i: int in 150:
		if rat.update_contact(FRAME, true):
			hits += 1
	assert_int(hits).is_equal(3)
	assert_int(player.health).is_equal(player.max_health - 3)


func test_no_damage_without_touching_and_timer_per_enemy() -> void:
	var player: Player = _player()
	var a: Enemy = _rat(0.0)
	var b: Enemy = _rat(0.0)
	a.target = player
	b.target = player
	for i: int in 60:
		a.update_contact(FRAME, false)
	assert_int(player.health).is_equal(8)
	# Two enemies touching at once: each hits on its own timer.
	assert_bool(a.update_contact(FRAME, true)).is_true()
	assert_bool(b.update_contact(FRAME, true)).is_true()
	assert_bool(a.update_contact(FRAME, true)).is_false()
	assert_int(player.health).is_equal(6)


func test_is_touching_uses_both_radii() -> void:
	var player: Player = _player()
	var rat: Enemy = _rat(0.0)
	add_child(rat)
	player.global_position = Vector2.ZERO
	rat.global_position = Vector2(player.radius + rat.radius + 1.0, 0.0)
	assert_bool(rat.is_touching(player)).is_true()
	rat.global_position = Vector2(200.0, 0.0)
	assert_bool(rat.is_touching(player)).is_false()


func test_inactive_enemy_does_not_hit() -> void:
	var player: Player = _player()
	var rat: Enemy = _rat(0.0)
	rat.target = player
	rat.active = false
	assert_bool(rat.update_contact(FRAME, true)).is_false()
	assert_int(player.health).is_equal(8)


func test_enemy_dies_at_zero_health() -> void:
	var rat: Enemy = _rat(0.0)
	add_child(rat)
	var deaths: Array[Enemy] = []
	rat.died.connect(func(e: Enemy) -> void: deaths.append(e))
	rat.take_damage(5)
	assert_int(deaths.size()).is_equal(0)
	rat.take_damage(5)
	assert_int(deaths.size()).is_equal(1)
	assert_bool(rat.active).is_false()


# (ж) T-004: at 0 health the enemy leaves the group, sends died once and disappears.
func test_enemy_at_zero_health_sends_died_and_disappears() -> void:
	var rat: Enemy = ENEMY_SCENE.instantiate() as Enemy
	assert_bool(rat.setup("giant_rat", 0.0)).is_true()
	add_child(rat)
	assert_bool(rat.is_in_group(Enemy.GROUP)).is_true()
	var deaths: Array[Enemy] = []
	var damage: Array[Array] = []
	rat.died.connect(func(e: Enemy) -> void: deaths.append(e))
	rat.damaged.connect(func(_e: Enemy, amount: int, is_crit: bool, _s: Enemy.HitStyle) -> void: damage.append([amount, is_crit]))
	rat.take_damage(3)
	rat.take_damage(10, true)
	rat.take_damage(10)  # already dead: nothing
	assert_array(deaths).contains_exactly([rat])
	assert_array(damage).is_equal([[3, false], [10, true]])
	assert_float(rat.health).is_equal(0.0)
	assert_bool(rat.is_in_group(Enemy.GROUP)).is_false()
	assert_bool(rat.is_queued_for_deletion()).is_true()
	await await_idle_frame()
	assert_bool(is_instance_valid(rat)).is_false()


# (е) Slowed −30% for 2 s; a new hit refreshes the time and does not stack.
func test_slowed_refreshes_and_does_not_stack() -> void:
	var rat: Enemy = _rat(0.0)
	assert_float(rat.current_speed()).is_equal(120.0)
	rat.apply_slow(0.3, 2.0)
	assert_float(rat.current_speed()).is_equal_approx(84.0, 0.001)
	for i: int in 90:  # 1.5 s
		rat.tick_status(FRAME)
	assert_float(rat.slow_time_left()).is_equal_approx(0.5, 0.01)
	rat.apply_slow(0.3, 2.0)
	assert_float(rat.slow_time_left()).is_equal_approx(2.0, 0.001)
	assert_float(rat.current_speed()).is_equal_approx(84.0, 0.001)  # not 58.8
	for i: int in 110:  # 1.83 s: still slowed
		rat.tick_status(FRAME)
	assert_bool(rat.is_slowed()).is_true()
	for i: int in 20:  # past 2 s since the refresh
		rat.tick_status(FRAME)
	assert_bool(rat.is_slowed()).is_false()
	assert_float(rat.current_speed()).is_equal(120.0)


func test_slowed_enemy_moves_slower() -> void:
	var player: Player = _player()
	player.global_position = Vector2(1000.0, 0.0)
	var rat: Enemy = _rat(0.0)
	add_child(rat)
	rat.global_position = Vector2.ZERO
	rat.target = player
	rat.apply_slow(0.3, 2.0)
	rat._physics_process(FRAME)
	assert_float(rat.velocity.length()).is_equal_approx(84.0, 0.01)


# (а) T-007: save_bonus comes from the save_bonus column of data/enemies.csv.
func test_save_bonus_from_data() -> void:
	assert_int(_rat(0.0).save_bonus).is_equal(0)
	for id: String in Data.enemies:
		var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
		assert_bool(enemy.setup(id, 0.0)).is_true()
		assert_int(enemy.save_bonus).override_failure_message(id) \
			.is_equal(int(Data.enemies[id]["save_bonus"]))
	var zombie: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	zombie.setup("zombie", 0.0)
	assert_int(zombie.save_bonus).is_equal(3)


# (г) T-007: Burning — 1 damage per second for 3 s, the first tick after 1 s.
func test_burning_one_per_second_for_three_seconds() -> void:
	var rat: Enemy = _rat(0.0)
	rat.max_health = 100.0
	rat.health = 100.0
	var hits: Array[int] = []
	rat.damaged.connect(func(_e: Enemy, a: int, _c: bool, _s: Enemy.HitStyle) -> void: hits.append(a))
	rat.apply_burning(1, 3.0)
	assert_bool(rat.is_burning()).is_true()
	for i: int in 59:
		rat.tick_status(FRAME)
	assert_array(hits).is_empty()
	for i: int in 121:  # to 3 s
		rat.tick_status(FRAME)
	assert_array(hits).is_equal([1, 1, 1])
	assert_bool(rat.is_burning()).is_false()
	for i: int in 120:
		rat.tick_status(FRAME)
	assert_float(rat.health).is_equal(97.0)


# (г) T-007: a new Burning refreshes the time and does not stack (still 1 per second).
func test_burning_refreshes_and_does_not_stack() -> void:
	var rat: Enemy = _rat(0.0)
	rat.max_health = 100.0
	rat.health = 100.0
	rat.apply_burning(1, 3.0)
	rat.apply_burning(1, 3.0)  # twice at once: still 1 per second
	for i: int in 150:  # 2.5 s: ticks at 1 and 2
		rat.tick_status(FRAME)
	assert_float(rat.health).is_equal(98.0)
	rat.apply_burning(1, 3.0)  # refresh: 3 s from now, the tick rhythm goes on
	assert_float(rat.burning_time_left()).is_equal_approx(3.0, 0.0001)
	for i: int in 180:  # to 5.5 s: ticks at 3, 4, 5
		rat.tick_status(FRAME)
	assert_float(rat.health).is_equal(95.0)
	assert_bool(rat.is_burning()).is_false()
	for i: int in 60:
		rat.tick_status(FRAME)
	assert_float(rat.health).is_equal(95.0)
