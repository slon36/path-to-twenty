extends GdUnitTestSuite
## Staff of Power and Retributive Strike (T-017, D-039, prototype.md §4a): damage taken ×0.84,
## rounded down, at least 1; a hold shorter than 1 s does nothing; the blast is 4 × charges with
## half on a saved DEX throw; d20 1–10 hurts the hero by 10, 20 doubles the damage and makes the
## golden world; after the blast the staff and its passive are gone; no cast die, Fate or Ruin.
## Also: no DM Roll charges, half charges, the HUD row in both languages, sound, bot and log lines.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const OGRE_SCENE: PackedScene = preload("res://game/enemies/ogre.tscn")
const STAFF: String = HeroItems.STAFF
const WAND: String = HeroItems.WAND
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(9000.0, -9000.0)


func before_test() -> void:
	Sound.reset_counts()
	Sound.set_muted(false)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TranslationServer.set_locale("en")
	Input.action_release(HeroItems.USE_ACTION)
	Sound.reset_counts()


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Spawner") as Spawner).stop()
	return main


## A hero outside the main scene that stands still and casts nothing.
func _player(at: Vector2 = O) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.items.set_physics_process(false)
	player.max_health = 1000
	player.reset_health()
	player.global_position = at
	return player


func _enemy(at: Vector2, health: float = 1000.0, save_bonus: int = -100, scene: PackedScene = ENEMY_SCENE,
		id: String = "giant_rat") -> Enemy:
	var enemy: Enemy = auto_free(scene.instantiate()) as Enemy
	enemy.setup(id, 0.0)
	enemy.max_health = health
	enemy.health = health
	enemy.save_bonus = save_bonus
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


# --- Passive ×0.84 ----------------------------------------------------------------------------

func test_items_csv_staff_numbers() -> void:
	assert_int(HeroItems.max_charges(STAFF)).is_equal(20)
	assert_int(HeroItems.staff_damage_percent()).is_equal(84)
	assert_int(HeroItems.staff_reduction_percent()).is_equal(16)
	assert_float(HeroItems.hold_seconds()).is_equal(1.0)
	assert_float(HeroItems.retribution_radius()).is_equal(225.0)
	assert_int(HeroItems.save_dc(STAFF)).is_equal(17)
	assert_str(Data.items[STAFF]["regain"]).is_equal("none")


func test_damage_taken_084_rounded_down_at_least_1() -> void:
	var cases: Dictionary[int, int] = {1: 1, 2: 1, 3: 2, 5: 4, 7: 5, 10: 8, 25: 21, 50: 42, 100: 84}
	for amount: int in cases:
		assert_int(HeroItems.reduced_damage(amount)).override_failure_message(str(amount)).is_equal(cases[amount])
	assert_int(HeroItems.reduced_damage(0)).is_equal(0)


func test_hero_with_staff_loses_less() -> void:
	var player: Player = _player()
	player.take_damage(10)
	assert_int(player.health).is_equal(990)
	player.items.add_item(STAFF)
	player.take_damage(10)
	assert_int(player.health).is_equal(982)
	player.take_damage(1)
	assert_int(player.health).is_equal(981)
	assert_int(player.damage_taken_total).is_equal(19)


# --immortal counts the health the hero would have lost (after the staff), health stays.
func test_immortal_counts_would_be_damage() -> void:
	var player: Player = _player()
	player.immortal = true
	player.items.add_item(STAFF)
	player.take_damage(25)
	player.take_damage(3)
	assert_int(player.health).is_equal(1000)
	assert_int(player.damage_taken_total).is_equal(23)


# --- Hold -------------------------------------------------------------------------------------

func test_hold_shorter_than_1_s_does_not_break() -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	items.add_item(STAFF)
	var rat: Enemy = _enemy(O + Vector2(100.0, 0.0))
	assert_int(items.begin_hold()).is_equal(HeroItems.Result.USED)
	assert_bool(items.is_holding()).is_true()
	items.advance(0.5)
	assert_float(items.hold_progress()).is_equal_approx(0.5, 0.001)
	items.advance(0.45)
	items.cancel_hold()
	assert_bool(items.is_holding()).is_false()
	items.advance(2.0)
	assert_bool(items.has_item(STAFF)).is_true()
	assert_int(items.charges(STAFF)).is_equal(20)
	assert_bool(items.is_rolling()).is_false()
	assert_float(rat.health).is_equal(1000.0)


# The key: released early in the main scene — nothing; held 1 s — the staff breaks.
func test_key_4_hold_in_the_main_scene() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var items: HeroItems = player.items
	items.add_item(STAFF)
	Input.action_press(HeroItems.USE_ACTION)
	items.press_use(true)
	assert_bool(items.is_holding()).is_true()
	Input.action_release(HeroItems.USE_ACTION)
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert_bool(items.is_holding()).is_false()
	assert_bool(items.has_item(STAFF)).is_true()
	Input.action_press(HeroItems.USE_ACTION)
	items.press_use(true)
	for i: int in 70:
		await get_tree().physics_frame
	assert_bool(items.has_item(STAFF)).is_false()
	assert_bool(items.is_rolling() or items.die().visible).is_true()
	main.end_slow_motion()


# Without the staff a hold does not start; with only the staff a press does not blink.
func test_press_without_staff_and_with_only_staff() -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	var fails: Array[int] = []
	items.use_failed.connect(func(reason: HeroItems.Result) -> void: fails.append(reason))
	assert_int(items.begin_hold()).is_equal(HeroItems.Result.NO_ITEM)
	items.press_use()
	assert_array(fails).is_equal([HeroItems.Result.NO_ITEM])
	items.add_item(STAFF)
	items.press_use()
	assert_array(fails).has_size(1)
	assert_bool(items.is_holding()).is_true()


# --- Retributive Strike -----------------------------------------------------------------------

func test_full_hold_breaks_and_blasts_4_x_charges() -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	items.add_item(STAFF)
	var near: Enemy = _enemy(O + Vector2(150.0, 0.0))
	var edge: Enemy = _enemy(O + Vector2(0.0, 225.0 + near.radius - 1.0))
	var far: Enemy = _enemy(O + Vector2(-400.0, 0.0))
	items.begin_hold()
	items.advance(1.0)
	assert_bool(items.has_item(STAFF)).is_false()
	assert_int(items.damage_after_staff(10)).is_equal(10)  # the passive is gone
	assert_bool(items.is_rolling()).is_true()
	assert_bool(items.die().is_rolling()).is_true()
	var result: Dictionary = items.resolve_retribution(15, 20)
	assert_int(result["amount"]).is_equal(80)
	assert_int((result["hits"] as Array).size()).is_equal(2)
	assert_float(near.health).is_equal(920.0)
	assert_float(edge.health).is_equal(920.0)
	assert_float(far.health).is_equal(1000.0)


func test_blast_follows_the_charges_and_halves_on_a_save() -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	var failed: Enemy = _enemy(O + Vector2(100.0, 0.0), 1000.0, -100)
	var saved: Enemy = _enemy(O + Vector2(-100.0, 0.0), 1000.0, 100)
	items.resolve_retribution(12, 7)
	assert_float(failed.health).is_equal(1000.0 - 28.0)
	assert_float(saved.health).is_equal(1000.0 - 14.0)
	items.resolve_retribution(12, 9)  # 36 → half 18
	assert_float(saved.health).is_equal(1000.0 - 14.0 - 18.0)


func test_half_identified_staff_has_10_charges_and_no_dm_roll_charges() -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	assert_int(items.add_item(STAFF, true)).is_equal(10)
	assert_dict(items.regain_on_dm_roll()).is_empty()
	assert_int(items.charges(STAFF)).is_equal(10)


func test_faces_1_to_10_hurt_the_hero_by_10() -> void:
	for face: int in [1, 5, 10]:
		var player: Player = _player(O + Vector2(0.0, 3000.0 * face))
		player.items.add_item(STAFF)
		player.items.break_staff()
		var result: Dictionary = player.items.resolve_retribution(face, 20)
		assert_int(result["self_damage"]).is_equal(10)
		assert_int(player.health).override_failure_message(str(face)).is_equal(990)  # not ×0.84
	for face: int in [11, 19]:
		var player: Player = _player(O + Vector2(3000.0, 3000.0 * face))
		var result: Dictionary = player.items.resolve_retribution(face, 20)
		assert_int(result["self_damage"]).is_equal(0)
		assert_int(player.health).is_equal(1000)


func test_natural_20_doubles_and_makes_the_golden_world() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var items: HeroItems = player.items
	var rat: Enemy = _enemy(player.global_position + Vector2(100.0, 0.0))
	items.add_item(STAFF)
	items.break_staff()
	var result: Dictionary = items.resolve_retribution(20, 20)
	assert_int(result["amount"]).is_equal(160)
	assert_int(result["self_damage"]).is_equal(0)
	assert_float(rat.health).is_equal(840.0)
	assert_bool(main.is_slow_motion()).is_true()
	assert_bool(main.is_world_grey()).is_true()
	assert_int(Sound.request_count(&"retribution")).is_equal(0)  # only the natural 20 sound
	main.end_slow_motion()
	assert_int(Sound.request_count(&"natural_20")).is_equal(1)


# The die finishes by itself: hold 1 s, then the roll time — the strike went off, loud.
func test_strike_after_the_die_is_loud_and_counts_as_item_staff() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var items: HeroItems = player.items
	items.set_physics_process(false)
	player.immortal = true
	var rat: Enemy = _enemy(player.global_position + Vector2(100.0, 0.0), 100000.0)
	var stats: DamageStats = DamageStats.new()
	stats.watch(rat)
	var faces: Array[int] = []
	items.retribution.connect(func(face: int, _a: int, _h: int, _s: int, _c: Vector2, _r: float) -> void:
		faces.append(face))
	items.add_item(STAFF)
	items.begin_hold()
	items.advance(1.0)
	assert_int(Sound.request_count(&"cast_roll")).is_greater(0)
	items.advance(items.last_roll_seconds + 0.01)
	assert_array(faces).has_size(1)
	assert_bool(items.is_rolling()).is_false()
	assert_int(stats.by_source("item_staff")).is_equal(roundi(100000.0 - rat.health))
	assert_int(stats.by_source("item_staff")).is_greater(0)
	assert_bool(DamageStats.SOURCES.has("item_staff")).is_true()
	if not Dice.is_nat20(faces[0]):
		assert_int(Sound.request_count(&"retribution")).is_equal(1)
	assert_int(Sound.tier_of(&"retribution")).is_equal(Sound.Tier.LOUD)
	await get_tree().process_frame
	var rings: Array[Node] = (main.get_node("Effects") as Node).get_children().filter(
		func(node: Node) -> bool: return node is FadeRing and (node as FadeRing).radius_to == 225.0)
	var gold_rings: Array[Node] = (main.get_node("GoldLayer/GoldEffects") as Node).get_children().filter(
		func(node: Node) -> bool: return node is FadeRing)
	assert_int(rings.size() + gold_rings.size()).is_greater_equal(2)
	main.end_slow_motion()


# The ogre, the boss totems and the boss take the blast too (a shielded boss blocks as usual).
func test_ogre_and_totems_take_the_blast() -> void:
	var player: Player = _player()
	var ogre: Enemy = _enemy(O + Vector2(120.0, 0.0), 1000.0, -100, OGRE_SCENE, "ogre")
	var result: Dictionary = player.items.resolve_retribution(15, 20)
	assert_int((result["hits"] as Array).size()).is_equal(1)
	assert_float(ogre.health).is_equal(920.0)


# D-039: an item is not a cast — no cast die, no Fate crit, no Ruin +2.
func test_strike_has_no_cast_die_fate_or_ruin() -> void:
	var subclasses: PackedStringArray = ["ruin", "fate"]
	for i: int in subclasses.size():
		var at: Vector2 = O + Vector2(6000.0, 3000.0 * i)
		var player: Player = _player(at)
		player.experience.add(player.experience.thresholds[1])  # level 3
		player.choose_subclass(subclasses[i])
		var slots_before: int = player.spell_slots.current(1)
		var rolls: Array[String] = []
		player.manual_caster.roll_started.connect(func(id: String) -> void: rolls.append(id))
		var rat: Enemy = _enemy(at + Vector2(100.0, 0.0))
		player.items.add_item(STAFF)
		player.items.begin_hold()
		player.items.advance(1.0)
		player.items.finish_last_roll()
		var lost: float = 1000.0 - rat.health
		assert_bool(lost == 80.0 or lost == 160.0).override_failure_message(
			"%s: %.0f" % [subclasses[i], lost]).is_true()
		assert_array(rolls).is_empty()
		assert_bool(player.manual_caster.is_rolling()).is_false()
		assert_bool(player.manual_caster.die().visible).is_false()
		assert_int(player.spell_slots.current(1)).is_equal(slots_before)


# --- HUD, bot, log ----------------------------------------------------------------------------

func test_hud_row_in_both_languages() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var bar: ItemBar = (main.get_node("Hud") as Hud).cast_bar.item_bar
	player.items.add_item(STAFF)
	bar.refresh()
	assert_str(bar.name_shown(STAFF)).is_equal("Hold 4 · Staff of Power")
	assert_str(bar.ward_shown(STAFF)).is_equal("−16% damage taken")
	assert_str(bar.ward_shown(WAND)).is_equal("")
	TranslationServer.set_locale("ru")
	bar.refresh()
	assert_str(bar.name_shown(STAFF)).is_equal("Удерживать 4 · Посох силы")
	assert_str(bar.ward_shown(STAFF)).is_equal("−16% получаемого урона")
	player.items.break_staff()
	await get_tree().process_frame
	assert_array(Array(bar.items_shown())).not_contains([STAFF])
	main.end_slow_motion()


func test_bot_breaks_on_a_crowd_or_low_health() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	main.bot_mode = true
	player.items.add_item(STAFF)
	var at: Vector2 = player.global_position
	for i: int in 11:
		_enemy(at + Vector2.from_angle(TAU * i / 11.0) * 150.0)
	assert_bool(main.bot_wants_strike()).is_false()
	main.bot_use_item()
	assert_bool(player.items.is_holding()).is_false()
	_enemy(at + Vector2(0.0, 60.0))
	assert_bool(main.bot_wants_strike()).is_true()
	main.bot_use_item()
	assert_bool(player.items.is_holding()).is_true()
	player.items.cancel_hold()
	for enemy: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		(enemy as Enemy).global_position += Vector2(5000.0, 0.0)
	assert_bool(main.bot_wants_strike()).is_false()
	player.health = int(player.max_health * 0.3) - 1
	assert_bool(main.bot_wants_strike()).is_true()
	main.bot_mode = false


func test_hp_lost_line() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.immortal = true
	player.take_damage(5)
	assert_str(main.hp_lost_line()).is_equal("BOT hp lost total 5 after chest none")
	main.open_chest(-100)
	var panel: ItemPanel = (main.get_node("Hud") as Hud).item_panel
	panel.show_choice()
	panel.choose(1)
	player.take_damage(10)
	assert_str(main.hp_lost_line()).is_equal("BOT hp lost total 13 after chest 8")
	main.end_slow_motion()
