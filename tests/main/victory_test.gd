extends GdUnitTestSuite
## Boss in the main scene (T-010): the plaque and the health bar when it comes; its death is the
## victory (е): time and everything alive stop, the victory panel with the run time and the hero
## level, «Play again» as after death; a hero's death during the boss — the usual game over.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	return main


## The boss through the run clock (as in a run: once at 5:30), so it never comes twice.
func _spawn_boss(main: Node2D) -> BoneWarden:
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var found: Array[BoneWarden] = []
	spawner.enemy_spawned.connect(func(enemy: Enemy) -> void:
		if enemy is BoneWarden:
			found.append(enemy))
	spawner.skip_to(329.99)
	spawner.advance(0.01)
	assert_int(found.size()).is_equal(1)
	return found[0]


func _kill_boss(boss: BoneWarden) -> void:
	for totem: BoneTotem in boss.totems():
		totem.take_damage(1000)
	boss.take_damage(100000)


func test_boss_shows_plaque_and_health_bar() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var boss: BoneWarden = _spawn_boss(main)
	assert_bool(hud.is_boss_incoming_shown()).is_true()
	assert_bool(hud.boss_bar.is_shown()).is_true()
	assert_str(hud.boss_bar.name_text()).is_equal("Bone Warden")
	assert_float(hud.boss_bar.health_ratio()).is_equal(1.0)
	assert_str(hud.boss_bar.timer_text()).is_empty()
	TranslationServer.set_locale("ru")
	assert_str(tr("UI_BOSS_INCOMING")).is_equal("Восстаёт Костяной страж!")
	assert_str(hud.boss_bar.name_text()).is_equal("Костяной страж")
	TranslationServer.set_locale("en")
	# The plaque goes after 2 s, the bar stays.
	hud.advance(2.01)
	assert_bool(hud.is_boss_incoming_shown()).is_false()
	assert_bool(hud.boss_bar.is_shown()).is_true()
	# Shield down: the window timer above the bar.
	for totem: BoneTotem in boss.totems():
		totem.take_damage(1000)
	assert_str(hud.boss_bar.timer_text()).is_equal("15 s")
	boss.advance_window(0.5)
	assert_str(hud.boss_bar.timer_text()).is_equal("15 s")
	boss.advance_window(0.6)
	assert_str(hud.boss_bar.timer_text()).is_equal("14 s")
	boss.take_damage(95)
	assert_float(hud.boss_bar.health_ratio()).is_equal_approx(0.9, 0.0001)


func test_blocked_hit_shows_grey_zero() -> void:
	var main: Node2D = _main()
	var boss: BoneWarden = _spawn_boss(main)
	var effects: Node2D = main.get_node("Effects") as Node2D
	var before: int = effects.get_child_count()
	boss.take_damage(30)
	assert_int(effects.get_child_count()).is_equal(before + 1)
	var number: DamageNumber = effects.get_child(effects.get_child_count() - 1) as DamageNumber
	assert_int(number.amount).is_equal(0)
	assert_bool(number.is_blocked).is_true()
	assert_object(number.current_color()).is_equal(number.blocked_color)


# (е) Victory: everything stops, the panel with time and level, «Play again» works.
func test_boss_death_is_victory() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var player: Player = main.get_node("Player") as Player
	var boss: BoneWarden = _spawn_boss(main)
	spawner.advance(12.5)
	_kill_boss(boss)
	assert_bool(main.is_victory()).is_true()
	assert_bool(main.is_game_over()).is_false()
	assert_bool(main.is_run_over()).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_bool(spawner.running).is_false()
	assert_bool(player.spell_caster.active).is_false()
	assert_bool(player.manual_caster.active).is_false()
	assert_bool(hud.is_victory_shown()).is_true()
	assert_bool(hud.is_game_over_shown()).is_false()
	assert_bool(hud.boss_bar.is_shown()).is_false()
	# The clock stops: advancing does nothing.
	var time: float = spawner.run_time
	spawner.advance(5.0)
	assert_float(spawner.run_time).is_equal(time)
	assert_array(Array(hud.victory_texts())).contains_exactly([
		"Victory!", "Run time: 5:42", "Hero level: 1",
	])
	TranslationServer.set_locale("ru")
	assert_array(Array(hud.victory_texts())).contains_exactly([
		"Победа!", "Время забега: 5:42", "Уровень героя: 1",
	])
	# A late level-up does not open the cards or unpause the won run.
	player.add_xp(10)
	assert_bool(main.is_choosing_level()).is_false()
	assert_bool(get_tree().paused).is_true()
	# «Play again» on the victory panel asks for a new run (the main scene reloads it;
	# the test listens instead of reloading the test runner's scene).
	hud.play_again_pressed.disconnect(main.play_again)
	var asked: Array[bool] = [false]
	hud.play_again_pressed.connect(func() -> void: asked[0] = true)
	(hud.get_node("%VictoryPlayAgainButton") as Button).pressed.emit()
	assert_bool(asked[0]).is_true()


func test_new_run_after_victory_starts_fresh() -> void:
	var first: Node2D = _main()
	_kill_boss(_spawn_boss(first))
	assert_bool(first.is_victory()).is_true()
	first.queue_free()
	get_tree().paused = false
	# «Play again» reloads the main scene; a fresh instance is the new run.
	var second: Node2D = _main()
	var spawner: Spawner = second.get_node("Spawner") as Spawner
	assert_bool(second.is_victory()).is_false()
	assert_bool(second.is_run_over()).is_false()
	assert_bool((second.get_node("Hud") as Hud).is_victory_shown()).is_false()
	assert_bool(spawner.running).is_true()
	assert_bool(spawner.streams_stopped).is_false()
	assert_float(spawner.run_time).is_equal(0.0)


func test_hero_death_during_boss_is_game_over() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var player: Player = main.get_node("Player") as Player
	var boss: BoneWarden = _spawn_boss(main)
	player.take_damage(player.max_health)
	assert_bool(main.is_game_over()).is_true()
	assert_bool(hud.is_game_over_shown()).is_true()
	# The boss dying afterwards (Burning) is no victory.
	_kill_boss(boss)
	assert_bool(main.is_victory()).is_false()
	assert_bool(hud.is_victory_shown()).is_false()


# (ж) A broken totem drops no crystal.
func test_totem_drops_no_crystal() -> void:
	var main: Node2D = _main()
	var boss: BoneWarden = _spawn_boss(main)
	var pickups: Node2D = main.get_node("Pickups") as Node2D
	for totem: BoneTotem in boss.totems():
		totem.take_damage(1000)
	await get_tree().process_frame
	assert_int(pickups.get_child_count()).is_equal(0)


func test_start_at_from_args() -> void:
	var main_script: GDScript = preload("res://game/main/main.gd")
	assert_float(main_script.start_at_from_args(["--bot", "--start-at=320"])).is_equal(320.0)
	assert_float(main_script.start_at_from_args(["--bot"])).is_equal(0.0)


func test_skip_to_has_no_catch_up_burst() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var spawned: Array[String] = []
	spawner.enemy_spawned.connect(func(enemy: Enemy) -> void: spawned.append(enemy.enemy_id))
	spawner.skip_to(320.0)
	spawner.advance(1.0 / 60.0)
	# Wolves, archers and zombies come one by one from here, the ogre (3:00) is skipped.
	assert_int(spawned.size()).is_less_equal(3)
	assert_bool(spawner.has_spawned_once("ogre")).is_true()
	assert_bool(spawner.has_spawned_once("bone_warden")).is_false()
	spawner.advance(10.0)
	assert_bool(spawner.has_spawned_once("bone_warden")).is_true()
