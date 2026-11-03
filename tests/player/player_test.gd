extends GdUnitTestSuite
## Diagonal speed must equal straight speed (conventions.md §5).

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const DIRECTION_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down"]


func after_test() -> void:
	for action: StringName in DIRECTION_ACTIONS:
		Input.action_release(action)


func _speed_with_actions(actions: Array[StringName]) -> float:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	for action: StringName in DIRECTION_ACTIONS:
		Input.action_release(action)
	for action: StringName in actions:
		Input.action_press(action)
	player._physics_process(1.0 / 60.0)
	return player.velocity.length()


func test_straight_speed_equals_move_speed() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	assert_float(_speed_with_actions([&"move_right"])).is_equal_approx(player.move_speed, 0.001)
	assert_float(_speed_with_actions([&"move_up"])).is_equal_approx(player.move_speed, 0.001)


func test_diagonal_speed_equals_straight_speed() -> void:
	var straight: float = _speed_with_actions([&"move_right"])
	for pair: Array[StringName] in [
		[&"move_right", &"move_down"] as Array[StringName],
		[&"move_right", &"move_up"] as Array[StringName],
		[&"move_left", &"move_down"] as Array[StringName],
		[&"move_left", &"move_up"] as Array[StringName],
	]:
		assert_float(_speed_with_actions(pair)).is_equal_approx(straight, 0.001)


func test_no_input_means_no_movement() -> void:
	assert_float(_speed_with_actions([])).is_equal(0.0)


func test_compute_velocity_clamps_unnormalized_diagonal() -> void:
	var speed: float = 220.0
	assert_float(Player.compute_velocity(Vector2(1.0, 1.0), speed).length()).is_equal_approx(speed, 0.001)
	# Partial stick tilt stays slower than full speed.
	assert_float(Player.compute_velocity(Vector2(0.5, 0.0), speed).length()).is_equal_approx(speed * 0.5, 0.001)
