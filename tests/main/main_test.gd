extends GdUnitTestSuite
## Main scene run (T-003): death stops the run and shows game over; a new run has full health.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	return main


func test_death_stops_run_and_shows_game_over() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var hud: Hud = main.get_node("Hud") as Hud
	assert_bool(hud.is_game_over_shown()).is_false()
	player.take_damage(player.max_health)
	assert_bool(main.is_game_over()).is_true()
	assert_bool(spawner.running).is_false()
	assert_bool(hud.is_game_over_shown()).is_true()


func test_new_run_restores_health() -> void:
	var first: Node2D = _main()
	var first_player: Player = first.get_node("Player") as Player
	(first.get_node("Spawner") as Spawner).advance(20.0)
	first_player.take_damage(first_player.max_health)
	assert_bool(first.is_game_over()).is_true()
	first.queue_free()
	# «Play again» reloads the main scene; a fresh instance is the new run.
	var second: Node2D = _main()
	var player: Player = second.get_node("Player") as Player
	var spawner: Spawner = second.get_node("Spawner") as Spawner
	assert_int(player.health).is_equal(8)
	assert_bool(second.is_game_over()).is_false()
	assert_bool(spawner.running).is_true()
	assert_float(spawner.run_time).is_equal(0.0)
	assert_str((second.get_node("Hud") as Hud).hp_text()).is_equal(tr("UI_HP") % [8, 8])


func test_run_seed_comes_from_system_time() -> void:
	var main: Node2D = _main()
	var now_ms: int = int(Time.get_unix_time_from_system() * 1000.0)
	assert_int(main.run_seed).is_between(now_ms - 60000, now_ms)
