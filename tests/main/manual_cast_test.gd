extends GdUnitTestSuite
## Manual spells in the main scene (T-006): F2 switches the cast die mode with a 2 s notice (з),
## the HUD shows buttons and slots, a failed cast blinks, a natural 20 is loud
## (T-011: slow motion and a grey world, then flash and shake — see tests/main/game_feel_t011_test.gd).

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	ManualCaster.dice_mode = ManualCaster.DiceMode.UP_ONLY
	TranslationServer.set_locale("en")


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	(main.get_node("Spawner") as Spawner).stop()
	return main


func _press(main: Node, action: StringName) -> void:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	main._unhandled_input(press)


# (з) F2 switches «only up» ↔ «both ways» and shows the mode name.
func test_f2_switches_dice_mode() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	assert_int(ManualCaster.dice_mode).is_equal(ManualCaster.DiceMode.UP_ONLY)
	assert_bool(hud.is_dice_mode_shown()).is_false()
	_press(main, &"toggle_dice_mode")
	assert_int(ManualCaster.dice_mode).is_equal(ManualCaster.DiceMode.BOTH_WAYS)
	assert_bool(hud.is_dice_mode_shown()).is_true()
	assert_str(hud.dice_mode_text()).is_equal("Cast die: both ways")
	TranslationServer.set_locale("ru")
	assert_str(hud.dice_mode_text()).is_equal("Кубик на касте: в обе стороны")
	hud.advance(2.1)
	assert_bool(hud.is_dice_mode_shown()).is_false()
	_press(main, &"toggle_dice_mode")
	assert_int(ManualCaster.dice_mode).is_equal(ManualCaster.DiceMode.UP_ONLY)
	assert_str(hud.dice_mode_text()).is_equal("Кубик на касте: только вверх")


func test_f2_action_is_on_physical_f2() -> void:
	var found: bool = false
	for event: InputEvent in InputMap.action_get_events(&"toggle_dice_mode"):
		var key: InputEventKey = event as InputEventKey
		if key != null and key.physical_keycode == KEY_F2:
			found = true
	assert_bool(found).is_true()


func test_cast_bar_shows_buttons_and_slots() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var bar: CastBar = (main.get_node("Hud") as Hud).cast_bar
	bar.refresh()
	assert_bool(bar.visible).is_true()
	# T-019 (D-041): button 1 chosen at the start (Chromatic Orb); button 3 — «?» until its choice.
	assert_str(bar.name_shown(0)).is_equal("1 · Chromatic Orb")
	assert_str(bar.name_shown(1)).is_equal("2 · ?")  # T-021: a choice on level 3
	assert_str(bar.name_shown(2)).is_equal("3 · ?")
	assert_str(bar.slots_shown(0)).is_equal("●●")
	assert_str(bar.slots_shown(1)).is_equal("")
	assert_bool(bar.is_dimmed(0)).is_false()
	assert_bool(bar.is_dimmed(1)).is_true()
	assert_str(bar.status_shown(1)).is_equal("from Lv. 3")
	assert_str(bar.status_shown(2)).is_equal("from Lv. 5")
	TranslationServer.set_locale("ru")
	bar.refresh()
	assert_str(bar.status_shown(1)).is_equal("с 3 ур.")
	assert_str(bar.name_shown(0)).is_equal("1 · Цветной шар")
	assert_str(bar.name_shown(2)).is_equal("3 · ?")
	player.manual_caster.set_physics_process(false)
	var rat: Enemy = (main.get_node("Spawner") as Spawner).spawn("giant_rat", true)  # a target
	rat.global_position = player.global_position + Vector2(80.0, 0.0)
	player.manual_caster.try_cast(0)
	bar.refresh()
	assert_str(bar.slots_shown(0)).is_equal("●○")


# T-007 step 7: button 3 says «from Lv. 5» before level 5 and works from level 5 (no «soon»).
func test_fireball_button_works_on_level_5() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var bar: CastBar = (main.get_node("Hud") as Hud).cast_bar
	player.level = 4
	bar.refresh()
	assert_str(bar.status_shown(2)).is_equal("from Lv. 5")
	assert_bool(bar.is_dimmed(2)).is_true()
	TranslationServer.set_locale("ru")
	bar.refresh()
	assert_str(bar.status_shown(2)).is_equal("с 5 ур.")
	player.spell_slots.set_hero_level(5)
	player.level = 5
	bar.refresh()
	assert_str(bar.status_shown(2)).is_equal("")
	assert_str(bar.slots_shown(2)).is_equal("●")
	assert_bool(bar.is_dimmed(1)).is_false()
	assert_bool(bar.is_dimmed(2)).is_false()


# Fireball explosion shakes the camera (T-015: the strongest shake after the natural 20 one).
func test_fireball_explosion_shakes_camera_harder() -> void:
	FeelDirector.shake_enabled = true
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var camera: ShakeCamera = main.get_node("Player/Camera") as ShakeCamera
	player.manual_caster.exploded.emit(Vector2.ZERO, 150.0, false)
	assert_bool(camera.is_shaking()).is_true()
	assert_float(camera.current_power()).is_equal_approx(main.fireball_shake_strength, 0.01)
	assert_float(main.fireball_shake_strength).is_greater(main.hurt_shake_strength)
	assert_float(main.fireball_shake_strength).is_less(main.natural_20_shake_strength)


# Synergy damage shows a separate orange number; a usual hit stays white.
func test_synergy_damage_number_is_orange() -> void:
	var main: Node2D = _main()
	var normal: DamageNumber = main.show_damage_number(Vector2.ZERO, 5, false)
	var synergy: DamageNumber = main.show_damage_number(Vector2.ZERO, 7, false, true)
	assert_object(normal.current_color()).is_equal(normal.normal_color)
	assert_object(synergy.current_color()).is_equal(synergy.synergy_color)
	assert_float(synergy.synergy_color.r).is_greater(synergy.synergy_color.b)
	assert_bool(synergy.position == normal.position).is_false()


func test_failed_cast_blinks_button() -> void:
	var main: Node2D = _main()
	var bar: CastBar = (main.get_node("Hud") as Hud).cast_bar
	assert_bool(bar.is_blinking(1)).is_false()
	_press(main.get_node("Player/ManualCaster"), &"cast_2")  # Misty Step before level 3
	assert_bool(bar.is_blinking(1)).is_true()
	assert_bool(bar.is_blinking(0)).is_false()


func test_natural_20_slow_motion_then_flash_shake() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var camera: ShakeCamera = main.get_node("Player/Camera") as ShakeCamera
	var player: Player = main.get_node("Player") as Player
	player.manual_caster.natural_20.emit()
	assert_bool(main.is_slow_motion()).is_true()
	assert_bool(hud.is_flashing()).is_false()
	main.end_slow_motion()
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_bool(hud.is_flashing()).is_true()
	assert_bool(camera.is_shaking()).is_true()
	hud.advance(1.0)
	camera.advance(1.0)
	assert_bool(hud.is_flashing()).is_false()
	assert_bool(camera.is_shaking()).is_false()
	assert_vector(camera.offset).is_equal(Vector2.ZERO)


func test_no_casts_after_death() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.take_damage(1000)
	assert_int(player.manual_caster.try_cast(0)).is_equal(ManualCaster.Result.INACTIVE)
