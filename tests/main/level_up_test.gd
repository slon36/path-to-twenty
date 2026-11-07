extends GdUnitTestSuite
## Level-up in the main scene (T-005, test в): a new level pauses the game and shows the cards;
## after the choice the game goes on. Several levels at once are chosen one after another.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	return main


# (в) Pause on the level, no pause after the choice.
func test_level_pauses_and_choice_resumes() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	assert_bool(get_tree().paused).is_false()
	player.add_xp(10)
	assert_int(player.level).is_equal(2)
	assert_bool(get_tree().paused).is_true()
	assert_bool(main.is_choosing_level()).is_true()
	assert_int(hud.level_up_panel.card_count()).is_equal(3)
	# The world stops, the main scene and the HUD keep working.
	assert_bool(spawner.can_process()).is_false()
	assert_bool(player.can_process()).is_false()
	assert_bool(hud.level_up_panel.can_process()).is_true()
	assert_bool(main.can_process()).is_true()
	var first: Dictionary = main.current_cards()[0]
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_false()
	assert_bool(main.is_choosing_level()).is_false()
	if first["type"] == LevelUpChoices.TYPE_SPELL:
		assert_bool(player.spell_caster.knows(first["spell_id"])).is_true()
	else:
		assert_int(player.spell_caster.upgrade_count(first["spell_id"])).is_equal(1)


func test_keys_1_2_3_choose_a_card() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var panel: LevelUpPanel = (main.get_node("Hud") as Hud).level_up_panel
	player.add_xp(10)
	var chosen: Array[int] = []
	panel.card_chosen.connect(func(i: int) -> void: chosen.append(i))
	var press: InputEventAction = InputEventAction.new()
	press.action = &"cast_3"
	press.pressed = true
	panel._unhandled_input(press)
	assert_array(chosen).is_equal([2])
	assert_bool(get_tree().paused).is_false()


func test_several_levels_are_chosen_in_turn() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.add_xp(50)  # levels 2, 3, 4 at once
	assert_int(player.level).is_equal(4)
	assert_str(hud.level_up_panel._title_label.text).is_equal(tr("UI_LEVEL_UP_TITLE") % 2)
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_true()
	# T-013: the subclass choice of level 3 comes before its cards.
	assert_bool(hud.subclass_panel.is_open()).is_true()
	hud.subclass_panel.choose(0)  # Ruin
	hud.spell_choice_panel.choose(0)  # T-021: button 2 of level 3 — Misty Step
	assert_str(hud.level_up_panel._title_label.text).is_equal(tr("UI_LEVEL_UP_TITLE") % 3)
	assert_str(hud.level_up_panel.reward_text()).contains("Ruin")
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_true()
	assert_str(hud.level_up_panel.reward_text()).is_equal("Received: Intelligence +2, spell save DC 14")
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_false()


func test_reward_plaque_in_russian() -> void:
	TranslationServer.set_locale("ru")
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.add_xp(50)
	hud.level_up_panel.choose(0)
	hud.subclass_panel.choose(0)  # Ruin (T-013)
	hud.spell_choice_panel.choose(0)  # T-021: button 2 — Misty Step
	assert_str(hud.level_up_panel.reward_text()).starts_with("Получено: подкласс Разрушение (+2 к урону огнём и молнией)")
	assert_str(hud.level_up_panel.reward_text()).contains("Туманный шаг")
	hud.level_up_panel.choose(0)
	assert_str(hud.level_up_panel.reward_text()).is_equal("Получено: Интеллект +2, Сл заклинаний 14")


func test_hud_shows_level_and_experience() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	assert_str(hud.level_text()).is_equal(tr("UI_LEVEL") % 1)
	player.add_xp(5)
	assert_float(hud.xp_progress()).is_equal_approx(0.5, 0.0001)
	player.add_xp(5)
	assert_str(hud.level_text()).is_equal(tr("UI_LEVEL") % 2)
	assert_float(hud.xp_progress()).is_equal_approx(0.0, 0.0001)


func test_seed_from_args() -> void:
	var script: GDScript = load("res://game/main/main.gd") as GDScript
	assert_int(script.seed_from_args(["--bot", "--seed=77"], 5)).is_equal(77)
	assert_int(script.seed_from_args(["--bot"], 5)).is_equal(5)
