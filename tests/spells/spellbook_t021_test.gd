extends GdUnitTestSuite
## Spellbook part 3 (T-021, D-040, D-041, prototype.md §4b): Lightning Bolt 114 px wide; button 2 on level 3 —
## Misty Step / Web / Hold Person, «?» until the choice; Web makes enemies Restrained (DEX saves with
## Disadvantage), fire burns it (2d4 to everyone inside, Restrained ends); Hold Person takes only humanoids
## (no slot spent and «immune» otherwise), Paralyzed with a repeat save every 2 s, Shocking Grasp crits a
## Paralyzed enemy; bot flag --key2; texts in both languages.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const MAIN_SCRIPT: GDScript = preload("res://game/main/main.gd")
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(13000.0, -9000.0)
const STEP: float = 1.0 / 60.0


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


## The main scene as the game starts it: the start choice stays open.
func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Spawner") as Spawner).stop()
	return main


## A hero outside the main scene on `level` that stands still and casts nothing by itself.
func _player(level: int = 3) -> Player:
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
	return player


## An enemy of `id` that stands still; save_bonus −100 always fails, +100 always saves.
func _enemy(at: Vector2, save_bonus: int = -100, id: String = "giant_rat", health: float = 100000.0) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	enemy.setup(id, 0.0)
	enemy.max_health = health
	enemy.health = health
	enemy.save_bonus = save_bonus
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


func _lost(enemy: Enemy) -> float:
	return enemy.max_health - enemy.health


func _web(player: Player, center: Vector2) -> WebPool:
	var web: WebPool = player.manual_caster.web(center)
	web.set_physics_process(false)
	return web


# --- Step 0: Lightning Bolt ---------------------------------------------------------------------

func test_lightning_bolt_is_114_px_wide() -> void:
	assert_vector(ManualCaster.bolt_size()).is_equal(Vector2(750.0, 114.0))
	assert_str(str(Data.spells["lightning_bolt"]["params"]["line_width_px"])).is_equal("114")


# --- Button 2 choice ----------------------------------------------------------------------------

func test_button_2_options_and_data() -> void:
	assert_array(Array(ManualCaster.options(1))).is_equal(["misty_step", "web", "hold_person"])
	for id: String in ["web", "hold_person"]:
		assert_str(Data.spells[id]["circle"]).is_equal("2")
		assert_str(Data.spells[id]["trigger"]).is_equal("manual")
	var web: Dictionary = Data.spells["web"]
	assert_float(ManualCaster.web_size()).is_equal(150.0)
	assert_str(web["save"]).is_equal("DEX")
	assert_float(float(web["params"]["duration_s"])).is_equal(10.0)
	assert_float(float(web["params"]["burn_s"])).is_equal(1.0)
	assert_str(web["params"]["burn_dice"]).is_equal("2d4")
	var hold: Dictionary = Data.spells["hold_person"]
	assert_str(hold["save"]).is_equal("WIS")
	assert_float(ManualCaster.hold_range()).is_equal(400.0)
	assert_float(float(hold["params"]["paralyzed_s"])).is_equal(6.0)
	assert_float(float(hold["params"]["resave_every_s"])).is_equal(2.0)
	assert_str(Data.enemies["goblin_archer"]["creature_type"]).is_equal("humanoid")
	for id: String in ["giant_rat", "wolf", "zombie", "ogre", "bone_warden"]:
		assert_str(Data.enemies[id]["creature_type"]).is_not_equal("humanoid")


# «?» on button 2 until the choice; on level 3 the choice comes after the subclass, before the cards.
func test_question_mark_then_choice_on_level_3() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var player: Player = main.get_node("Player") as Player
	hud.spell_choice_panel.choose(0)  # button 1: Chromatic Orb
	hud.cast_bar.refresh()
	assert_str(hud.cast_bar.name_shown(1)).is_equal("2 · ?")
	player.add_xp(player.experience.thresholds[1])  # levels 2, 3
	hud.level_up_panel.choose(0)  # level 2
	assert_bool(hud.subclass_panel.is_open()).is_true()
	hud.subclass_panel.choose(0)
	assert_bool(hud.spell_choice_panel.is_open()).is_true()
	assert_int(hud.spell_choice_panel.button()).is_equal(1)
	assert_array(Array(hud.spell_choice_panel.spell_ids())).is_equal(["misty_step", "web", "hold_person"])
	hud.cast_bar.refresh()
	assert_str(hud.cast_bar.name_shown(1)).is_equal("2 · ?")
	hud.spell_choice_panel.choose(1)
	assert_str(player.manual_caster.spell_of(1)).is_equal("web")
	assert_bool(hud.level_up_panel.is_open()).is_true()
	assert_str(hud.level_up_panel.reward_text()).contains("Web")
	hud.cast_bar.refresh()
	assert_str(hud.cast_bar.name_shown(1)).is_equal("2 · Web")
	hud.level_up_panel.choose(0)
	assert_bool(get_tree().paused).is_false()


# --- Web ----------------------------------------------------------------------------------------

# Restrained: DEX saves with Disadvantage (two d20, the lower); other saves — one d20.
func test_restrained_dex_saves_with_disadvantage() -> void:
	var enemy: Enemy = _enemy(O, 3)
	enemy.apply_restrained(5.0)
	for seed_value: int in [1, 7, 42, 99, 1234]:
		Dice.set_seed(seed_value)
		var expected: int = mini(Dice.d20(), Dice.d20()) + 3
		Dice.set_seed(seed_value)
		var throw: Dictionary = enemy.save_against("DEX", 15)
		assert_int(throw["save"]).is_equal(expected)
		assert_bool(throw["saved"]).is_equal(expected >= 15)
		Dice.set_seed(seed_value)
		var single: int = Dice.d20() + 3
		Dice.set_seed(seed_value)
		assert_int(enemy.save_against("WIS", 15)["save"]).is_equal(single)
	enemy.clear_restrained()
	Dice.set_seed(7)
	var free_face: int = Dice.d20() + 3
	Dice.set_seed(7)
	assert_int(enemy.save_against("DEX", 15)["save"]).is_equal(free_face)


# The web holds whoever fails (speed 0) for as long as it lasts; who saved stays free.
func test_web_restrains_on_a_failed_save() -> void:
	var player: Player = _player()
	var center: Vector2 = O + Vector2(300.0, 0.0)
	var held: Enemy = _enemy(center + Vector2(60.0, 0.0))
	var saver: Enemy = _enemy(center + Vector2(-60.0, 0.0), 100)
	var outside: Enemy = _enemy(center + Vector2(0.0, 75.0 + 12.0 + 1.0))
	var web: WebPool = _web(player, center)
	assert_bool(held.is_restrained()).is_true()
	assert_float(held.current_speed()).is_equal(0.0)
	assert_bool(saver.is_restrained()).is_false()
	assert_bool(outside.is_restrained()).is_false()
	assert_int(web.restrained_count()).is_equal(1)
	assert_float(held.restrained_time_left()).is_greater_equal(web.time_left())


# Fire on an enemy in the web: it burns 1 s, then 2d4 fire to everyone inside (web_fire), Restrained ends.
func test_fire_burns_the_web_and_frees() -> void:
	var player: Player = _player()
	var center: Vector2 = O + Vector2(600.0, 0.0)
	var a: Enemy = _enemy(center + Vector2(40.0, 0.0))
	var b: Enemy = _enemy(center + Vector2(-40.0, 0.0))
	var web: WebPool = _web(player, center)
	var sources: Array[String] = []
	b.damage_dealt.connect(func(_e: Enemy, _amount: int, source: String) -> void: sources.append(source))
	var finished: Array = []
	web.finished.connect(func(_w: WebPool, burned: bool, restrained: int) -> void: finished.append([burned, restrained]))
	# A cold orb does not light it; a Fire Bolt does.
	a.take_damage(3, false, Enemy.HitStyle.NORMAL, "chromatic_orb", "cold")
	assert_bool(web.is_burning()).is_false()
	a.take_damage(3, false, Enemy.HitStyle.NORMAL, "fire_bolt")
	assert_bool(web.is_burning()).is_true()
	assert_bool(a.is_restrained()).is_true()  # still held while it burns
	for i: int in 59:
		web.advance(STEP)
		a.tick_status(STEP)
		b.tick_status(STEP)
	assert_bool(web.is_done()).is_false()
	assert_float(_lost(b)).is_equal(0.0)
	web.advance(STEP * 2.0)
	assert_bool(web.is_done()).is_true()
	assert_bool(a.is_restrained()).is_false()
	assert_bool(b.is_restrained()).is_false()
	assert_float(_lost(b)).is_between(2.0, 8.0)
	assert_float(_lost(a) - 3.0 - 3.0).is_equal(_lost(b))  # one roll for everyone
	assert_array(sources).is_equal(["web_fire"])
	assert_array(finished).is_equal([[true, 2]])
	assert_bool(DamageStats.SOURCES.has("web_fire")).is_true()


# Every fire source lights it: Burning tick, Fireball, a fire Chromatic Orb.
func test_fire_sources_light_the_web() -> void:
	for hit: Array in [["burning", ""], ["fireball", ""], ["chromatic_orb", "fire"], ["scorching_ray", ""]]:
		assert_bool(Enemy.is_fire(hit[0], hit[1])).override_failure_message(str(hit)).is_true()
	for hit: Array in [["chromatic_orb", "cold"], ["ray_of_frost", ""], ["lightning_bolt", ""], ["ice_knife", "piercing"]]:
		assert_bool(Enemy.is_fire(hit[0], hit[1])).override_failure_message(str(hit)).is_false()
	var player: Player = _player()
	var center: Vector2 = O + Vector2(-600.0, 0.0)
	var enemy: Enemy = _enemy(center)
	var web: WebPool = _web(player, center)
	enemy.apply_burning(1, 3.0)
	enemy.tick_status(1.0)  # the first Burning tick
	assert_bool(web.is_burning()).is_true()


# A web runs out after 10 s: Restrained ends with it.
func test_web_expires_after_10_s() -> void:
	var player: Player = _player()
	var center: Vector2 = O + Vector2(0.0, 600.0)
	var enemy: Enemy = _enemy(center)
	var web: WebPool = _web(player, center)
	var finished: Array = []
	web.finished.connect(func(_w: WebPool, burned: bool, restrained: int) -> void: finished.append([burned, restrained]))
	for i: int in 599:
		web.advance(STEP)
	assert_bool(web.is_done()).is_false()
	web.advance(STEP * 2.0)
	assert_bool(web.is_done()).is_true()
	assert_bool(enemy.is_restrained()).is_false()
	assert_array(finished).is_equal([[false, 1]])


# A cast through the button: the web lands at the centre of the nearest crowd and spends a slot.
func test_web_cast_spends_a_slot() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	assert_bool(caster.choose_spell(1, "web")).is_true()
	var no_enemy: ManualCaster.Result = caster.try_cast(1)
	assert_int(no_enemy).is_equal(ManualCaster.Result.NO_TARGET)
	var enemy: Enemy = _enemy(O + Vector2(200.0, 0.0))
	var before: int = caster.slots.current(2)
	var made: Array[WebPool] = []
	caster.web_created.connect(func(web: WebPool) -> void: made.append(web))
	assert_int(caster.try_cast(1)).is_equal(ManualCaster.Result.CAST)
	assert_int(caster.slots.current(2)).is_equal(before - 1)
	assert_int(made.size()).is_equal(1)
	assert_vector(made[0].global_position).is_equal_approx(enemy.global_position, Vector2(0.01, 0.01))
	assert_bool(enemy.is_restrained()).is_true()


# --- Hold Person --------------------------------------------------------------------------------

# Not a humanoid: no cast, the slot stays, «immune» over the nearest enemy.
func test_hold_person_ignores_non_humanoids() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var effects: Node2D = auto_free(Node2D.new()) as Node2D
	add_child(effects)
	caster.effects = effects
	caster.choose_spell(1, "hold_person")
	var rat: Enemy = _enemy(O + Vector2(100.0, 0.0))
	var far_goblin: Enemy = _enemy(O + Vector2(500.0, 0.0), -100, "goblin_archer")
	var before: int = caster.slots.current(2)
	var immune: Array = []
	caster.hold_immune.connect(func(enemy: Enemy) -> void: immune.append(enemy))
	assert_int(caster.try_cast(1)).is_equal(ManualCaster.Result.NO_TARGET)
	assert_int(caster.slots.current(2)).is_equal(before)
	assert_array(immune).is_equal([rat])
	var words: Array = effects.get_children().filter(func(node: Node) -> bool: return node is StatusWord)
	assert_int(words.size()).is_equal(1)
	assert_str((words[0] as StatusWord).key).is_equal("UI_STATUS_IMMUNE")
	assert_bool(rat.is_paralyzed()).is_false()
	assert_bool(far_goblin.is_paralyzed()).is_false()


# A goblin within 400 px: WIS save, a failure — Paralyzed 6 s; it stands and does not attack.
func test_hold_person_paralyzes_a_goblin() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(1, "hold_person")
	var rat: Enemy = _enemy(O + Vector2(50.0, 0.0))
	var goblin: Enemy = _enemy(O + Vector2(300.0, 0.0), -100, "goblin_archer")
	var before: int = caster.slots.current(2)
	var casts: Array = []
	caster.hold_cast.connect(func(target: Enemy, saved: bool) -> void: casts.append([target, saved]))
	assert_int(caster.try_cast(1)).is_equal(ManualCaster.Result.CAST)
	assert_int(caster.slots.current(2)).is_equal(before - 1)
	assert_array(casts).is_equal([[goblin, false]])
	assert_bool(goblin.is_paralyzed()).is_true()
	assert_bool(rat.is_paralyzed()).is_false()
	assert_float(goblin.paralyzed_time_left()).is_equal(6.0)
	assert_float(goblin.current_speed()).is_equal(0.0)
	# STR and DEX saves fail without a roll, even with +100.
	goblin.save_bonus = 100
	assert_bool(goblin.save_against("DEX", 15)["saved"]).is_false()
	assert_bool(goblin.save_against("STR", 15)["saved"]).is_false()
	assert_bool(goblin.save_against("WIS", 15)["saved"]).is_true()
	# No contact damage while Paralyzed.
	goblin.target = player
	goblin.global_position = player.global_position + Vector2(20.0, 0.0)
	var health: int = player.health
	goblin._physics_process(STEP)
	assert_int(player.health).is_equal(health)


# The repeat WIS save comes every 2 s: a goblin that saves is free at 2 s, one that fails — at 6 s.
func test_repeat_save_every_2_s() -> void:
	var saver: Enemy = _enemy(O, 100, "goblin_archer")
	var stays: Enemy = _enemy(O + Vector2(50.0, 0.0), -100, "goblin_archer")
	var ended: Array = []
	for enemy: Enemy in [saver, stays]:
		enemy.paralysis_ended.connect(func(who: Enemy, saved: bool) -> void: ended.append([who, saved]))
		enemy.apply_paralyzed(6.0, 15, 2.0)
	for i: int in 119:
		saver.tick_status(STEP)
		stays.tick_status(STEP)
	assert_bool(saver.is_paralyzed()).is_true()
	saver.tick_status(STEP)
	stays.tick_status(STEP)
	assert_bool(saver.is_paralyzed()).is_false()
	assert_array(ended).is_equal([[saver, true]])
	for i: int in 239:
		stays.tick_status(STEP)
	assert_bool(stays.is_paralyzed()).is_true()
	stays.tick_status(STEP)
	assert_bool(stays.is_paralyzed()).is_false()
	assert_array(ended).is_equal([[saver, true], [stays, false]])


# Shocking Grasp on a Paralyzed enemy: always a crit (dice ×2), a yellow number.
func test_shocking_grasp_crits_a_paralyzed_enemy() -> void:
	var player: Player = _player()
	var caster: SpellCaster = player.spell_caster
	assert_bool(caster.learn("shocking_grasp")).is_true()
	var held: Enemy = _enemy(O + Vector2(60.0, 0.0), -100, "goblin_archer")
	var free: Enemy = _enemy(O + Vector2(-60.0, 0.0))
	held.apply_paralyzed(6.0, 15, 2.0)
	var crits: int = 0
	for i: int in 20:
		for hit: Dictionary in caster.pulse("shocking_grasp"):
			if hit["enemy"] == held:
				assert_bool(hit["is_crit"]).is_true()
				assert_int(hit["amount"]).is_between(2, 16)  # 1d8 → 2d8
			elif hit["is_crit"]:
				crits += 1
	assert_int(crits).is_less(20)  # the free one crits only on a natural 20
	var number: DamageNumber = auto_free(DamageNumber.new()) as DamageNumber
	number.setup(12, true)
	assert_object(number.current_color()).is_equal(number.crit_color)


# --- Bot and texts ------------------------------------------------------------------------------

func test_bot_key2_flag() -> void:
	assert_str(MAIN_SCRIPT.spell_from_args(PackedStringArray(["--key2=web"]), 1)).is_equal("web")
	assert_str(MAIN_SCRIPT.spell_from_args(PackedStringArray(["--key2=hold_person"]), 1)).is_equal("hold_person")
	assert_str(MAIN_SCRIPT.spell_from_args(PackedStringArray([]), 1)).is_equal("misty_step")


func test_texts_en_and_ru() -> void:
	var expected: Dictionary = {
		"en": ["Web", "Hold Person", "immune", "restrained", "paralyzed"],
		"ru": ["Паутина", "Удержание личности", "иммунитет", "опутан", "парализован"],
	}
	var keys: Array[String] = [
		"SPELL_WEB_NAME", "SPELL_HOLD_PERSON_NAME", "UI_STATUS_IMMUNE", "UI_STATUS_RESTRAINED", "UI_STATUS_PARALYZED",
	]
	for locale: String in expected:
		TranslationServer.set_locale(locale)
		for i: int in keys.size():
			assert_str(tr(keys[i])).is_equal(expected[locale][i])
		for key: String in ["SPELL_WEB_ROLE", "SPELL_HOLD_PERSON_ROLE", "SPELL_MISTY_STEP_ROLE",
				"SPELL_WEB_DESC", "SPELL_HOLD_PERSON_DESC"]:
			assert_str(tr(key)).is_not_equal(key)
	var word: StatusWord = auto_free(StatusWord.new()) as StatusWord
	word.key = "UI_STATUS_PARALYZED"
	add_child(word)
	TranslationServer.set_locale("ru")
	assert_str(word.shown_text()).is_equal("парализован")
	TranslationServer.set_locale("en")
	assert_str(word.shown_text()).is_equal("paralyzed")
