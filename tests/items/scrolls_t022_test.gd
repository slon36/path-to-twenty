extends GdUnitTestSuite
## Ogre chest with spell scrolls (T-022, D-040, SRD 5.2.1 Spell Scroll, prototype.md §4b): the chest is back,
## identification d20 + INT vs DC 10 as in T-016; two scrolls of options of open buttons the hero does not
## have (button 3 only from level 5); the scroll replaces the spell on its button, slots stay; 1–5 — a random
## scroll of the two, 6–19 — the choice, 20 — the choice, all slots and the golden world. Both languages.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const O: Vector2 = Vector2(21000.0, 15000.0)


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


## The main scene with the start choice made (button 1 — the first option, Chromatic Orb).
func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Spawner") as Spawner).stop()
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)
	return main


## A hero outside the main scene on `level`, its open buttons chosen with the first option.
func _player(level: int) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.manual_caster.set_physics_process(false)
	player.global_position = O
	if level > 1:
		player.experience.add(player.experience.thresholds[level - 2])
	assert_int(player.level).is_equal(level)
	for button: int in 3:
		if player.manual_caster.is_unlocked(button):
			player.manual_caster.choose_spell(button, ManualCaster.options(button)[0])
	return player


func _ids(scrolls: Array[Dictionary]) -> Array:
	return scrolls.map(func(scroll: Dictionary) -> String: return scroll["id"])


# --- Offers -------------------------------------------------------------------------------------

func test_offers_skip_held_spells_and_closed_buttons() -> void:
	var level1: Array[Dictionary] = SpellScroll.offers(_player(1).manual_caster)
	assert_array(_ids(level1)).is_equal(["ice_knife", "grease"])
	var level3: Array[Dictionary] = SpellScroll.offers(_player(3).manual_caster)
	assert_array(_ids(level3)).is_equal(["ice_knife", "grease", "web", "hold_person"])  # no button 3 yet
	for scroll: Dictionary in level3:
		assert_int(scroll["button"]).is_less(2)
	var player5: Player = _player(5)
	var level5: Array[Dictionary] = SpellScroll.offers(player5.manual_caster)
	assert_array(_ids(level5)).is_equal(["ice_knife", "grease", "web", "hold_person",
		"lightning_bolt", "ice_storm", "vitriolic_sphere"])
	for scroll: Dictionary in level5:
		assert_bool(player5.manual_caster.button_spells.has(scroll["id"])).is_false()
		assert_bool(ManualCaster.options(scroll["button"]).has(scroll["id"])).is_true()


func test_two_different_scrolls_from_the_pool() -> void:
	var pool: Array[Dictionary] = SpellScroll.offers(_player(5).manual_caster)
	for run_seed: int in 30:
		Dice.set_seed(run_seed)
		var drawn: Array[Dictionary] = SpellScroll.draw(pool)
		assert_int(drawn.size()).is_equal(2)
		assert_str(drawn[0]["id"]).is_not_equal(drawn[1]["id"])
		assert_bool(pool.has(drawn[0]) and pool.has(drawn[1])).is_true()
	assert_int(SpellScroll.draw(pool.slice(0, 1)).size()).is_equal(1)
	assert_int(SpellScroll.draw([]).size()).is_equal(0)


# --- Replacing ----------------------------------------------------------------------------------

func test_scroll_replaces_the_spell_on_its_button_and_keeps_slots() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	player.spell_slots.spend(1, 1)
	var slots_before: Array[int] = [player.spell_slots.current(1), player.spell_slots.current(2), player.spell_slots.current(3)]
	assert_str(caster.replace_spell(0, "ice_knife")).is_equal("chromatic_orb")
	assert_str(caster.spell_of(0)).is_equal("ice_knife")
	assert_bool(player.spell_caster.knows_manual("ice_knife")).is_true()
	assert_bool(player.spell_caster.knows_manual("chromatic_orb")).is_false()
	assert_str(caster.replace_spell(2, "lightning_bolt")).is_equal("fireball")
	assert_str(caster.spell_of(2)).is_equal("lightning_bolt")
	assert_str(caster.replace_spell(1, "web")).is_equal("misty_step")
	assert_array([player.spell_slots.current(1), player.spell_slots.current(2), player.spell_slots.current(3)]) \
		.is_equal(slots_before)
	# Not an option of the button, the same spell, a closed button — nothing.
	assert_str(caster.replace_spell(0, "fireball")).is_empty()
	assert_str(caster.replace_spell(0, "ice_knife")).is_empty()
	assert_str(_player(3).manual_caster.replace_spell(2, "lightning_bolt")).is_empty()


# --- Chest in the main scene --------------------------------------------------------------------

func test_ogre_drops_the_chest_again() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var ogre: Enemy = spawner.spawn("ogre", true)
	ogre.global_position = Vector2(600.0, 0.0)
	ogre.take_damage(100000)
	await get_tree().process_frame
	var chests: Array[Node] = (main.get_node("Pickups") as Node).get_children().filter(
		func(node: Node) -> bool: return node is ItemChest)
	assert_int(chests.size()).is_equal(1)
	assert_bool(HeroItems.enabled()).is_false()  # the wand and the staff stay off


func test_chest_opens_scrolls_and_the_choice_replaces_the_button() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	main.open_chest(-100)  # any face identifies: full (or both on a 20)
	var panel: ScrollPanel = hud.scroll_panel
	assert_bool(main.is_choosing_scroll()).is_true()
	assert_bool(hud.item_panel.is_open()).is_false()
	assert_bool(get_tree().paused).is_true()
	assert_int(panel.phase).is_equal(ItemPanel.Phase.ROLL)  # the die spins first
	panel.show_choice()
	assert_int(panel.card_count()).is_equal(2)
	assert_array(_ids(panel.scrolls)).contains_exactly_in_any_order(["ice_knife", "grease"])
	var second: String = panel.scrolls[1]["id"]
	panel.choose(1)
	assert_str(player.manual_caster.spell_of(0)).is_equal(second)
	assert_str(hud.cast_bar.name_shown(0)).is_equal("1 · %s" % tr("SPELL_%s_NAME" % second.to_upper()))
	assert_bool(get_tree().paused).is_false()
	main.end_slow_motion()


# 1–5: the scroll is random — any card takes the one drawn.
func test_half_takes_the_random_scroll() -> void:
	var main: Node2D = _main()
	var panel: ScrollPanel = (main.get_node("Hud") as Hud).scroll_panel
	var scrolls: Array[Dictionary] = [{"button": 0, "id": "ice_knife"}, {"button": 0, "id": "grease"}]
	var taken: Array = []
	panel.scroll_chosen.connect(func(button: int, id: String) -> void: taken.append([button, id]))
	panel.open_scrolls(3, 4, 10, ItemChest.Identify.HALF, scrolls, 1, PackedStringArray(["chromatic_orb", "misty_step", "fireball"]))
	panel.show_choice()
	assert_str(panel.result_text()).is_equal("Barely identified: a random scroll")
	panel.choose(0)
	assert_array(taken).is_equal([[0, "grease"]])
	# 6–19: the card pressed.
	panel.open_scrolls(12, 4, 10, ItemChest.Identify.FULL, scrolls, 1, PackedStringArray(["chromatic_orb", "misty_step", "fireball"]))
	panel.show_choice()
	panel.choose(0)
	assert_array(taken[1]).is_equal([0, "ice_knife"])
	# The main scene draws the random card on 1–5 only.
	assert_int(ItemChest.identify(5, 4, 10)).is_equal(ItemChest.Identify.HALF)
	assert_int(ItemChest.identify(6, 4, 10)).is_equal(ItemChest.Identify.FULL)
	assert_int(ItemChest.identify(20, 4, 10)).is_equal(ItemChest.Identify.BOTH)


# 20: the choice, all slots restored and the golden world (D-033).
func test_natural_20_restores_slots_and_gold() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.spell_slots.spend(1, player.spell_slots.current(1))
	assert_int(player.spell_slots.current(1)).is_equal(0)
	main.open_chest(10)
	main.set("_chest_result", ItemChest.Identify.BOTH)  # as if the face was 20
	hud.scroll_panel.result = ItemChest.Identify.BOTH
	hud.scroll_panel.show_choice()
	assert_str(hud.scroll_panel.result_text()).is_equal("Natural 20: choose a scroll, all slots restored!")
	hud.scroll_panel.choose(0)
	assert_int(player.spell_slots.current(1)).is_equal(player.spell_slots.maximum(1))
	assert_bool(main.is_slow_motion()).is_true()
	assert_bool(main.is_world_grey()).is_true()
	main.end_slow_motion()


# A level that comes while the scroll screen is open waits for it.
func test_level_up_waits_for_the_scroll_screen() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	main.open_chest(-100)
	player.add_xp(player.experience.thresholds[0])
	assert_bool(hud.level_up_panel.is_open()).is_false()
	hud.scroll_panel.show_choice()
	hud.scroll_panel.choose(0)
	assert_bool(hud.level_up_panel.is_open()).is_true()
	assert_bool(get_tree().paused).is_true()
	main.end_slow_motion()


# The bot takes the first scroll (on 1–5 — the random one).
func test_bot_takes_the_first_scroll() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var panel: ScrollPanel = (main.get_node("Hud") as Hud).scroll_panel
	main.bot_mode = true
	main.open_chest(-100)
	var first: String = panel.scrolls[maxi(panel.random_index, 0)]["id"]
	await get_tree().process_frame
	assert_bool(panel.is_open()).is_false()
	assert_str(player.manual_caster.spell_of(0)).is_equal(first)
	main.bot_mode = false
	main.end_slow_motion()


# --- Texts ----------------------------------------------------------------------------------------

func test_texts_in_both_languages() -> void:
	var main: Node2D = _main()
	var panel: ScrollPanel = (main.get_node("Hud") as Hud).scroll_panel
	var scrolls: Array[Dictionary] = [{"button": 0, "id": "ice_knife"}, {"button": 0, "id": "grease"}]
	var spells: PackedStringArray = ["chromatic_orb", "misty_step", "fireball"]
	panel.open_scrolls(12, 4, 10, ItemChest.Identify.FULL, scrolls, -1, spells)
	panel.show_choice()
	assert_array(Array(panel.texts())).contains(["Identify", "Identified: choose a scroll", "Scroll: Ice Knife",
		"Scroll: Grease", "Button 1", "Replaces the spell on button 1: Chromatic Orb", "Click a card or press 1 / 2"])
	TranslationServer.set_locale("ru")
	assert_array(Array(panel.texts())).contains(["Опознание", "Опознано: выберите свиток", "Свиток: Ледяной кинжал",
		"Кнопка 1", "Заменит заклинание на кнопке 1: Цветной шар"])
	panel.choose(0)
	for key: String in ["UI_STATUS_RISES", "UI_IDENTIFY_SCROLL_HALF", "UI_IDENTIFY_SCROLL_FULL", "UI_IDENTIFY_SCROLL_BOTH",
			"UI_SCROLL_NAME", "UI_SCROLL_BUTTON", "UI_SCROLL_REPLACES", "UI_SCROLL_HINT", "UI_SCROLL_RANDOM_HINT"]:
		TranslationServer.set_locale("en")
		var en: String = tr(key)
		TranslationServer.set_locale("ru")
		assert_str(tr(key)).override_failure_message(key).is_not_equal(key)
		assert_str(en).override_failure_message(key).is_not_equal(key)
