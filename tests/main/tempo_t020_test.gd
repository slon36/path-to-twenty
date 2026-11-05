extends GdUnitTestSuite
## Tempo (T-020, D-041, prototype.md §4c): F7 goes now → fast → very_fast → now and changes all four
## levers at once (enemy stream ×k, circle 1 slot recharge, crystal magnet, experience thresholds);
## thresholds by the table of tools/tempo_presets.py; spawn intervals ÷k; the 150 cap stays and
## reports itself; the plaque and the result panels in both languages; bot flag and log line.
## Step 0: Lightning Bolt in the densest of 16 directions, Grease no further than 100 px, Chromatic
## Orb 675 px, Ice Knife 450 px with «+1 die» to its burst, Ice Storm 3d6 cold, Vitriolic Sphere SRD.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(-13000.0, -9000.0)
const RAT_RADIUS: float = 12.0
## tools/tempo_presets.py output (prototype.md §4c): XP thresholds of levels 2..9 per mode.
const THRESHOLDS: Dictionary = {
	"now": [10, 25, 50, 85, 140, 240, 340, 450],
	"fast": [15, 38, 75, 128, 210, 360, 510, 675],
	"very_fast": [14, 54, 107, 182, 300, 514, 729, 964],
}


func after_test() -> void:
	Tempo.current = Tempo.DEFAULT
	get_tree().paused = false
	Engine.time_scale = 1.0
	TranslationServer.set_locale("en")


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Spawner") as Spawner).stop()
	return main


func _player(level: int = 1) -> Player:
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
	return player


func _enemy(at: Vector2, save_bonus: int = -100) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	enemy.setup("giant_rat", 0.0)
	enemy.max_health = 100000.0
	enemy.health = 100000.0
	enemy.save_bonus = save_bonus
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


# --- Data -------------------------------------------------------------------------------------

func test_tempo_table_from_prototype() -> void:
	assert_array(Data.tempo.keys()).contains_exactly(["now", "fast", "very_fast"])
	assert_float(Tempo.spawn_multiplier("now")).is_equal(1.0)
	assert_float(Tempo.spawn_multiplier("fast")).is_equal_approx(1.5, 0.0001)
	assert_float(Tempo.spawn_multiplier("very_fast")).is_equal_approx(2.142857, 0.0001)
	assert_array([Tempo.slot1_recharge("now"), Tempo.slot1_recharge("fast"), Tempo.slot1_recharge("very_fast")]) \
		.is_equal([15.0, 10.0, 7.0])
	assert_array([Tempo.magnet_px("now"), Tempo.magnet_px("fast"), Tempo.magnet_px("very_fast")]) \
		.is_equal([80.0, 140.0, 200.0])
	assert_str(Tempo.DEFAULT).is_equal("now")


func test_xp_thresholds_by_table() -> void:
	for id: String in THRESHOLDS:
		assert_array(Array(Tempo.xp_thresholds(id, Experience.BASE_THRESHOLDS))).override_failure_message(id) \
			.is_equal(THRESHOLDS[id])


# --- F7 -----------------------------------------------------------------------------------------

func test_f7_is_bound_to_toggle_tempo() -> void:
	var keys: Array = InputMap.action_get_events(&"toggle_tempo").map(
		func(event: InputEvent) -> int: return (event as InputEventKey).physical_keycode)
	assert_array(keys).contains([KEY_F7])


# Each press: the next mode; all four levers change at once; after very fast — now again.
func test_f7_cycles_all_four_levers() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var hud: Hud = main.get_node("Hud") as Hud
	assert_str(Tempo.current).is_equal("now")
	for id: String in ["fast", "very_fast", "now", "fast"]:
		assert_str(main.toggle_tempo()).is_equal(id)
		assert_str(Tempo.current).is_equal(id)
		assert_float(spawner.tempo_multiplier).is_equal_approx(Tempo.spawn_multiplier(id), 0.0001)
		assert_float(player.spell_slots.recharge_seconds[0]).is_equal_approx(Tempo.slot1_recharge(id), 0.0001)
		assert_float(player.pickup_radius).is_equal(Tempo.magnet_px(id))
		assert_array(Array(player.experience.thresholds)).is_equal(THRESHOLDS[id])
		assert_bool(hud.is_dice_mode_shown()).is_true()
		assert_str(hud.notice_text()).is_equal("Tempo: %s" % tr(Tempo.name_key(id)))
	# The plaque goes after 1.5 s.
	hud.advance(1.4)
	assert_bool(hud.is_dice_mode_shown()).is_true()
	hud.advance(0.2)
	assert_bool(hud.is_dice_mode_shown()).is_false()


# The mode survives «play again» (a static of the session, like F2): a new main scene takes it.
func test_mode_kept_for_the_next_run() -> void:
	var first: Node2D = _main()
	first.toggle_tempo()
	var second: Node2D = _main()
	assert_str(Tempo.current).is_equal("fast")
	assert_float((second.get_node("Spawner") as Spawner).tempo_multiplier).is_equal_approx(1.5, 0.0001)
	assert_float((second.get_node("Player") as Player).pickup_radius).is_equal(140.0)


# Lower thresholds give the levels at once; Fate keeps its share of the recharge (12 / 15).
func test_lower_thresholds_level_up_and_fate_share() -> void:
	var player: Player = _player()
	player.apply_tempo("fast")
	player.experience.add(30)  # fast: level 2 at 15, level 3 at 38
	assert_int(player.level).is_equal(2)
	player.apply_tempo("now")  # now: 25 gives level 3
	assert_int(player.level).is_equal(3)
	player.choose_subclass("fate")
	assert_float(player.spell_slots.recharge_seconds[0]).is_equal_approx(12.0, 0.001)
	player.apply_tempo("fast")
	assert_float(player.spell_slots.recharge_seconds[0]).is_equal_approx(8.0, 0.001)
	player.apply_tempo("very_fast")
	assert_float(player.spell_slots.recharge_seconds[0]).is_equal_approx(5.6, 0.001)


# A crystal flies to the hero from the magnet radius of the mode: 130 px — not at «now» (80), yes at
# «fast» (140).
func test_magnet_radius_pulls_crystals() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var gem: XpGem = main.drop_xp_gem(player.global_position + Vector2(130.0, 0.0), 1)
	assert_object(gem).is_not_null()
	gem.set_physics_process(false)
	gem.advance(1.0 / 60.0)
	assert_bool(gem.is_attracted()).is_false()
	main.toggle_tempo()
	gem.advance(1.0 / 60.0)
	assert_bool(gem.is_attracted()).is_true()


# --- Spawner ------------------------------------------------------------------------------------

func test_intervals_divided_by_k() -> void:
	var spawner: Spawner = auto_free(Spawner.new()) as Spawner
	for id: String in Tempo.MODES:
		var k: float = Tempo.spawn_multiplier(id)
		spawner.set_tempo_multiplier(k)
		assert_float(spawner.interval_for("giant_rat", 0.0)).is_equal_approx(1.5 / k, 0.0001)
		assert_float(spawner.interval_for("giant_rat", 360.0)).is_equal_approx(0.5 / k, 0.0001)
		assert_float(spawner.interval_for("giant_rat", 180.0)).is_equal_approx(1.0 / k, 0.0001)
		assert_float(spawner.interval_for("wolf", 90.0)).is_equal_approx(4.0 / k, 0.0001)
	assert_float(spawner.interval_for("giant_rat", 0.0)).is_equal_approx(0.7, 0.0001)  # very fast
	spawner.spawn_rate_multiplier = 1.5  # DM Roll Ambush multiplies with the tempo
	assert_float(spawner.interval_for("wolf", 90.0)).is_equal_approx(4.0 / (2.142857 * 1.5), 0.001)


# Switching the tempo shortens the wait already counted for the other roles at once, not the minute
# a role first comes.
func test_switch_rescales_waits_not_first_minutes() -> void:
	var spawner: Spawner = auto_free(Spawner.new()) as Spawner
	spawner.spawn_ids = []
	spawner.skip_to(61.0)
	spawner._next_at["wolf"] = 65.0
	spawner._next_at["zombie"] = 150.0  # comes at 2:30
	spawner.set_tempo_multiplier(2.0)
	assert_float(spawner._next_at["wolf"]).is_equal_approx(63.0, 0.0001)
	assert_float(spawner._next_at["zombie"]).is_equal(150.0)


# More rats per minute in a faster mode (same seconds, k times the enemies).
func test_faster_mode_spawns_more() -> void:
	var counts: Array[int] = []
	for id: String in Tempo.MODES:
		var main: Node2D = _main()
		var spawner: Spawner = main.get_node("Spawner") as Spawner
		Tempo.current = id
		main.apply_tempo()
		spawner.running = true
		var before: int = spawner.alive_count()
		for i: int in 30 * 60:
			spawner.advance(1.0 / 60.0)
		counts.append(spawner.alive_count() - before)
		spawner.stop()
		for enemy: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
			enemy.remove_from_group(Enemy.GROUP)
	assert_int(counts[0]).is_between(19, 21)  # 30 s at 1.5 → 1.42 s
	assert_int(counts[1]).is_between(29, 32)  # ×1.5
	assert_int(counts[2]).is_between(41, 45)  # ×2.14


# The 150 cap stays in every mode; a refused stream enemy reports cap_hit (bot «BOT cap hit»).
func test_cap_150_stays_and_reports() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	main.toggle_tempo()
	main.toggle_tempo()  # very fast
	assert_int(spawner.max_alive).is_equal(150)
	var hits: Array[int] = [0]
	spawner.cap_hit.connect(func() -> void: hits[0] += 1)
	while spawner.alive_count() < 150:
		var rat: Enemy = spawner.spawn("giant_rat")
		rat.set_physics_process(false)
	assert_object(spawner.spawn("giant_rat")).is_null()
	assert_int(spawner.alive_count()).is_equal(150)
	assert_int(hits[0]).is_equal(1)
	for enemy: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		enemy.remove_from_group(Enemy.GROUP)


# --- Bot ------------------------------------------------------------------------------------------

func test_bot_tempo_flag() -> void:
	assert_str(Tempo.from_args(["--bot", "--tempo=very_fast"])).is_equal("very_fast")
	assert_str(Tempo.from_args(["--tempo=fast"])).is_equal("fast")
	assert_str(Tempo.from_args(["--tempo=warp"])).is_empty()
	assert_str(Tempo.from_args(["--bot"])).is_empty()


# Quiet — run time without a kill, a manual cast, a level or a DM Roll; per minute of run.
func test_tempo_log_line() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	spawner.run_time = 10.0
	main.mark_tempo_event()
	spawner.run_time = 17.5
	main.mark_tempo_event()
	spawner.run_time = 20.0
	main.tempo_kills = 30
	main.tempo_casts = 4
	assert_float(main.longest_quiet()).is_equal_approx(10.0, 0.001)
	assert_str(main.tempo_log_line()).is_equal("BOT tempo kills per min 90.0 casts per min 12.0 longest quiet 10.0 s")


# --- Texts ----------------------------------------------------------------------------------------

func test_texts_en_and_ru() -> void:
	var keys: PackedStringArray = ["UI_HINT_TEMPO", "UI_TEMPO_CHANGED"]
	for id: String in Tempo.MODES:
		keys.append(Tempo.name_key(id))
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for key: String in keys:
			assert_str(tr(key)).override_failure_message("%s %s" % [locale, key]).is_not_equal(key)
	TranslationServer.set_locale("ru")
	assert_str(tr("UI_TEMPO_CHANGED") % tr("UI_TEMPO_FAST")).is_equal("Темп: быстрее")
	assert_str(tr("UI_TEMPO_CHANGED") % tr("UI_TEMPO_VERY_FAST")).is_equal("Темп: очень быстро")
	TranslationServer.set_locale("en")
	assert_str(tr("UI_TEMPO_CHANGED") % tr("UI_TEMPO_NOW")).is_equal("Tempo: current")


# The result panels say which tempo the run had.
func test_result_panels_show_tempo() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	main.toggle_tempo()
	hud.show_game_over(65.0)
	assert_array(Array(hud.result_tempo_texts())).is_equal(["Tempo: faster", "Tempo: faster"])
	TranslationServer.set_locale("ru")
	assert_array(Array(hud.result_tempo_texts())).is_equal(["Темп: быстрее", "Темп: быстрее"])


# --- Step 0: spell fixes after the T-019 measure (prototype.md §4b) -------------------------------

func test_step0_data() -> void:
	assert_str(Data.spells["ice_storm"]["params"]["cold_dice"]).is_equal("3d6")
	assert_str(Data.spells["vitriolic_sphere"]["damage_dice"]).is_equal("10d4")
	assert_str(Data.spells["vitriolic_sphere"]["params"]["later_dice"]).is_equal("5d4")
	assert_float(ManualCaster.shot_range("chromatic_orb")).is_equal(675.0)
	assert_float(ManualCaster.shot_range("ice_knife")).is_equal(450.0)
	assert_int(ManualCaster.bolt_directions()).is_equal(16)


# Orb 675 px, Knife 450 px by edge: further — no cast, the slot stays.
func test_orb_and_knife_range() -> void:
	for pair: Array in [["chromatic_orb", 675.0], ["ice_knife", 450.0]]:
		var player: Player = _player()
		var caster: ManualCaster = player.manual_caster
		caster.choose_spell(0, pair[0])
		var rat: Enemy = _enemy(O + Vector2(pair[1] + RAT_RADIUS + 5.0, 0.0))
		assert_int(caster.try_cast(0)).override_failure_message(pair[0]).is_equal(ManualCaster.Result.NO_TARGET)
		assert_int(player.spell_slots.current(1)).is_equal(2)
		rat.global_position = O + Vector2(pair[1] + RAT_RADIUS - 5.0, 0.0)
		assert_int(caster.try_cast(0)).override_failure_message(pair[0]).is_equal(ManualCaster.Result.CAST)
		caster._pending = {}
		rat.remove_from_group(Enemy.GROUP)


# The bolt goes where most enemies are, not through the nearest one.
func test_bolt_densest_of_16_directions() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(2, "lightning_bolt")
	var near: Enemy = _enemy(O + Vector2(80.0, 0.0))
	var crowd: Array[Enemy] = []
	for i: int in 3:
		crowd.append(_enemy(O + Vector2(0.0, -200.0 - 150.0 * i)))
	assert_vector(caster.bolt_direction(O)).is_equal_approx(Vector2.UP, Vector2.ONE * 0.001)
	assert_int(caster.bolt_line_targets(O).size()).is_equal(3)
	var hits: Array[Dictionary] = caster.lightning_bolt(10, UP, O, O + caster.bolt_direction(O))
	var hit_enemies: Array = hits.map(func(hit: Dictionary) -> Enemy: return hit["enemy"])
	assert_array(hit_enemies).contains_exactly_in_any_order(crowd)
	assert_float(near.health).is_equal(near.max_health)
	for enemy: Enemy in crowd + [near]:
		enemy.remove_from_group(Enemy.GROUP)
	assert_vector(caster.bolt_direction(O)).is_equal(Vector2.ZERO)
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.NO_TARGET)


# The puddle centre: the crowd centre when near, else 100 px from the hero towards it.
func test_grease_centre_within_100_px() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var rat: Enemy = _enemy(O + Vector2(60.0, 0.0))
	assert_vector(caster.grease_center(O)).is_equal_approx(O + Vector2(60.0, 0.0), Vector2.ONE * 0.01)
	rat.global_position = O + Vector2(0.0, 400.0)
	assert_vector(caster.grease_center(O)).is_equal_approx(O + Vector2(0.0, 100.0), Vector2.ONE * 0.01)
	rat.remove_from_group(Enemy.GROUP)


# «+1 die» of Ice Knife goes to its 2d6 cold burst (SRD), the 1d10 shard stays; the card says so.
func test_ice_knife_die_goes_to_burst() -> void:
	var player: Player = _player()
	player.manual_caster.choose_spell(0, "ice_knife")
	var caster: SpellCaster = player.spell_caster
	assert_str(caster.burst_damage_for("ice_knife").to_text()).is_equal("2d6")
	assert_bool(caster.upgrade("ice_knife", SpellCaster.UPGRADE_DICE)).is_true()
	assert_int(caster.damage_for("ice_knife").dice).is_equal(1)
	assert_int(caster.burst_damage_for("ice_knife").dice).is_equal(3)
	var card: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "ice_knife",
		"upgrade": SpellCaster.UPGRADE_DICE}, caster)
	assert_str("\n".join(card["lines"])).contains("3–18 → 4–24")  # 3d6 → 4d6
	var target: Enemy = _enemy(O + Vector2(200.0, 0.0))
	var result: Dictionary = player.manual_caster.ice_knife(10, UP, target)
	assert_int(result["hit"]).is_between(1, 10)
	assert_int(result["burst"][0]["amount"]).is_between(3, 18)
	target.remove_from_group(Enemy.GROUP)
