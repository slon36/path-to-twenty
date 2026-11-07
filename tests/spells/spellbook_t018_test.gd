extends GdUnitTestSuite
## Spellbook part 1 (T-018, D-040, prototype.md §4b): the spell choice screen on level 1 (button 1)
## and level 5 (button 3); the Burning Hands cone hits the circles of enemies inside 112 px in front
## and not behind; the Lightning Bolt line; the cast die and the subclass bonuses of the new spells;
## the ogre chest and key 4 are off; the ground makes no collisions; both languages; bot flags.
## T-019 (D-041): Burning Hands is off — its tests are skipped (reason D-041); the choice screens
## and the shared cast tests use the new options (button 1: Chromatic Orb / Ice Knife / Grease).

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const MAIN_SCRIPT: GDScript = preload("res://game/main/main.gd")
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(-7000.0, -7000.0)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TranslationServer.set_locale("en")
	ManualCaster.dice_mode = ManualCaster.DiceMode.UP_ONLY


## The main scene as the game starts it: the start choice stays open.
func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Spawner") as Spawner).stop()
	return main


## A hero outside the main scene on `level` that stands still and casts nothing by itself.
func _player(level: int = 1, subclass: String = "") -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.items.set_physics_process(false)
	player.global_position = O
	if level > 1:
		player.experience.add(player.experience.thresholds[level - 2])
	assert_int(player.level).is_equal(level)
	if not subclass.is_empty():
		player.choose_subclass(subclass)
	return player


## An enemy that always fails its saves (full damage) and stands still.
func _enemy(at: Vector2, health: float = 10000.0) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	enemy.setup("giant_rat", 0.0)
	enemy.max_health = health
	enemy.health = health
	enemy.save_bonus = -100
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


func _press(action: StringName) -> InputEventAction:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	return press


# --- Choice screen ----------------------------------------------------------------------------

# Level 1: the run starts with the choice of button 1 (paused); key 2 takes Ice Knife (T-019).
func test_choice_screen_on_level_1() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var player: Player = main.get_node("Player") as Player
	var caster: ManualCaster = player.manual_caster
	assert_bool(main.is_choosing_spell()).is_true()
	assert_bool(get_tree().paused).is_true()
	assert_bool(hud.spell_choice_panel.can_process()).is_true()
	assert_int(hud.spell_choice_panel.button()).is_equal(0)
	assert_array(Array(hud.spell_choice_panel.spell_ids())).is_equal(["chromatic_orb", "ice_knife", "grease"])
	assert_bool(hud.level_up_panel.is_open()).is_false()
	hud.spell_choice_panel._unhandled_input(_press(&"cast_2"))
	assert_bool(hud.spell_choice_panel.is_open()).is_false()
	assert_bool(get_tree().paused).is_false()
	assert_bool(hud.level_up_panel.is_open()).is_false()  # level 1 has no cards
	assert_str(caster.spell_of(0)).is_equal("ice_knife")
	assert_bool(player.spell_caster.knows_manual("ice_knife")).is_true()
	assert_bool(player.spell_caster.knows_manual("chromatic_orb")).is_false()
	assert_int(caster.next_choice_button()).is_equal(-1)
	assert_bool(caster.choose_spell(0, "chromatic_orb")).is_false()  # chosen once
	hud.cast_bar.refresh()
	assert_str(hud.cast_bar.name_shown(0)).is_equal("1 · Ice Knife")


# Level 5: after the level 4 cards — the choice of button 3 instead of an automatic Fireball,
# then the level 5 cards with the chosen spell on the «Received» plaque.
func test_choice_screen_on_level_5() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var player: Player = main.get_node("Player") as Player
	hud.spell_choice_panel.choose(0)  # Chromatic Orb
	player.add_xp(player.experience.thresholds[3])  # levels 2, 3, 4, 5
	hud.level_up_panel.choose(0)  # level 2
	hud.subclass_panel.choose(0)  # level 3: Ruin
	hud.spell_choice_panel.choose(0)  # level 3: button 2 (T-021)
	hud.level_up_panel.choose(0)  # level 3
	assert_bool(hud.spell_choice_panel.is_open()).is_false()
	hud.level_up_panel.choose(0)  # level 4
	assert_int(player.level).is_equal(5)
	assert_bool(hud.spell_choice_panel.is_open()).is_true()
	assert_bool(hud.level_up_panel.is_open()).is_false()
	assert_bool(get_tree().paused).is_true()
	assert_int(hud.spell_choice_panel.button()).is_equal(2)
	assert_array(Array(hud.spell_choice_panel.spell_ids())).is_equal(
		["fireball", "lightning_bolt", "ice_storm", "vitriolic_sphere"])
	hud.spell_choice_panel.choose(1)
	assert_str(player.manual_caster.spell_of(2)).is_equal("lightning_bolt")
	assert_bool(player.spell_caster.knows_manual("lightning_bolt")).is_true()
	assert_bool(player.spell_caster.knows_manual("fireball")).is_false()
	assert_bool(hud.level_up_panel.is_open()).is_true()
	assert_str(hud.level_up_panel.reward_text()).contains("Lightning Bolt")
	assert_str(hud.level_up_panel.reward_text()).not_contains("Fireball")
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_false()


# Button 2 (level 3): T-018 had one option; T-021 gives it a choice (Misty Step / Web / Hold Person).
func test_button_2_has_a_choice_from_t021() -> void:
	var player: Player = _player(3)
	assert_bool(player.manual_caster.needs_choice(1)).is_true()
	assert_str(player.manual_caster.spell_of(1)).is_equal("misty_step")  # until the choice
	assert_int(player.manual_caster.next_choice_button()).is_equal(0)  # button 1 still waits first


# --- Burning Hands ----------------------------------------------------------------------------

func test_burning_hands_data_from_srd(_do_skip := true, _skip_reason := "D-041") -> void:
	var row: Dictionary = Data.spells["burning_hands"]
	assert_str(row["damage_dice"]).is_equal("3d6")
	assert_str(row["damage_type"]).is_equal("fire")
	assert_str(row["area"]).is_equal("cone")
	assert_float(float(row["radius_px"])).is_equal(112.0)  # 15 ft
	assert_str(row["save"]).is_equal("DEX")
	assert_str(row["circle"]).is_equal("1")
	# SRD: the width of a cone at a point equals its distance from the origin → atan(1/2).
	assert_float(rad_to_deg(ManualCaster.cone_half_angle())).is_equal_approx(26.565, 0.01)


# The cone hits circles inside 112 px in front, not behind, not to the side, not beyond reach.
func test_cone_geometry(_do_skip := true, _skip_reason := "D-041") -> void:
	var half: float = ManualCaster.cone_half_angle()
	var right: Vector2 = Vector2.RIGHT
	var cone: Callable = func(center: Vector2, radius: float) -> bool:
		return ManualCaster.cone_touches_circle(Vector2.ZERO, right, 112.0, half, center, radius)
	assert_bool(cone.call(Vector2(60.0, 0.0), 10.0)).is_true()
	assert_bool(cone.call(Vector2(120.0, 0.0), 10.0)).is_true()  # edge at 110 px
	assert_bool(cone.call(Vector2(123.0, 0.0), 10.0)).is_false()  # edge at 113 px
	assert_bool(cone.call(Vector2(-60.0, 0.0), 10.0)).is_false()  # behind
	assert_bool(cone.call(Vector2(0.0, 60.0), 10.0)).is_false()  # to the side
	assert_bool(cone.call(Vector2(80.0, 50.0), 10.0)).is_true()  # 32° off, the circle reaches in
	assert_bool(cone.call(Vector2(5.0, 0.0), 10.0)).is_true()  # over the hero


func test_burning_hands_hits_in_front_only(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	assert_bool(caster.choose_spell(0, "burning_hands")).is_true()
	var front: Enemy = _enemy(O + Vector2(70.0, 0.0))
	var behind: Enemy = _enemy(O + Vector2(-70.0, 0.0))
	var far: Enemy = _enemy(O + Vector2(300.0, 0.0))
	var hits: Array[Dictionary] = caster.burning_hands(10, UP, O, Vector2.RIGHT)
	assert_int(hits.size()).is_equal(1)
	assert_object(hits[0]["enemy"]).is_same(front)
	assert_int(hits[0]["amount"]).is_between(3, 18)
	assert_float(front.health).is_less(10000.0)
	assert_float(behind.health).is_equal(10000.0)
	assert_float(far.health).is_equal(10000.0)


# Standing: the cone turns to the nearest enemy.
func test_burning_hands_standing_aims_at_nearest_enemy(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = _player()
	_enemy(O + Vector2(0.0, 90.0))
	assert_vector(player.manual_caster.cone_direction()).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)


# A save halves the damage (rounded down) — the same roll for everyone.
func test_burning_hands_save_halves(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(0, "burning_hands")
	var fails: Enemy = _enemy(O + Vector2(60.0, -10.0))
	var saves: Enemy = _enemy(O + Vector2(60.0, 10.0))
	saves.save_bonus = 100
	var hits: Array[Dictionary] = caster.burning_hands(10, UP, O, Vector2.RIGHT)
	assert_int(hits.size()).is_equal(2)
	var full: int = hits[0]["amount"] if hits[0]["enemy"] == fails else hits[1]["amount"]
	var half: int = hits[0]["amount"] if hits[0]["enemy"] == saves else hits[1]["amount"]
	assert_int(half).is_equal(floori(full / 2.0))


# --- Lightning Bolt ---------------------------------------------------------------------------

func test_lightning_bolt_data_from_srd() -> void:
	var row: Dictionary = Data.spells["lightning_bolt"]
	assert_str(row["damage_dice"]).is_equal("8d6")
	assert_str(row["damage_type"]).is_equal("lightning")
	assert_str(row["area"]).is_equal("line")
	assert_str(row["save"]).is_equal("DEX")
	assert_str(row["circle"]).is_equal("3")
	assert_vector(ManualCaster.bolt_size()).is_equal(Vector2(750.0, 114.0))  # T-021: 100 × 15 ft


# The line goes from the hero through the nearest enemy by edge and hits every circle on it.
func test_lightning_bolt_line() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(2, "lightning_bolt")
	var near: Enemy = _enemy(O + Vector2(100.0, 0.0))
	var further: Enemy = _enemy(O + Vector2(600.0, 45.0))  # the circle touches the 76 px band
	var off: Enemy = _enemy(O + Vector2(300.0, 120.0))
	var past: Enemy = _enemy(O + Vector2(900.0, 0.0))
	var behind: Enemy = _enemy(O + Vector2(-200.0, 0.0))
	assert_vector(caster.bolt_direction(O)).is_equal_approx(Vector2.RIGHT, Vector2.ONE * 0.001)  # T-020
	assert_int(caster.bolt_line_targets(O).size()).is_equal(2)
	var hits: Array[Dictionary] = caster.lightning_bolt(10, UP, O, near.global_position)
	var hit_enemies: Array = hits.map(func(hit: Dictionary) -> Enemy: return hit["enemy"])
	assert_array(hit_enemies).contains_exactly_in_any_order([near, further])
	assert_int(hits[0]["amount"]).is_between(8, 48)
	for enemy: Enemy in [off, past, behind]:
		assert_float(enemy.health).is_equal(10000.0)


# No enemy within 750 px: no cast, no slot spent (as Fireball without a target).
func test_lightning_bolt_without_target_spends_nothing() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(2, "lightning_bolt")
	_enemy(O + Vector2(900.0, 0.0))
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.NO_TARGET)
	assert_int(caster.slots.current(3)).is_equal(1)


# --- Cast die and subclasses ------------------------------------------------------------------

# Both spells roll the cast die in plain sight; a natural 20 doubles the dice.
# T-019: Ice Knife on button 1 (its shard lands after a short flight).
func test_new_spells_roll_the_cast_die() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(0, "ice_knife")
	caster.choose_spell(2, "lightning_bolt")
	var target: Enemy = _enemy(O + Vector2(60.0, 0.0))
	for button: int in [0, 2]:
		var started: Array[String] = []
		caster.roll_started.connect(func(id: String) -> void: started.append(id), CONNECT_ONE_SHOT)
		assert_int(caster.try_cast(button)).is_equal(ManualCaster.Result.CAST)
		assert_bool(caster.is_rolling()).is_true()
		assert_array(started).is_equal([caster.spell_of(button)])
		var before: float = target.health
		caster._pending["face"] = 20
		caster.finish_roll()
		caster.advance(0.1)
		assert_float(target.health).is_less(before)
	# Natural 20: dice ×2 — the Ice Knife shard 2d10: 2–20.
	assert_bool(caster.doubles_dice(20)).is_true()
	assert_int(caster.ice_knife(20, UP, target)["hit"]).is_between(2, 20)


# Ruin: +2 fire and lightning to both new spells (direct hits).
func test_ruin_adds_2_to_new_spells() -> void:
	var player: Player = _player(5, "ruin")
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(2, "lightning_bolt")
	assert_int(player.spell_caster.damage_for("lightning_bolt").flat).is_equal(2)
	var target: Enemy = _enemy(O + Vector2(60.0, 0.0))
	var amount: int = caster.lightning_bolt(10, UP, O, target.global_position)[0]["amount"]
	assert_int(amount).is_between(10, 50)  # 8d6+2


# Fate: a cast of the new spells crits on 16 and gives the slot back.
func test_fate_crit_and_refund_on_new_spells() -> void:
	var player: Player = _player(5, "fate")
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(0, "ice_knife")
	caster.choose_spell(2, "lightning_bolt")
	_enemy(O + Vector2(60.0, 0.0))
	for button: int in [0, 2]:
		var circle: int = ManualCaster.circle_of(button)
		var before: int = caster.slots.current(circle)
		var refunded: Array[int] = []
		caster.slot_refunded.connect(func(c: int) -> void: refunded.append(c), CONNECT_ONE_SHOT)
		assert_int(caster.try_cast(button)).is_equal(ManualCaster.Result.CAST)
		assert_int(caster.slots.current(circle)).is_equal(before - 1)
		caster._pending["face"] = 16
		caster.finish_roll()
		assert_array(refunded).is_equal([circle])
		assert_int(caster.slots.current(circle)).is_equal(before)


# «+1 damage die» cards work for the chosen spells (manual: only that kind).
func test_new_spells_take_plus_one_die() -> void:
	var player: Player = _player(5)
	player.manual_caster.choose_spell(0, "ice_knife")
	player.manual_caster.choose_spell(2, "lightning_bolt")
	var caster: SpellCaster = player.spell_caster
	assert_bool(caster.can_upgrade("ice_knife", SpellCaster.UPGRADE_DICE)).is_true()
	assert_bool(caster.can_upgrade("ice_knife", SpellCaster.UPGRADE_RADIUS)).is_false()
	assert_bool(caster.upgrade("lightning_bolt", SpellCaster.UPGRADE_DICE)).is_true()
	assert_int(caster.damage_for("lightning_bolt").dice).is_equal(9)


# --- Items off --------------------------------------------------------------------------------

func test_chest_and_key_4_are_off() -> void:
	assert_bool(HeroItems.enabled()).is_false()
	for id: String in Data.items:
		assert_str(Data.items[id]["status"]).is_equal(HeroItems.STATUS_OFF)
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	hud.spell_choice_panel.choose(0)
	# T-022 (D-040): the ogre chest is back with spell scrolls; items and key 4 stay off.
	assert_object(main.drop_chest(Vector2.ZERO)).is_not_null()
	var player: Player = main.get_node("Player") as Player
	var failed: Array[int] = []
	player.items.use_failed.connect(func(reason: HeroItems.Result) -> void: failed.append(reason))
	player.items._unhandled_input(_press(HeroItems.USE_ACTION))
	assert_array(failed).is_empty()
	assert_bool(player.items.is_empty()).is_true()
	assert_bool(hud.cast_bar.item_bar.visible).is_false()
	assert_str(hud._hint_label.text).not_contains(tr("UI_HINT_ITEM"))


# --- Ground -----------------------------------------------------------------------------------

# The ground is drawing only: no bodies, no areas, no Dice rolls; same seed — same landmarks.
func test_ground_makes_no_collisions() -> void:
	var main: Node2D = _main()
	var ground: Ground = main.get_node("Ground") as Ground
	assert_object(ground).is_not_null()
	assert_bool((ground as Node) is CollisionObject2D).is_false()
	assert_int(ground.find_children("*", "CollisionObject2D", true, false).size()).is_equal(0)
	assert_int(ground.find_children("*", "CollisionShape2D", true, false).size()).is_equal(0)
	assert_int(ground.get_child_count()).is_equal(0)
	assert_int(ground.run_seed).is_equal(main.run_seed)
	# Landmarks come from the cosmetic hash, not from Dice: drawing changes no run roll.
	Dice.set_seed(77)
	var expected: int = Dice.d20()
	Dice.set_seed(77)
	ground.queue_redraw()
	await get_tree().process_frame
	assert_int(Dice.d20()).is_equal(expected)
	assert_int(Ground.cell_hash(3, -4, 9)).is_equal(Ground.cell_hash(3, -4, 9))
	assert_int(Ground.cell_hash(3, -4, 9)).is_not_equal(Ground.cell_hash(3, -4, 10))
	# Landmarks are fainter than enemies (game-bible §8) and exist but are rare.
	assert_float(ground.landmark_alpha).is_less(0.5)
	var found: int = 0
	for x: int in 20:
		for y: int in 20:
			if ground.landmark_at(Vector2i(x, y)) != Ground.Landmark.NONE:
				found += 1
	assert_int(found).is_between(20, 120)


# The drawn area follows the hero: moving one tile moves the pattern.
func test_ground_follows_the_hero() -> void:
	var ground: Ground = auto_free(Ground.new()) as Ground
	ground.set_center(Vector2.ZERO)
	assert_vector(Vector2(ground.center_cell())).is_equal(Vector2.ZERO)
	ground.set_center(Vector2(ground.tile_size * 2.5, -ground.tile_size * 0.5))
	assert_vector(Vector2(ground.center_cell())).is_equal(Vector2(2.0, -1.0))


# --- Texts and bot ----------------------------------------------------------------------------

func test_texts_en_and_ru() -> void:
	var main: Node2D = _main()
	var panel: SpellChoicePanel = (main.get_node("Hud") as Hud).spell_choice_panel
	TranslationServer.set_locale("en")
	panel.open(1, 0, ManualCaster.options(0))
	var en: PackedStringArray = panel.texts()
	assert_str(en[0]).is_equal("Level 1! Choose the spell for button 1")
	assert_array(Array(en)).contains(["Chromatic Orb", "Ice Knife", "Grease"])
	TranslationServer.set_locale("ru")
	await get_tree().process_frame
	var ru: PackedStringArray = panel.texts()
	assert_str(ru[0]).is_equal("Уровень 1! Выберите заклинание для кнопки 1")
	assert_array(Array(ru)).contains(["Цветной шар", "Ледяной кинжал", "Скольжение"])
	panel.open(5, 2, ManualCaster.options(2))
	assert_array(Array(panel.texts())).contains(["Огненный шар", "Молния", "Ледяная буря", "Едкая сфера"])
	for id: String in ["thunderwave", "burning_hands", "fireball", "lightning_bolt"]:
		for suffix: String in ["_NAME", "_ROLE", "_DESC"]:
			var key: String = "SPELL_%s%s" % [id.to_upper(), suffix]
			TranslationServer.set_locale("en")
			var text_en: String = tr(key)
			TranslationServer.set_locale("ru")
			var text_ru: String = tr(key)
			assert_str(text_en).override_failure_message("no en for %s" % key).is_not_equal(key)
			assert_str(text_ru).override_failure_message("no ru for %s" % key).is_not_equal(key)
			assert_str(text_ru).is_not_equal(text_en)
	var reward: Dictionary = {"key": "UI_REWARD_SPELL", "args": ["SPELL_LIGHTNING_BOLT_NAME"], "tr_args": true}
	assert_str(CardText.reward_line(reward)).contains("Молния")
	TranslationServer.set_locale("en")
	assert_str(CardText.reward_line(reward)).is_equal("Received: Lightning Bolt learned")
	panel.choose(0)


func test_bot_spell_flags() -> void:
	assert_str(MAIN_SCRIPT.spell_from_args(["--bot"], 0)).is_equal("chromatic_orb")
	assert_str(MAIN_SCRIPT.spell_from_args(["--bot"], 2)).is_equal("fireball")
	assert_str(MAIN_SCRIPT.spell_from_args(["--key1=ice_knife"], 0)).is_equal("ice_knife")
	assert_str(MAIN_SCRIPT.spell_from_args(["--key3=lightning_bolt"], 2)).is_equal("lightning_bolt")
	assert_str(MAIN_SCRIPT.spell_from_args(["--key3=lightning_bolt"], 0)).is_equal("chromatic_orb")


func test_damage_sources_of_new_spells() -> void:
	assert_bool(DamageStats.SOURCES.has("burning_hands")).is_true()
	assert_bool(DamageStats.SOURCES.has("lightning_bolt")).is_true()
	var player: Player = _player(5)
	player.manual_caster.choose_spell(2, "lightning_bolt")
	var stats: DamageStats = DamageStats.new()
	var target: Enemy = _enemy(O + Vector2(100.0, 0.0))
	stats.watch(target)
	player.manual_caster.lightning_bolt(10, UP, O, target.global_position)
	assert_int(stats.by_source("lightning_bolt")).is_greater(0)
	assert_int(stats.by_source("other")).is_equal(0)
