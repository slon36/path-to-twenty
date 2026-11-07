extends GdUnitTestSuite
## T-023 (D-027, D-040, prototype.md §4b, §9): the button's «+1 die» upgrades go to the scroll's spell; the
## Chromatic Orb scroll picks its element with ← / →; the run journal — runs.csv and choices.csv (header,
## column count, commas escaped), the results screen on death and victory, F3 on / off, both languages.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const O: Vector2 = Vector2(21000.0, 15000.0)
## The tests write here, never into the player's user://runs.csv.
const FOLDER: String = "user://test_journal_t023"


func before_test() -> void:
	_clear_folder()


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Hud.debug_overlay_on = false
	TranslationServer.set_locale("en")
	_clear_folder()


func _clear_folder() -> void:
	for file: String in [RunJournal.RUNS_FILE, RunJournal.CHOICES_FILE]:
		var path: String = FOLDER.path_join(file)
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## The main scene writing its journal into FOLDER; the start choice is still open when choose is false.
func _main(choose: bool = true, stop: bool = true) -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	if stop:
		(main.get_node("Spawner") as Spawner).stop()
	assert_bool(main.journal_enabled).is_false()  # a test scene never writes the player's files by itself
	main.journal.folder = FOLDER
	main.journal_enabled = true
	if choose:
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
	for button: int in 3:
		if player.manual_caster.is_unlocked(button):
			player.manual_caster.choose_spell(button, ManualCaster.options(button)[0])
	return player


func _rows(path: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	assert_object(file).is_not_null()
	if file == null:
		return rows
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() == 1 and line[0].is_empty():
			continue
		rows.append(line)
	return rows


func _column(row: PackedStringArray, header: PackedStringArray, name: String) -> String:
	return row[header.find(name)]


func _press(node: Node, action: StringName) -> void:
	var event: InputEventAction = InputEventAction.new()
	event.action = action
	event.pressed = true
	node.call(&"_unhandled_input", event)


# --- Step 0: the scroll keeps the button's upgrades ----------------------------------------------

func test_scroll_carries_the_button_upgrades_to_the_new_spell() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	var spells: SpellCaster = player.spell_caster
	assert_bool(spells.upgrade("chromatic_orb", SpellCaster.UPGRADE_DICE)).is_true()
	assert_bool(spells.upgrade("chromatic_orb", SpellCaster.UPGRADE_DICE)).is_true()
	assert_str(caster.replace_spell(0, "ice_knife")).is_equal("chromatic_orb")
	assert_int(spells.upgrade_level("ice_knife", SpellCaster.UPGRADE_DICE)).is_equal(2)
	assert_int(spells.upgrade_level("chromatic_orb", SpellCaster.UPGRADE_DICE)).is_equal(0)
	# Ice Knife: the dice go to the burst (2d6 + 2 = 4d6).
	assert_str(spells.burst_damage_for("ice_knife").to_text()).is_equal("4d6")
	# A spell without damage cannot take them: the button keeps them for the next damage spell.
	caster.replace_spell(0, "grease")
	assert_int(spells.upgrade_level("grease", SpellCaster.UPGRADE_DICE)).is_equal(0)
	assert_int(caster.held_dice(0)).is_equal(2)
	caster.replace_spell(0, "chromatic_orb")
	assert_int(spells.upgrade_level("chromatic_orb", SpellCaster.UPGRADE_DICE)).is_equal(2)
	assert_int(caster.held_dice(0)).is_equal(0)
	# Button 3 the same way; the other buttons keep theirs.
	spells.upgrade("fireball", SpellCaster.UPGRADE_DICE)
	caster.replace_spell(2, "lightning_bolt")
	assert_int(spells.upgrade_level("lightning_bolt", SpellCaster.UPGRADE_DICE)).is_equal(1)
	assert_int(spells.upgrade_level("chromatic_orb", SpellCaster.UPGRADE_DICE)).is_equal(2)


# --- Step 0: the Chromatic Orb scroll picks its element -------------------------------------------

func test_orb_scroll_picks_the_element_with_arrows() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var panel: ScrollPanel = (main.get_node("Hud") as Hud).scroll_panel
	player.manual_caster.replace_spell(0, "ice_knife")
	var scrolls: Array[Dictionary] = [{"button": 0, "id": "chromatic_orb"}, {"button": 0, "id": "grease"}]
	panel.open_scrolls(12, 4, 10, ItemChest.Identify.FULL, scrolls, -1, player.manual_caster.button_spells)
	assert_array(Array(panel.element_icons())).is_empty()  # the icons come with the cards
	panel.show_choice()
	assert_array(Array(panel.element_icons())).is_equal(["fire", "cold", "lightning", "acid"])
	assert_str(panel.element()).is_equal("fire")
	_press(panel, &"move_right")
	assert_str(panel.element()).is_equal("cold")
	_press(panel, &"move_left")
	_press(panel, &"move_left")
	assert_str(panel.element()).is_equal("acid")
	assert_str(panel.hint_text()).contains("← / →")
	panel.choose(0)
	assert_str(player.manual_caster.spell_of(0)).is_equal("chromatic_orb")
	assert_str(player.manual_caster.orb_element).is_equal("acid")
	# A chest without the orb scroll has no icons, and the arrows do nothing there.
	var grease_only: Array[Dictionary] = [{"button": 0, "id": "grease"}]
	panel.open_scrolls(12, 4, 10, ItemChest.Identify.FULL, grease_only, -1, player.manual_caster.button_spells)
	panel.show_choice()
	assert_array(Array(panel.element_icons())).is_empty()
	_press(panel, &"move_right")
	assert_str(panel.element()).is_equal("fire")
	panel.choose(0)
	main.end_slow_motion()


# --- CSV ------------------------------------------------------------------------------------------

func test_csv_fields_are_escaped() -> void:
	assert_str(RunJournal.csv_field("fireball")).is_equal("fireball")
	assert_str(RunJournal.csv_field("a,b")).is_equal("\"a,b\"")
	assert_str(RunJournal.csv_field("say \"hi\"")).is_equal("\"say \"\"hi\"\"\"")
	assert_str(RunJournal.csv_field("two\nlines")).is_equal("\"two\nlines\"")
	assert_str(RunJournal.csv_field(12)).is_equal("12")
	assert_str(RunJournal.csv_line(["a", "b,c", 3])).is_equal("a,\"b,c\",3")
	var path: String = FOLDER.path_join(RunJournal.CHOICES_FILE)
	assert_bool(RunJournal.append_row(path, RunJournal.CHOICES_HEADER, ["x", "1.0", 2, "card", "a, b; c", "a,b", 0])).is_true()
	assert_bool(RunJournal.append_row(path, RunJournal.CHOICES_HEADER, ["y", "2.0", 3, "spell", "q\"z", "q", 1])).is_true()
	var rows: Array[PackedStringArray] = _rows(path)
	assert_int(rows.size()).is_equal(3)  # one header, then the rows
	assert_array(Array(rows[0])).is_equal(Array(RunJournal.CHOICES_HEADER))
	for row: PackedStringArray in rows:
		assert_int(row.size()).is_equal(RunJournal.CHOICES_HEADER.size())
	assert_str(rows[1][4]).is_equal("a, b; c")
	assert_str(rows[1][5]).is_equal("a,b")
	assert_str(rows[2][4]).is_equal("q\"z")


func test_ranked_and_replay_seconds() -> void:
	assert_array(RunJournal.ranked({"wolf": 5, "zombie": 9, "rat": 0, "ogre": 5})).is_equal(
		[["zombie", 9], ["ogre", 5], ["wolf", 5]])
	assert_str(RunJournal.pairs_text(RunJournal.ranked({"wolf": 5, "zombie": 9, "ogre": 1}), 2)).is_equal("zombie:9; wolf:5")
	var journal: RunJournal = RunJournal.new(7, false, FOLDER)
	journal.note_replay(5000)  # no results screen yet — nothing
	assert_float(journal.replay_after).is_equal(-1.0)
	journal.note_results_shown(1000)
	journal.note_results_shown(2000)  # the first time counts
	journal.note_replay(3500)
	assert_float(journal.replay_after).is_equal_approx(2.5, 0.001)
	journal.note_fps(30.0, 0.5)  # warm-up
	assert_int(journal.min_fps).is_equal(0)
	journal.note_fps(58.6, 3.0)
	journal.note_fps(44.2, 4.0)
	journal.note_fps(60.0, 5.0)
	assert_int(journal.min_fps).is_equal(44)


# --- Choices --------------------------------------------------------------------------------------

func test_choices_csv_has_a_row_per_choice() -> void:
	var main: Node2D = _main(false)
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	hud.spell_choice_panel.set_element("cold")
	hud.spell_choice_panel.choose(0)
	player.add_xp(player.experience.thresholds[0])  # level 2: the cards
	assert_bool(hud.level_up_panel.is_open()).is_true()
	var cards: PackedStringArray = main.card_ids(main.current_cards())
	hud.level_up_panel.choose(1)
	var rows: Array[PackedStringArray] = _rows(FOLDER.path_join(RunJournal.CHOICES_FILE))
	assert_int(rows.size()).is_equal(3)
	var header: PackedStringArray = rows[0]
	assert_array(Array(header)).is_equal(Array(RunJournal.CHOICES_HEADER))
	assert_str(_column(rows[1], header, "kind")).is_equal("spell")
	assert_str(_column(rows[1], header, "level")).is_equal("1")
	assert_str(_column(rows[1], header, "offered")).is_equal("chromatic_orb; ice_knife; grease")
	assert_str(_column(rows[1], header, "taken")).is_equal("chromatic_orb:cold")
	assert_str(_column(rows[2], header, "kind")).is_equal("card")
	assert_str(_column(rows[2], header, "level")).is_equal("2")
	assert_str(_column(rows[2], header, "offered")).is_equal("; ".join(cards))
	assert_str(_column(rows[2], header, "taken")).is_equal(cards[1])
	assert_str(_column(rows[2], header, "bot")).is_equal("0")
	for row: PackedStringArray in rows:
		assert_int(row.size()).is_equal(RunJournal.CHOICES_HEADER.size())


# --- Results screen and runs.csv ------------------------------------------------------------------

func test_death_shows_results_and_writes_the_run_row() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var wolf: Enemy = spawner.spawn("wolf", true)
	wolf.global_position = player.global_position + Vector2(900.0, 0.0)
	wolf.take_damage(1000, false, Enemy.HitStyle.NORMAL, "fire_bolt")
	main.journal.add_nat20(RunJournal.NAT20_CAST)
	player.take_damage(3, "goblin_archer")
	player.take_damage(1000, "zombie")
	var lost_to_zombie: int = player.hp_lost_by_source["zombie"]
	assert_bool(hud.is_game_over_shown()).is_true()
	var lines: PackedStringArray = hud.game_over_results()
	assert_array(Array(lines)).contains(["Level 1", "Subclass: —", "1 — Chromatic Orb (Fire)", "2 — —", "3 — —",
		"Natural 20s: 1", "casts 1 · DM Roll 0 · chest 0", "Cast die: only up",
		"Hurt you most: Zombie (%d HP)" % lost_to_zombie, "Your damage", "Fire Bolt — 100%"])
	TranslationServer.set_locale("ru")
	lines = hud.game_over_results()
	assert_array(Array(lines)).contains(["Уровень 1", "Подкласс: —", "1 — Цветной шар (Огонь)", "Натуральных 20: 1",
		"касты 1 · Бросок Мастера 0 · сундук 0", "Кубик на касте: только вверх",
		"Больше всех ранил: Зомби (%d здоровья)" % lost_to_zombie, "Ваш урон", "Огненный снаряд — 100%"])
	TranslationServer.set_locale("en")
	# Overkill of the killing hit: 1000 − the wolf's health.
	assert_int(main.damage_stats.overkill_by_source("fire_bolt")).is_equal(1000 - roundi(wolf.max_health))
	# «Play again» timing, then the row (as the scene leaves the tree).
	assert_int(main.journal.results_shown_msec).is_greater_equal(0)
	main.journal.results_shown_msec = 1000
	main.journal.note_replay(5000)
	assert_bool(main.write_journal()).is_true()
	assert_bool(main.write_journal()).is_false()  # once
	var rows: Array[PackedStringArray] = _rows(FOLDER.path_join(RunJournal.RUNS_FILE))
	assert_int(rows.size()).is_equal(2)
	var header: PackedStringArray = rows[0]
	assert_array(Array(header)).is_equal(Array(RunJournal.RUNS_HEADER))
	var row: PackedStringArray = rows[1]
	assert_int(row.size()).is_equal(RunJournal.RUNS_HEADER.size())
	assert_str(_column(row, header, "outcome")).is_equal("death")
	assert_str(_column(row, header, "level")).is_equal("1")
	assert_str(_column(row, header, "key1")).is_equal("chromatic_orb:fire")
	assert_str(_column(row, header, "key2")).is_empty()
	assert_str(_column(row, header, "tempo")).is_equal(Tempo.current)
	assert_str(_column(row, header, "dice_mode")).is_equal("up_only")
	assert_str(_column(row, header, "nat20_total")).is_equal("1")
	assert_str(_column(row, header, "nat20_cast")).is_equal("1")
	assert_str(_column(row, header, "boss_killed_s")).is_empty()
	assert_str(_column(row, header, "hp_lost_total")).is_equal(str(lost_to_zombie + 3))
	assert_str(_column(row, header, "hp_lost_top3")).is_equal("zombie:%d; goblin_archer:3" % lost_to_zombie)
	assert_float(_column(row, header, "replay_after_s").to_float()).is_between(3.9, 4.5)
	assert_str(_column(row, header, "overkill_by_source")).is_equal("fire_bolt:%d" % (1000 - roundi(wolf.max_health)))
	assert_str(_column(row, header, "seed")).is_equal(str(main.run_seed))
	assert_str(_column(row, header, "bot")).is_equal("0")


func test_victory_shows_results_with_boss_time() -> void:
	var main: Node2D = _main(true, false)
	var hud: Hud = main.get_node("Hud") as Hud
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var found: Array[BoneWarden] = []
	spawner.enemy_spawned.connect(func(enemy: Enemy) -> void:
		if enemy is BoneWarden:
			found.append(enemy))
	spawner.skip_to(329.99)
	spawner.advance(0.01)
	assert_int(found.size()).is_equal(1)
	for totem: BoneTotem in found[0].totems():
		totem.take_damage(1000, false, Enemy.HitStyle.NORMAL, "magic_missile")
	found[0].take_damage(100000, false, Enemy.HitStyle.NORMAL, "fireball")
	assert_bool(hud.is_victory_shown()).is_true()
	var lines: PackedStringArray = hud.victory_results()
	assert_bool(lines.has("Level 1")).is_false()  # the victory panel has its own «Hero level» line
	assert_array(Array(lines)).contains(["1 — Chromatic Orb (Fire)", "Your damage", "Hurt you most: —"])
	assert_str(lines[lines.size() - 2]).starts_with("Fireball — ")
	assert_bool(main.write_journal()).is_true()
	var rows: Array[PackedStringArray] = _rows(FOLDER.path_join(RunJournal.RUNS_FILE))
	var header: PackedStringArray = rows[0]
	assert_str(_column(rows[1], header, "outcome")).is_equal("victory")
	assert_float(_column(rows[1], header, "boss_killed_s").to_float()).is_equal_approx(330.0, 0.05)
	assert_str(_column(rows[1], header, "replay_after_s")).is_empty()  # the window closed: no «play again»


func test_quit_mid_run_and_ogre_time() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	spawner.skip_to(100.0)
	var ogre: Enemy = spawner.spawn("ogre", true)
	ogre.global_position = Vector2(900.0, 0.0)
	ogre.take_damage(100000)
	assert_float(main.journal.ogre_killed_at).is_equal_approx(100.0, 0.01)
	main.toggle_tempo()
	main.toggle_dice_mode()
	main.toggle_dice_mode()
	assert_bool(main.write_journal()).is_true()
	var rows: Array[PackedStringArray] = _rows(FOLDER.path_join(RunJournal.RUNS_FILE))
	var header: PackedStringArray = rows[0]
	assert_str(_column(rows[1], header, "outcome")).is_equal("quit")
	assert_str(_column(rows[1], header, "ogre_killed_s")).is_equal("100.0")
	assert_str(_column(rows[1], header, "dice_mode")).is_equal("up_only+both_ways")
	assert_int(_column(rows[1], header, "tempo").split("+").size()).is_equal(2)
	Tempo.current = Tempo.DEFAULT
	assert_int(ManualCaster.dice_mode).is_equal(ManualCaster.DiceMode.UP_ONLY)


# --- Hits on the hero by source -------------------------------------------------------------------

func test_enemy_contact_names_its_source() -> void:
	var player: Player = _player(1)
	var wolf: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(wolf.setup("wolf", 0.0)).is_true()
	wolf.target = player
	wolf.active = true
	assert_bool(wolf.update_contact(0.0, true)).is_true()
	assert_int(player.hp_lost_by_source.get("wolf", 0)).is_greater(0)
	player.take_damage(2)
	assert_int(player.hp_lost_by_source[Player.UNKNOWN_SOURCE]).is_equal(2)


# --- F3 -------------------------------------------------------------------------------------------

func test_f3_overlay_on_and_off() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	assert_bool(hud.is_debug_overlay_shown()).is_false()
	assert_bool(main.toggle_debug_overlay()).is_true()
	assert_bool(hud.is_debug_overlay_shown()).is_true()
	hud.set_debug_stats(58, 42, 75.0)
	assert_str(hud.debug_text()).is_equal("FPS 58 · enemies 42 · 1:15")
	TranslationServer.set_locale("ru")
	assert_str(hud.debug_text()).is_equal("FPS 58 · врагов 42 · 1:15")
	TranslationServer.set_locale("en")
	assert_bool(main.toggle_debug_overlay()).is_false()
	assert_bool(hud.is_debug_overlay_shown()).is_false()


func test_new_keys_in_both_languages() -> void:
	for key: String in ["UI_RESULTS_LEVEL", "UI_RESULTS_SUBCLASS", "UI_RESULTS_NONE", "UI_RESULTS_BUTTON",
			"UI_RESULTS_SPELL_ELEMENT", "UI_RESULTS_NAT20", "UI_RESULTS_NAT20_PARTS", "UI_RESULTS_HURT_BY",
			"UI_RESULTS_HURT_SOURCE", "UI_RESULTS_DAMAGE", "UI_RESULTS_DAMAGE_LINE", "UI_SOURCE_BURNING",
			"UI_SOURCE_SYNERGY", "UI_SOURCE_WEB_FIRE", "UI_SOURCE_ITEM_WAND", "UI_SOURCE_BONE_TOTEM",
			"UI_SOURCE_OTHER", "UI_DEBUG_OVERLAY"]:
		for locale: String in ["en", "ru"]:
			TranslationServer.set_locale(locale)
			assert_str(tr(key)).override_failure_message("%s %s" % [locale, key]).is_not_equal(key)
	# Every damage source and attacker has a name.
	for source: String in DamageStats.SOURCES:
		assert_str(tr(ResultsBlock.source_name_key(source))).override_failure_message(source) \
			.is_not_equal(ResultsBlock.source_name_key(source))
	for enemy_id: String in Data.enemies:
		assert_str(tr(ResultsBlock.source_name_key(enemy_id))).override_failure_message(enemy_id) \
			.is_not_equal(ResultsBlock.source_name_key(enemy_id))
