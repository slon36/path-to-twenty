extends GdUnitTestSuite
## Ogre chest, identification and the Wand of Lightning Bolts (T-016, D-039, prototype.md §4a):
## identification bounds with INT +4 (5 / 6 / 19 / 20); half charges round up; the line hits the
## circles of enemies; charges never above 7; last charge on a 1 — the item is gone; the wand has
## no cast die and no subclass bonus. Also: items.csv, the chest in the main scene, the choice
## screen, the HUD, sounds, the bot flag, the damage source and both languages.
## T-018: every test is skipped — the items are off by D-040 (items.csv status off); the code stays
## for the Workshop (stage 6). Switching items on again means removing the skip arguments.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const OGRE_SCENE: PackedScene = preload("res://game/enemies/ogre.tscn")
const MAIN_SCRIPT: GDScript = preload("res://game/main/main.gd")
const WAND: String = HeroItems.WAND
const STAFF: String = HeroItems.STAFF
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(-9000.0, 9000.0)


func before_test() -> void:
	Sound.reset_counts()
	Sound.set_muted(false)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TranslationServer.set_locale("en")
	Sound.reset_counts()


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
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


# --- Data -------------------------------------------------------------------------------------

func test_items_csv_has_wand_and_staff(_do_skip := true, _skip_reason := "D-040") -> void:
	assert_array(Array(Data.items.keys())).is_equal([WAND, STAFF])
	var wand: Dictionary = Data.items[WAND]
	assert_int(HeroItems.max_charges(WAND)).is_equal(7)
	assert_str(wand["regain"]).is_equal("1d6@dm_roll")
	assert_str(wand["key"]).is_equal("use_item")
	assert_str(wand["damage_dice"]).is_equal("8d6")
	assert_str(wand["save"]).is_equal("DEX")
	assert_int(HeroItems.save_dc(WAND)).is_equal(15)
	assert_vector(HeroItems.line_size()).is_equal(Vector2(750.0, 38.0))
	assert_str(wand["source"]).is_equal("SRD 5.2.1")
	assert_float(float(HeroItems.params(WAND)["cooldown_s"])).is_equal(1.0)
	var staff: Dictionary = Data.items[STAFF]
	assert_int(HeroItems.max_charges(STAFF)).is_equal(20)
	assert_int(HeroItems.save_dc(STAFF)).is_equal(17)
	assert_str(staff["area_px"]).is_equal("225")
	assert_str(staff["source"]).is_equal("SRD 5.2.1")


# --- Identification ---------------------------------------------------------------------------

# prototype.md §4a with INT +4 against DC 10: 1–5 half, 6–19 full, 20 both.
func test_identify_bounds_with_int_4(_do_skip := true, _skip_reason := "D-040") -> void:
	assert_int(ItemChest.identify(1, 4, 10)).is_equal(ItemChest.Identify.HALF)
	assert_int(ItemChest.identify(5, 4, 10)).is_equal(ItemChest.Identify.HALF)
	assert_int(ItemChest.identify(6, 4, 10)).is_equal(ItemChest.Identify.FULL)
	assert_int(ItemChest.identify(19, 4, 10)).is_equal(ItemChest.Identify.FULL)
	assert_int(ItemChest.identify(20, 4, 10)).is_equal(ItemChest.Identify.BOTH)
	# INT +3 (before level 4): 6 + 3 = 9 is below 10.
	assert_int(ItemChest.identify(6, 3, 10)).is_equal(ItemChest.Identify.HALF)
	assert_str(ItemChest.result_name(ItemChest.Identify.FULL)).is_equal("full")


func test_half_charges_round_up(_do_skip := true, _skip_reason := "D-040") -> void:
	assert_int(HeroItems.half_charges(7)).is_equal(4)
	assert_int(HeroItems.half_charges(20)).is_equal(10)
	var player: Player = _player()
	assert_int(player.items.add_item(WAND, true)).is_equal(4)
	assert_int(player.items.add_item(STAFF, true)).is_equal(10)
	assert_int(player.items.add_item(WAND)).is_equal(7)


# --- Line -------------------------------------------------------------------------------------

func test_line_touches_circles(_do_skip := true, _skip_reason := "D-040") -> void:
	var a: Vector2 = Vector2.ZERO
	var b: Vector2 = Vector2(750.0, 0.0)
	assert_bool(HeroItems.line_touches_circle(a, b, 38.0, Vector2(300.0, 31.0), 12.0)).is_true()  # 19 + 12
	assert_bool(HeroItems.line_touches_circle(a, b, 38.0, Vector2(300.0, 32.0), 12.0)).is_false()
	assert_bool(HeroItems.line_touches_circle(a, b, 38.0, Vector2(300.0, -50.0), 32.0)).is_true()  # ogre
	assert_bool(HeroItems.line_touches_circle(a, b, 38.0, Vector2(780.0, 0.0), 12.0)).is_true()
	assert_bool(HeroItems.line_touches_circle(a, b, 38.0, Vector2(790.0, 0.0), 12.0)).is_false()
	assert_bool(HeroItems.line_touches_circle(a, b, 38.0, Vector2(-40.0, 0.0), 12.0)).is_false()  # behind


# The line starts at the hero and goes through the nearest enemy by edge; everyone on it is hit.
func test_bolt_hits_every_circle_on_the_line(_do_skip := true, _skip_reason := "D-040") -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	items.add_item(WAND)
	var near: Enemy = _enemy(O + Vector2(100.0, 0.0))
	var on_edge: Enemy = _enemy(O + Vector2(400.0, 30.0))
	var far: Enemy = _enemy(O + Vector2(740.0, -10.0))
	var ogre: Enemy = _enemy(O + Vector2(600.0, 50.0), 1000.0, -100, OGRE_SCENE, "ogre")
	var off: Enemy = _enemy(O + Vector2(400.0, 60.0))
	var behind: Enemy = _enemy(O + Vector2(-200.0, 0.0))
	assert_object(items.wand_target(O)).is_same(near)
	assert_int(items.wand_line_targets(O).size()).is_equal(4)
	assert_int(items.try_use()).is_equal(HeroItems.Result.USED)
	for enemy: Enemy in [near, on_edge, far, ogre]:
		assert_float(enemy.health).is_less(1000.0)
	assert_float(off.health).is_equal(1000.0)
	assert_float(behind.health).is_equal(1000.0)
	assert_int(items.charges(WAND)).is_equal(6)


func test_no_enemy_in_reach_spends_nothing(_do_skip := true, _skip_reason := "D-040") -> void:
	var player: Player = _player()
	player.items.add_item(WAND)
	_enemy(O + Vector2(800.0, 0.0))  # edge at 788 > 750
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.NO_TARGET)
	assert_int(player.items.charges(WAND)).is_equal(7)


func test_one_second_between_presses(_do_skip := true, _skip_reason := "D-040") -> void:
	var player: Player = _player()
	player.items.add_item(WAND)
	_enemy(O + Vector2(100.0, 0.0), 100000.0)
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.USED)
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.COOLDOWN)
	player.items.advance(0.99)
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.COOLDOWN)
	player.items.advance(0.02)
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.USED)
	assert_int(player.items.charges(WAND)).is_equal(5)


func test_without_items_button_4_does_nothing(_do_skip := true, _skip_reason := "D-040") -> void:
	var player: Player = _player()
	_enemy(O + Vector2(100.0, 0.0))
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.NO_ITEM)
	player.items.add_item(STAFF)  # the staff does nothing yet (T-017)
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.NO_ITEM)


# --- Charges ----------------------------------------------------------------------------------

func test_charges_never_above_7(_do_skip := true, _skip_reason := "D-040") -> void:
	var player: Player = _player()
	var items: HeroItems = player.items
	items.add_item(WAND)
	assert_int(items.add_charges(WAND, 5)).is_equal(0)
	assert_int(items.charges(WAND)).is_equal(7)
	items.set_charges(WAND, 4)
	assert_int(items.add_charges(WAND, 6)).is_equal(3)
	assert_int(items.charges(WAND)).is_equal(7)
	for i: int in 20:
		items.set_charges(WAND, 5)
		items.regain_on_dm_roll()
		assert_int(items.charges(WAND)).is_between(6, 7)


# Every DM Roll in the main scene adds 1d6 charges to the wand (not above 7); the staff does not regain.
func test_dm_roll_adds_charges(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.items.add_item(WAND)
	player.items.add_item(STAFF, true)
	player.items.set_charges(WAND, 0)
	(main.get_node("DmRoll") as DmRoll).roll()
	assert_int(player.items.charges(WAND)).is_between(1, 6)
	assert_int(player.items.charges(STAFF)).is_equal(10)


# --- Last charge ------------------------------------------------------------------------------

func test_last_charge_on_1_removes_the_item(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var items: HeroItems = player.items
	items.add_item(WAND)
	items.set_charges(WAND, 1)
	_enemy(player.global_position + Vector2(100.0, 0.0), 100000.0)
	assert_int(items.try_use()).is_equal(HeroItems.Result.USED)
	assert_bool(items.is_rolling()).is_true()
	assert_bool(items.die().is_rolling()).is_true()
	assert_int(Sound.request_count(&"cast_roll")).is_greater(0)
	assert_int(items.try_use()).is_equal(HeroItems.Result.BUSY)
	assert_int(items.resolve_last_charge(WAND, 1)).is_equal(-1)
	assert_bool(items.has_item(WAND)).is_false()
	assert_int(Sound.request_count(&"item_crumble")).is_equal(1)
	await get_tree().process_frame
	var ash: Array[Node] = (main.get_node("Effects") as Node).get_children().filter(
		func(node: Node) -> bool: return node is ItemAsh)
	assert_int(ash.size()).is_equal(1)
	assert_float((ash[0] as ItemAsh).duration).is_less_equal(0.5)
	assert_int(items.try_use()).is_equal(HeroItems.Result.NO_ITEM)


func test_last_charge_20_gold_and_charges_other_faces_nothing(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var items: HeroItems = player.items
	items.add_item(WAND)
	items.set_charges(WAND, 0)
	assert_int(items.resolve_last_charge(WAND, 10)).is_equal(0)
	assert_bool(items.has_item(WAND)).is_true()
	assert_int(items.charges(WAND)).is_equal(0)
	assert_bool(main.is_slow_motion()).is_false()
	var added: int = items.resolve_last_charge(WAND, 20)
	assert_int(added).is_between(2, 7)  # 1d6+1
	assert_int(items.charges(WAND)).is_equal(added)
	assert_bool(main.is_slow_motion()).is_true()
	assert_bool(main.is_world_grey()).is_true()
	main.end_slow_motion()


# --- Not a cast -------------------------------------------------------------------------------

# D-039: using an item is not a cast — no cast die, no Fate crit, no Ruin +2 to lightning.
func test_wand_has_no_cast_die_and_no_subclass_bonus(_do_skip := true, _skip_reason := "D-040") -> void:
	var subclasses: PackedStringArray = ["ruin", "fate"]
	for i: int in subclasses.size():
		var subclass: String = subclasses[i]
		var at: Vector2 = O + Vector2(0.0, 3000.0 * i)
		var player: Player = _player(at)
		player.experience.add(player.experience.thresholds[1])  # level 3
		player.choose_subclass(subclass)
		var slots_before: int = player.spell_slots.current(1)
		var rolls: Array[String] = []
		player.manual_caster.roll_started.connect(func(id: String) -> void: rolls.append(id))
		var rat: Enemy = _enemy(at + Vector2(100.0, 0.0), 1000.0, -100)
		player.items.add_item(WAND)
		Dice.set_seed(4242)
		var expected: int = Dice.roll(8, 6)
		Dice.set_seed(4242)
		assert_int(player.items.try_use()).is_equal(HeroItems.Result.USED)
		assert_float(rat.health).override_failure_message(subclass).is_equal(1000.0 - expected)
		assert_array(rolls).is_empty()
		assert_bool(player.manual_caster.is_rolling()).is_false()
		assert_bool(player.manual_caster.die().visible).is_false()
		assert_int(player.spell_slots.current(1)).is_equal(slots_before)
		assert_int(HeroItems.damage_dice().flat).is_equal(0)


# A saved DEX throw halves the damage (rounded down).
func test_dex_save_halves(_do_skip := true, _skip_reason := "D-040") -> void:
	var player: Player = _player()
	player.items.add_item(WAND)
	var rat: Enemy = _enemy(O + Vector2(100.0, 0.0), 1000.0, 100)
	Dice.set_seed(99)
	var expected: int = floori(Dice.roll(8, 6) / 2.0)
	Dice.set_seed(99)
	player.items.try_use()
	assert_float(rat.health).is_equal(1000.0 - expected)


# --- Chest and choice in the main scene -------------------------------------------------------

func test_ogre_drops_a_chest_that_stays(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var ogre: Enemy = spawner.spawn("ogre", true)
	ogre.global_position = Vector2(600.0, 0.0)
	ogre.take_damage(100000)
	await get_tree().process_frame
	var chests: Array[Node] = (main.get_node("Pickups") as Node).get_children().filter(
		func(node: Node) -> bool: return node is ItemChest)
	assert_int(chests.size()).is_equal(1)
	var chest: ItemChest = chests[0] as ItemChest
	assert_vector(chest.global_position).is_equal(Vector2(600.0, 0.0))
	for i: int in 120:
		await get_tree().physics_frame
	assert_bool(is_instance_valid(chest)).is_true()
	assert_vector(chest.global_position).is_equal(Vector2(600.0, 0.0))  # not attracted
	assert_bool(chest.is_opened()).is_false()


func test_touching_the_chest_pauses_and_identifies(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	var chest: ItemChest = main.drop_chest(player.global_position + Vector2(900.0, 0.0))
	await get_tree().process_frame
	assert_bool(chest.check_touch()).is_false()
	chest.global_position = player.global_position + Vector2(30.0, 0.0)
	assert_bool(chest.check_touch()).is_true()
	assert_bool(get_tree().paused).is_true()
	var panel: ItemPanel = hud.item_panel
	assert_bool(panel.is_open()).is_true()
	assert_int(panel.phase).is_equal(ItemPanel.Phase.ROLL)
	assert_int(panel.modifier).is_equal(player.intelligence_modifier())
	assert_int(panel.dc).is_equal(10)
	assert_int(panel.result).is_equal(ItemChest.identify(panel.face, panel.modifier, 10))
	assert_int(Sound.request_count(&"cast_roll")).is_greater(0)
	panel.advance(panel.spin_seconds + 0.01)
	assert_int(panel.phase).is_equal(ItemPanel.Phase.RESULT)
	assert_str(panel.texts()[1]).is_equal("d20 %d + INT %d = %d vs DC 10" % [
		panel.face, panel.modifier, panel.face + panel.modifier])
	panel.advance(panel.result_seconds + 0.01)
	assert_int(panel.card_count()).is_equal(2)
	panel.choose(0)
	assert_bool(get_tree().paused).is_false()
	assert_bool(player.items.has_item(WAND)).is_true()
	var full: int = 4 if panel.result == ItemChest.Identify.HALF else 7
	assert_int(player.items.charges(WAND)).is_equal(full)
	assert_bool(player.items.has_item(STAFF)).is_equal(panel.result == ItemChest.Identify.BOTH)
	assert_array(Array(hud.cast_bar.item_bar.items_shown())).contains([WAND])
	assert_str(hud.cast_bar.item_bar.charges_shown(WAND)).is_equal(SlotPips.slot_text(full, 7))
	assert_str(hud.cast_bar.item_bar.name_shown(WAND)).is_equal("4 · Wand of Lightning Bolts")
	main.end_slow_motion()


# The staff can be chosen: it only gets its icon and charges in the HUD (behaviour in T-017).
func test_staff_can_be_chosen(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	main.open_chest(-100)  # any face identifies: full or both
	var panel: ItemPanel = hud.item_panel
	panel.show_choice()
	panel.choose(1)
	assert_bool(player.items.has_item(STAFF)).is_true()
	assert_int(player.items.charges(STAFF)).is_equal(20)
	assert_array(Array(hud.cast_bar.item_bar.items_shown())).contains([STAFF])
	main.end_slow_motion()


# A natural 20 on the chest: both items and the golden world (D-033).
func test_natural_20_gives_both_and_the_golden_world(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	var panel: ItemPanel = hud.item_panel
	main.open_chest(10)
	panel.result = ItemChest.Identify.BOTH  # as if the face was 20
	main.set("_chest_result", ItemChest.Identify.BOTH)
	panel.show_choice()
	assert_str(panel.result_text()).is_equal("Both items are yours!")
	panel.choose(0)
	assert_bool(player.items.has_item(WAND)).is_true()
	assert_bool(player.items.has_item(STAFF)).is_true()
	assert_int(player.items.charges(WAND)).is_equal(7)
	assert_bool(main.is_slow_motion()).is_true()
	main.end_slow_motion()
	assert_int(Sound.request_count(&"natural_20")).is_equal(1)


# A level that comes while the chest screen is open waits for it.
func test_level_up_waits_for_the_chest_screen(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	main.open_chest(10)
	player.add_xp(player.experience.thresholds[0])
	assert_bool(hud.level_up_panel.is_open()).is_false()
	hud.item_panel.show_choice()
	hud.item_panel.choose(0)
	assert_bool(hud.level_up_panel.is_open()).is_true()
	assert_bool(get_tree().paused).is_true()


func test_bolt_plays_its_medium_sound_and_counts_as_item_wand(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.items.add_item(WAND)
	var stats: DamageStats = DamageStats.new()
	var rat: Enemy = _enemy(player.global_position + Vector2(100.0, 0.0), 1000.0)
	stats.watch(rat)
	assert_int(player.items.try_use()).is_equal(HeroItems.Result.USED)
	assert_int(Sound.request_count(&"lightning_bolt")).is_equal(1)
	assert_int(Sound.tier_of(&"lightning_bolt")).is_equal(Sound.Tier.MEDIUM)
	assert_int(stats.by_source("item_wand")).is_equal(roundi(1000.0 - rat.health))
	assert_int(stats.by_source("other")).is_equal(0)
	assert_bool(DamageStats.SOURCES.has("item_wand")).is_true()
	await get_tree().process_frame
	var bolts: Array[Node] = (main.get_node("Effects") as Node).get_children().filter(
		func(node: Node) -> bool: return node is LightningBoltLine)
	assert_int(bolts.size()).is_equal(1)


func test_use_item_action_is_key_4(_do_skip := true, _skip_reason := "D-040") -> void:
	assert_bool(InputMap.has_action(&"use_item")).is_true()
	var events: Array[InputEvent] = InputMap.action_get_events(&"use_item")
	assert_int((events[0] as InputEventKey).physical_keycode).is_equal(KEY_4)


func test_bot_item_flag(_do_skip := true, _skip_reason := "D-040") -> void:
	assert_str(MAIN_SCRIPT.item_from_args(PackedStringArray(["--bot"]))).is_equal(WAND)
	assert_str(MAIN_SCRIPT.item_from_args(PackedStringArray(["--item=wand"]))).is_equal(WAND)
	assert_str(MAIN_SCRIPT.item_from_args(PackedStringArray(["--item=power"]))).is_equal(STAFF)


func test_texts_in_both_languages(_do_skip := true, _skip_reason := "D-040") -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	main.open_chest(-100)
	var panel: ItemPanel = hud.item_panel
	panel.show_choice()
	assert_array(Array(panel.texts())).contains(["Identify", "Wand of Lightning Bolts", "Staff of Power",
		"Lightning along a line", "Protection and a blast"])
	TranslationServer.set_locale("ru")
	assert_array(Array(panel.texts())).contains(["Опознание", "Палочка молний", "Посох силы",
		"Молния по линии", "Защита и взрыв"])
	assert_str(panel.roll_text()).contains("против Сл")
	panel.choose(0)
	main.end_slow_motion()
