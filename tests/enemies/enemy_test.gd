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
	rat.take_damage(5.0)
	assert_int(deaths.size()).is_equal(0)
	rat.take_damage(5.0)
	assert_int(deaths.size()).is_equal(1)
	assert_bool(rat.active).is_false()
