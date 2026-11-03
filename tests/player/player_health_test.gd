extends GdUnitTestSuite
## Hero health (T-003): 8 at level 1, health_changed, died once at 0.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")


func _player() -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	return player


func test_starts_with_8_health() -> void:
	var player: Player = _player()
	assert_int(player.max_health).is_equal(8)
	assert_int(player.health).is_equal(8)
	assert_bool(player.is_dead()).is_false()


func test_health_changed_is_emitted() -> void:
	var player: Player = _player()
	var values: Array[Vector2i] = []
	player.health_changed.connect(func(c: int, m: int) -> void: values.append(Vector2i(c, m)))
	player.take_damage(3)
	assert_array(values).is_equal([Vector2i(5, 8)])


func test_died_at_zero_health_once() -> void:
	var player: Player = _player()
	var deaths: Array[int] = [0]
	player.died.connect(func() -> void: deaths[0] += 1)
	player.take_damage(7)
	assert_int(deaths[0]).is_equal(0)
	player.take_damage(5)
	assert_int(player.health).is_equal(0)
	assert_int(deaths[0]).is_equal(1)
	player.take_damage(1)
	assert_int(deaths[0]).is_equal(1)
	assert_bool(player.is_dead()).is_true()


func test_dead_hero_does_not_move() -> void:
	var player: Player = _player()
	player.take_damage(8)
	Input.action_press(&"move_right")
	player._physics_process(1.0 / 60.0)
	Input.action_release(&"move_right")
	assert_float(player.velocity.length()).is_equal(0.0)


func test_reset_restores_health() -> void:
	var player: Player = _player()
	player.take_damage(8)
	player.reset_health()
	assert_int(player.health).is_equal(8)
	assert_bool(player.is_dead()).is_false()
