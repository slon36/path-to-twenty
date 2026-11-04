extends GdUnitTestSuite
## T-008 (ж): measuring flags of the bot. Without --immortal and --collect-all the game does not
## change: the hero loses health, experience comes only through crystals. With them: no health
## lost, experience counted at once. Also the elite plaque UI_ELITE_INCOMING for 2 s.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	return main


func test_flags_are_off_without_arguments() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	assert_bool(args.has("--immortal") or args.has("--collect-all")).is_false()
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	assert_bool(main.immortal).is_false()
	assert_bool(main.collect_all).is_false()
	assert_bool(player.immortal).is_false()


func test_normal_game_loses_health_and_drops_crystals() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.take_damage(3)
	assert_int(player.health).is_equal(player.max_health - 3)
	var gem: XpGem = main.drop_xp_gem(Vector2(500.0, 0.0), 2)
	assert_object(gem).is_not_null()
	await get_tree().process_frame
	assert_int(player.experience.total).is_equal(0)  # only when the crystal is picked up


func test_immortal_hero_loses_no_health() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.immortal = true
	player.take_damage(100)
	assert_int(player.health).is_equal(player.max_health)
	assert_bool(player.is_dead()).is_false()
	assert_bool(main.is_game_over()).is_false()


func test_collect_all_counts_experience_at_once() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	main.collect_all = true
	assert_object(main.drop_xp_gem(Vector2(500.0, 0.0), 3)).is_null()
	await get_tree().process_frame
	assert_int(player.experience.total).is_equal(3)
	assert_int((main.get_node("Pickups") as Node).get_child_count()).is_equal(0)


func test_elite_shows_plaque_for_2_s() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	assert_bool(hud.is_elite_incoming_shown()).is_false()
	spawner.spawn("wolf")
	assert_bool(hud.is_elite_incoming_shown()).is_false()
	spawner.spawn("ogre", true)
	assert_bool(hud.is_elite_incoming_shown()).is_true()
	assert_str(tr("UI_ELITE_INCOMING")).is_equal("An ogre approaches!")
	hud.advance(1.9)
	assert_bool(hud.is_elite_incoming_shown()).is_true()
	hud.advance(0.2)
	assert_bool(hud.is_elite_incoming_shown()).is_false()


func test_elite_text_in_russian() -> void:
	TranslationServer.set_locale("ru")
	assert_str(tr("UI_ELITE_INCOMING")).is_equal("Приближается огр!")


func test_archers_shoot_into_enemy_attacks() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var archer: GoblinArcher = spawner.spawn("goblin_archer") as GoblinArcher
	assert_object(archer.attacks_parent).is_same(main.get_node("EnemyAttacks"))
