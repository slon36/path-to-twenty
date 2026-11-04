extends GdUnitTestSuite
## Damage numbers (T-004): white normal, bigger yellow crit, rise and fade in ~0.6 s.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")


func test_normal_and_crit_look_different() -> void:
	var normal: DamageNumber = auto_free(DamageNumber.new()) as DamageNumber
	var crit: DamageNumber = auto_free(DamageNumber.new()) as DamageNumber
	normal.setup(5, false)
	crit.setup(12, true)
	assert_object(normal.current_color()).is_equal(Color(1.0, 1.0, 1.0))
	assert_object(crit.current_color()).is_equal(crit.crit_color)
	assert_float(crit.current_color().b).is_less(0.5)  # yellow, not white
	assert_int(crit.current_font_size()).is_greater(normal.current_font_size())


func test_rises_fades_and_disappears_in_0_6_seconds() -> void:
	var number: DamageNumber = DamageNumber.new()
	number.position = Vector2(10.0, 50.0)
	add_child(number)
	number.set_process(false)
	number.advance(0.3)
	assert_float(number.position.y).is_less(50.0)
	assert_float(number.modulate.a).is_between(0.1, 0.99)
	assert_bool(number.is_queued_for_deletion()).is_false()
	number.advance(0.31)
	assert_bool(number.is_queued_for_deletion()).is_true()
	await await_idle_frame()
	assert_bool(is_instance_valid(number)).is_false()


func test_main_shows_number_when_spawned_enemy_is_hit() -> void:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var effects: Node2D = main.get_node("Effects") as Node2D
	var rat: Enemy = spawner.spawn("giant_rat")
	rat.take_damage(3, true)
	assert_int(effects.get_child_count()).is_equal(1)
	var number: DamageNumber = effects.get_child(0) as DamageNumber
	assert_int(number.amount).is_equal(3)
	assert_bool(number.is_crit).is_true()
