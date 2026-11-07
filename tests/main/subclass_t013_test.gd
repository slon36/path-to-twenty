extends GdUnitTestSuite
## Subclass choice (T-013, D-034): (а) the choice screen on level 3, before the cards;
## (б) Ruin +2 only to direct hits, not to Burning ticks and not to the Shocking Grasp aura;
## (в) Fate: crit on 16–20 only for manual casts, auto attacks untouched; (г) a Fate crit gives
## the slot back; (д) circle 1 recharge 12 s for Fate, 15 s for Ruin; (е) 16–19 — purple effect
## without a time scale change, 20 — slow motion; (ж) light blue outline under Shocked;
## (з) texts in en and ru. Also: the bot flag --subclass, the HUD badge.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const FRAME: float = 1.0 / 60.0
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
const BOTH: ManualCaster.DiceMode = ManualCaster.DiceMode.BOTH_WAYS
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(9000.0, -9000.0)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TranslationServer.set_locale("en")
	ManualCaster.dice_mode = ManualCaster.DiceMode.UP_ONLY


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	(main.get_node("Spawner") as Spawner).stop()
	return main


## A hero outside the main scene at level 3 with a subclass; its processes are stopped.
func _player(subclass: String = "") -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.global_position = O
	player.experience.add(player.experience.thresholds[1])  # level 3
	assert_int(player.level).is_equal(3)
	if not subclass.is_empty():
		player.choose_subclass(subclass)
	return player


func _rat(at: Vector2, health: float = 1000.0) -> Enemy:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	rat.setup("giant_rat", 0.0)
	rat.max_health = health
	rat.health = health
	rat.set_physics_process(false)
	add_child(rat)
	rat.global_position = at
	return rat


## Casts button 1 and reveals `face` at once. T-019: its default spell is Chromatic Orb (D-041),
## which needs an enemy to aim at — a sturdy rat next to the hero.
func _cast_with_face(caster: ManualCaster, face: int) -> void:
	if SpellCaster.nearest_enemy(get_tree(), caster.hero.global_position) == null:
		_rat(caster.hero.global_position + Vector2(60.0, 0.0), 1000000.0)
	assert_int(caster.try_cast(0)).is_equal(ManualCaster.Result.CAST)
	caster._pending["face"] = face
	caster.finish_roll()


# (а) Level 3: the subclass screen first (paused, no cards yet), the level 3 cards after it.
func test_choice_screen_on_level_3_before_cards() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.add_xp(10)  # level 2: the usual cards, no subclass screen
	assert_bool(hud.subclass_panel.is_open()).is_false()
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_false()
	player.add_xp(15)  # level 3
	assert_int(player.level).is_equal(3)
	assert_bool(get_tree().paused).is_true()
	assert_bool(main.is_choosing_subclass()).is_true()
	assert_bool(hud.level_up_panel.is_open()).is_false()
	assert_int(hud.subclass_panel.card_count()).is_equal(2)
	assert_bool(hud.subclass_panel.can_process()).is_true()
	assert_str(hud.subclass_shown()).is_equal("")
	# Key 2 takes Fate.
	var press: InputEventAction = InputEventAction.new()
	press.action = &"cast_2"
	press.pressed = true
	hud.subclass_panel._unhandled_input(press)
	assert_str(player.subclass).is_equal("fate")
	assert_bool(hud.subclass_panel.is_open()).is_false()
	# T-021: then the spell of button 2, then the cards.
	assert_bool(hud.spell_choice_panel.is_open()).is_true()
	hud.spell_choice_panel.choose(0)
	assert_bool(hud.level_up_panel.is_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_str(hud.level_up_panel._title_label.text).is_equal(tr("UI_LEVEL_UP_TITLE") % 3)
	assert_str(hud.level_up_panel.reward_text()).contains("Fate")
	assert_str(hud.subclass_shown()).is_equal("fate")
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_false()


# (а) Several levels at once: 2 cards, then the subclass, then 3 and 4 cards; a second choice
# is never offered.
func test_choice_between_level_2_and_4_cards() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.add_xp(50)  # levels 2, 3, 4
	assert_bool(hud.level_up_panel.is_open()).is_true()
	hud.level_up_panel.choose(0)  # level 2
	assert_bool(hud.subclass_panel.is_open()).is_true()
	hud.subclass_panel.choose(0)  # Ruin
	hud.spell_choice_panel.choose(0)  # T-021: button 2
	assert_str(hud.level_up_panel.reward_text()).contains("Ruin")
	hud.level_up_panel.choose(0)  # level 3
	assert_bool(hud.subclass_panel.is_open()).is_false()
	assert_str(hud.level_up_panel.reward_text()).contains("Intelligence")
	hud.level_up_panel.choose(0)  # level 4
	assert_bool(get_tree().paused).is_false()
	assert_dict(player.choose_subclass("fate")).is_empty()
	assert_str(player.subclass).is_equal("ruin")
	assert_str(hud.subclass_shown()).is_equal("ruin")


func test_bot_subclass_flag() -> void:
	var script: GDScript = load("res://game/main/main.gd") as GDScript
	assert_str(script.subclass_from_args(["--bot"])).is_equal("ruin")
	assert_str(script.subclass_from_args(["--bot", "--subclass=fate"])).is_equal("fate")
	assert_str(script.subclass_from_args(["--bot", "--subclass=ruin"])).is_equal("ruin")


func test_subclasses_csv() -> void:
	assert_array(Data.subclasses.keys()).contains_exactly(["ruin", "fate"])
	assert_dict(Data.subclasses["ruin"]["effect_params"]).is_equal({"fire_lightning_flat": 2})
	assert_dict(Data.subclasses["fate"]["effect_params"]).is_equal(
		{"cast_crit_from": 16, "crit_refunds_slot": true, "slot1_recharge_s": 12})


# (б) Ruin: +2 to direct fire hits (Fire Bolt, Scorching Ray, Fireball, the Thunderwave synergy);
# Burning ticks and the Shocking Grasp aura stay without it.
func test_ruin_bonus_only_direct_hits() -> void:
	var player: Player = _player("ruin")
	var caster: SpellCaster = player.spell_caster
	assert_int(caster.damage_for("fire_bolt").flat).is_equal(2)
	assert_int(caster.damage_for("scorching_ray").flat).is_equal(2)
	assert_int(caster.damage_for("fireball").flat).is_equal(2)
	assert_str(player.manual_caster.synergy_dice("2d6").to_text()).is_equal("2d6+2")
	assert_int(caster.damage_for("shocking_grasp").flat).is_equal(0)
	# Burning tick: 1 damage, not 1 + 2.
	caster.world = self
	caster.learn("scorching_ray")
	var rat: Enemy = _rat(O + Vector2(60.0, 0.0))
	var amounts: Array[int] = []
	rat.damaged.connect(func(_e: Enemy, a: int, _c: bool, _s: Enemy.HitStyle) -> void: amounts.append(a))
	var rays: Array[Projectile] = caster.cast("scorching_ray", rat)
	rays[0].strike(rat)
	for ray: Projectile in rays:
		if not ray.is_spent():
			ray.queue_free()
	assert_int(amounts.size()).is_equal(1)
	assert_int(amounts[0]).is_greater_equal(4)  # 2d6+2
	assert_bool(rat.is_burning()).is_true()
	rat.tick_status(1.0)
	assert_int(amounts.size()).is_equal(2)
	assert_int(amounts[1]).is_equal(1)
	# The aura: every hit is 1d8 (crit 2d8) — no +2.
	caster.learn("shocking_grasp")
	var near: Enemy = _rat(O + Vector2(30.0, 0.0))
	for i: int in 40:
		for hit: Dictionary in caster.pulse("shocking_grasp"):
			assert_int(hit["amount"]).is_between(1, 16 if hit["is_crit"] else 8)
	near.remove_from_group(Enemy.GROUP)
	rat.remove_from_group(Enemy.GROUP)


# (в) Fate: manual casts crit on 16–20 (dice ×2, the crit replaces the face multiplier in both
# modes); 15 and below as before. Ruin keeps the crit on 20 only.
func test_fate_crit_range_manual_only() -> void:
	var fate: ManualCaster = _player("fate").manual_caster
	var ruin: ManualCaster = _player("ruin").manual_caster
	for face: int in range(1, 21):
		assert_bool(fate.is_crit(face)).override_failure_message("fate %d" % face).is_equal(face >= 16)
		assert_bool(ruin.is_crit(face)).override_failure_message("ruin %d" % face).is_equal(face == 20)
	for face: int in [16, 17, 18, 19, 20]:
		assert_float(fate.multiplier(face, UP)).is_equal(1.0)
		assert_float(fate.multiplier(face, BOTH)).is_equal(1.0)
	assert_float(fate.multiplier(15, UP)).is_equal_approx(1.1, 0.0001)
	assert_float(ruin.multiplier(17, UP)).is_equal_approx(1.1, 0.0001)
	# 2d8 doubled on 16: 4d8 — the same roll as Dice.roll(4, 8).
	var damage: DamageDice = DamageDice.parse("2d8")
	for seed_value: int in 20:
		Dice.set_seed(seed_value)
		var expected: int = Dice.roll(4, 8, 0)
		Dice.set_seed(seed_value)
		assert_int(fate.roll_damage(damage, 16, UP)).is_equal(expected)
		Dice.set_seed(seed_value)
		assert_int(fate.roll_damage(damage, 16, BOTH)).is_equal(expected)


# (в) Auto attacks under Fate: no bonus, and a crit only on a natural 20 of their own d20.
func test_fate_does_not_touch_auto_attacks() -> void:
	var player: Player = _player("fate")
	var caster: SpellCaster = player.spell_caster
	assert_int(caster.damage_for("fire_bolt").flat).is_equal(0)
	var damage: DamageDice = caster.damage_for("fire_bolt")
	var crits: int = 0
	for seed_value: int in 400:
		Dice.set_seed(seed_value)
		var face: int = Dice.d20()
		Dice.set_seed(seed_value)
		var hit: Dictionary = damage.roll_hit(true)
		assert_bool(hit["is_crit"]).override_failure_message("seed %d face %d" % [seed_value, face]) \
			.is_equal(face == 20)
		if face >= 16 and face < 20:
			assert_bool(hit["is_crit"]).is_false()
		crits += 1 if hit["is_crit"] else 0
	assert_int(crits).is_greater(0)


# (г) A Fate crit gives the spent slot back at once: 16–19 and a natural 20; 15 does not.
func test_fate_crit_refunds_slot() -> void:
	var player: Player = _player("fate")
	var caster: ManualCaster = player.manual_caster
	var refunded: Array[int] = []
	caster.slot_refunded.connect(func(circle: int) -> void: refunded.append(circle))
	assert_int(player.spell_slots.current(1)).is_equal(2)
	_cast_with_face(caster, 16)
	assert_int(player.spell_slots.current(1)).is_equal(2)
	assert_array(refunded).is_equal([1])
	_cast_with_face(caster, 20)
	assert_int(player.spell_slots.current(1)).is_equal(2)
	assert_array(refunded).is_equal([1, 1])
	_cast_with_face(caster, 15)
	assert_int(player.spell_slots.current(1)).is_equal(1)
	assert_array(refunded).is_equal([1, 1])
	# Never above the maximum.
	player.spell_slots.refund(1)
	player.spell_slots.refund(1)
	assert_int(player.spell_slots.current(1)).is_equal(2)


func test_ruin_crit_keeps_slot_spent() -> void:
	var player: Player = _player("ruin")
	_cast_with_face(player.manual_caster, 20)
	assert_int(player.spell_slots.current(1)).is_equal(1)


# (г) In the main scene the refunded slot is full again and its pips flash.
func test_refunded_slot_flashes_in_hud() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.choose_subclass("fate")
	_cast_with_face(player.manual_caster, 18)
	hud.cast_bar.refresh()
	assert_str(hud.cast_bar.slots_shown(0)).is_equal("●●")
	assert_bool(hud.cast_bar.is_slot_flashing(0)).is_true()
	assert_bool(hud.cast_bar.is_slot_flashing(2)).is_false()


# (д) Circle 1 recharge: 12 s for Fate, 15 s for Ruin; circles 2 and 3 unchanged.
func test_circle_1_recharge_by_subclass() -> void:
	for pair: Array in [["fate", 12.0], ["ruin", 15.0]]:
		var player: Player = _player(pair[0])
		var slots: SpellSlots = player.spell_slots
		var seconds: float = pair[1]
		assert_float(slots.recharge_seconds[0]).is_equal(seconds)
		assert_float(slots.recharge_seconds[1]).is_equal(20.0)
		assert_bool(slots.spend(1)).is_true()
		slots.advance(seconds - 0.1)
		assert_int(slots.current(1)).override_failure_message(pair[0]).is_equal(1)
		slots.advance(0.2)
		assert_int(slots.current(1)).override_failure_message(pair[0]).is_equal(2)


# (е) Fate crit 16–19: purple die and a purple wave, the time scale stays 1 and the world in
# colour; a natural 20: the slow motion and the grey world (D-033).
func test_fate_crit_purple_without_slow_motion() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var caster: ManualCaster = player.manual_caster
	var effects: Node2D = main.get_node("Effects") as Node2D
	player.choose_subclass("fate")
	var fate_faces: Array[int] = []
	caster.fate_crit.connect(func(face: int) -> void: fate_faces.append(face))
	for face: int in [16, 17, 18, 19]:
		_cast_with_face(caster, face)
		assert_float(Engine.time_scale).is_equal(1.0)
		assert_bool(main.is_slow_motion()).is_false()
		assert_bool(main.is_world_grey()).is_false()
		assert_bool(caster.die().is_fate).is_true()
		assert_bool(caster.die().is_nat20).is_false()
		var purple: Array[Node] = effects.get_children().filter(func(n: Node) -> bool:
			# T-015: the hero's effects are drawn at player_effect_alpha.
			return n is FadeRing and (n as FadeRing).color == Color(caster.fate_color, caster.fate_color.a * caster.player_effect_alpha))
		assert_int(purple.size()).is_greater_equal(1)
	assert_array(fate_faces).is_equal([16, 17, 18, 19])
	_cast_with_face(caster, 20)
	assert_bool(caster.die().is_nat20).is_true()
	assert_bool(caster.die().is_fate).is_false()
	assert_float(Engine.time_scale).is_equal_approx(0.2, 0.0001)
	assert_bool(main.is_world_grey()).is_true()
	assert_array(fate_faces).is_equal([16, 17, 18, 19])
	main.end_slow_motion()


# (е) Without Fate a 16–19 is an ordinary face: no purple, no crit.
func test_ruin_16_to_19_is_plain() -> void:
	var player: Player = _player("ruin")
	var caster: ManualCaster = player.manual_caster
	_cast_with_face(caster, 17)
	assert_bool(caster.die().is_fate).is_false()
	assert_bool(caster.is_fate_crit(17)).is_false()


# (ж) Shocked: a light blue outline while it lasts (outside the Burning one), gone after.
func test_shocked_light_blue_outline() -> void:
	var rat: Enemy = _rat(O)
	assert_array(rat.outline_colors()).is_equal([rat.outline_color])
	rat.apply_shocked(0.6)
	assert_array(rat.outline_colors()).is_equal([rat.outline_color, rat.shocked_outline_color])
	rat.apply_burning(1, 3.0)
	assert_array(rat.outline_colors()).is_equal([rat.burning_outline_color, rat.shocked_outline_color])
	rat.tick_status(0.7)
	assert_bool(rat.is_shocked()).is_false()
	assert_array(rat.outline_colors()).is_equal([rat.burning_outline_color])
	assert_float(rat.shocked_outline_color.b).is_greater(0.9)  # light blue
	rat.remove_from_group(Enemy.GROUP)


# (ж) Shocking Grasp makes its targets Shocked, so they get the outline.
func test_shocking_grasp_target_gets_outline() -> void:
	var player: Player = _player()
	var caster: SpellCaster = player.spell_caster
	caster.learn("shocking_grasp")
	var rat: Enemy = _rat(O + Vector2(30.0, 0.0))
	caster.pulse("shocking_grasp")
	assert_array(rat.outline_colors()).contains([rat.shocked_outline_color])
	rat.remove_from_group(Enemy.GROUP)


# (з) Names and phrases of both subclasses in en and ru; the choice screen in Russian.
func test_texts_en_and_ru() -> void:
	var expected: Dictionary = {
		"en": ["Ruin", "Steady heavy damage: +2 to fire and lightning", "Fate",
			"Bend the fate of the die: crit on 16–20, a crit returns the slot"],
		"ru": ["Разрушение", "Ровный мощный урон: +2 к огню и молнии", "Судьба",
			"Управляй судьбой кубика: крит на 16–20, крит возвращает ячейку"],
	}
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		var texts: Array = expected[locale]
		assert_str(tr("SUBCLASS_RUIN_NAME")).is_equal(texts[0])
		assert_str(tr("SUBCLASS_RUIN_DESC")).is_equal(texts[1])
		assert_str(tr("SUBCLASS_FATE_NAME")).is_equal(texts[2])
		assert_str(tr("SUBCLASS_FATE_DESC")).is_equal(texts[3])
		for key: String in ["UI_SUBCLASS_TITLE", "UI_SUBCLASS_HINT", "UI_REWARD_FATE"]:
			assert_str(tr(key)).is_not_equal(key)
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	TranslationServer.set_locale("ru")
	player.add_xp(25)
	hud.level_up_panel.choose(0)  # level 2
	var shown: PackedStringArray = hud.subclass_panel.texts()
	assert_str(shown[0]).is_equal("Уровень 3! Выберите подкласс")
	assert_array(Array(shown)).contains(["Разрушение", "Судьба", "Нажмите на карточку или 1 / 2"])
	hud.subclass_panel.choose(1)
	hud.spell_choice_panel.choose(0)  # T-021: button 2
	assert_str(hud.level_up_panel.reward_text()).starts_with(
		"Получено: подкласс Судьба (касты критуют на 16–20, крит возвращает ячейку)")


# Bot --auto-cast (measuring flag): button 1 only with an enemy to hit and a slot
# (T-019: the default of button 1 is Chromatic Orb — «by readiness» when there is a target).
func test_bot_auto_cast_thunderwave() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	assert_bool(main.auto_cast).is_false()  # off without the flag
	assert_array(main.bot_auto_cast()).is_empty()  # nobody close
	var rat: Enemy = _rat(player.global_position + Vector2(60.0, 0.0))
	assert_array(main.bot_auto_cast()).is_equal([0])
	assert_int(player.spell_slots.current(1)).is_equal(1)
	assert_array(main.bot_auto_cast()).is_empty()  # the die is rolling
	rat.remove_from_group(Enemy.GROUP)
