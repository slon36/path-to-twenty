extends GdUnitTestSuite
## T-014 (D-034): fair level-up cards and the bot damage stats.
## (а) «bigger die» steps d4 → d6 → d8 → d10 → d12 and stops at d12; (б) Magic Missile d4 → d6
## keeps +1; (в) «+1 die» is not offered to auto attacks; (г) the card text before → after in en
## and ru; (д) damage stats add up every source and the sum is the damage dealt;
## (е) tools/bot_summary.py reads the damage lines.

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const FRAME: float = 1.0 / 60.0

var _world: Node2D = null


func before_test() -> void:
	_world = auto_free(Node2D.new()) as Node2D
	add_child(_world)


func after_test() -> void:
	TranslationServer.set_locale("en")


func _caster(spells: PackedStringArray) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)
	caster.world = _world
	return caster


func _enemy(id: String, health: float, at: Vector2 = Vector2(5000.0, 0.0)) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	enemy.setup(id, 0.0)
	enemy.max_health = health
	enemy.health = health
	enemy.set_physics_process(false)
	add_child(enemy)
	enemy.global_position = at
	return enemy


func _keys(cards: Array[Dictionary]) -> PackedStringArray:
	var result: PackedStringArray = []
	for card: Dictionary in cards:
		result.append("%s/%s/%s" % [card["type"], card["spell_id"], card.get("upgrade", "")])
	return result


# (а) Ray of Frost d8 → d10 → d12, then no more «bigger die»: neither upgrade() nor a card.
func test_die_size_steps_and_stops_at_d12() -> void:
	assert_int(SpellCaster.step_die(4, 1)).is_equal(6)
	assert_int(SpellCaster.step_die(4, 4)).is_equal(12)
	assert_int(SpellCaster.step_die(10, 3)).is_equal(12)
	var caster: SpellCaster = _caster(["ray_of_frost"])
	var seen: PackedStringArray = [caster.damage_for("ray_of_frost").to_text()]
	while caster.upgrade("ray_of_frost", SpellCaster.UPGRADE_DIE_SIZE):
		seen.append(caster.damage_for("ray_of_frost").to_text())
	assert_array(Array(seen)).is_equal(["1d8", "1d10", "1d12"])
	assert_bool(caster.die_at_cap("ray_of_frost")).is_true()
	assert_bool(caster.can_upgrade("ray_of_frost", SpellCaster.UPGRADE_DIE_SIZE)).is_false()
	assert_bool(caster.can_upgrade("ray_of_frost", SpellCaster.UPGRADE_COOLDOWN)).is_true()
	var keys: PackedStringArray = _keys(LevelUpChoices.candidates(caster, 2))
	assert_bool(keys.has("upgrade/ray_of_frost/die_size")).is_false()
	assert_bool(keys.has("upgrade/ray_of_frost/cooldown")).is_true()
	# Fire Bolt: one step only (d10 → d12); the level 5 die stays on top (2d12).
	var bolt: SpellCaster = _caster(["fire_bolt"])
	assert_bool(bolt.upgrade("fire_bolt", SpellCaster.UPGRADE_DIE_SIZE)).is_true()
	assert_bool(bolt.upgrade("fire_bolt", SpellCaster.UPGRADE_DIE_SIZE)).is_false()
	bolt.hero_level = 5
	assert_str(bolt.damage_for("fire_bolt").to_text()).is_equal("2d12")


# (б) Magic Missile: 3x1d4+1 → 3x1d6+1 → … → 3x1d12+1, the +1 stays; Scorching Ray 2d6 → 2d8.
func test_magic_missile_keeps_flat_bonus() -> void:
	var caster: SpellCaster = _caster(["magic_missile", "scorching_ray"])
	var seen: PackedStringArray = []
	while caster.upgrade("magic_missile", SpellCaster.UPGRADE_DIE_SIZE):
		seen.append(caster.damage_for("magic_missile").to_text())
	assert_array(Array(seen)).is_equal(["3x1d6+1", "3x1d8+1", "3x1d10+1", "3x1d12+1"])
	assert_int(caster.damage_for("magic_missile").flat).is_equal(1)
	caster.upgrade("scorching_ray", SpellCaster.UPGRADE_DIE_SIZE)
	assert_str(caster.damage_for("scorching_ray").to_text()).is_equal("3x2d8")


# (в) Auto attacks never get «+1 die»; manual spells get only «+1 die», never «bigger die».
func test_plus_one_die_not_for_auto_attacks() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	var caster: SpellCaster = player.spell_caster
	for id: String in LevelUpChoices.NEW_SPELL_POOL:
		caster.learn(id)
	player.experience.add(player.experience.thresholds[3] - player.experience.total)  # level 5
	assert_bool(caster.knows_manual("fireball")).is_true()
	var keys: PackedStringArray = _keys(LevelUpChoices.candidates(caster, 5))
	for id: String in LevelUpChoices.NEW_SPELL_POOL:
		assert_bool(keys.has("upgrade/%s/dice" % id)).override_failure_message(id).is_false()
		assert_bool(caster.can_upgrade(id, SpellCaster.UPGRADE_DICE)).override_failure_message(id).is_false()
		assert_bool(keys.has("upgrade/%s/die_size" % id)).override_failure_message(id).is_true()
	for id: String in ["chromatic_orb", "fireball"]:  # T-019: button 1 default (D-041)
		assert_bool(keys.has("upgrade/%s/dice" % id)).override_failure_message(id).is_true()
		assert_bool(keys.has("upgrade/%s/die_size" % id)).override_failure_message(id).is_false()


# (г) Card text before → after: Fire Bolt 1–10 → 1–12, Magic Missile 2–5 → 2–7, en and ru.
func test_die_size_card_text_en_and_ru() -> void:
	var caster: SpellCaster = _caster(["fire_bolt", "magic_missile"])
	var bolt: Dictionary = {"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "fire_bolt", "upgrade": SpellCaster.UPGRADE_DIE_SIZE}
	var missile: Dictionary = {"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "magic_missile", "upgrade": SpellCaster.UPGRADE_DIE_SIZE}
	TranslationServer.set_locale("en")
	assert_array(Array(CardText.describe(bolt, caster)["lines"])).is_equal(
		["Bigger damage die", "Damage 1–10 → 1–12 (avg 5.5 → 6.5)"])
	assert_array(Array(CardText.describe(missile, caster)["lines"])).is_equal(
		["Bigger damage die", "Damage 3 × 2–5 → 3 × 2–7 (avg 10.5 → 13.5)"])
	TranslationServer.set_locale("ru")
	assert_array(Array(CardText.describe(bolt, caster)["lines"])).is_equal(
		["Кубик урона крупнее", "Урон 1–10 → 1–12 (в среднем 5,5 → 6,5)"])
	assert_array(Array(CardText.describe(missile, caster)["lines"])).is_equal(
		["Кубик урона крупнее", "Урон 3 × 2–5 → 3 × 2–7 (в среднем 10,5 → 13,5)"])


# (д) Every source adds up; the sum is the health the enemies lost (overkill not counted).
func test_damage_stats_sum_all_sources() -> void:
	var stats: DamageStats = DamageStats.new()
	var rat: Enemy = _enemy("giant_rat", 100000.0)
	var ogre: Enemy = _enemy("ogre", 100000.0, Vector2(0.0, 5000.0))
	var weak: Enemy = _enemy("giant_rat", 5.0, Vector2(-5000.0, 0.0))
	for enemy: Enemy in [rat, ogre, weak]:
		stats.watch(enemy)
	rat.take_damage(7, false, Enemy.HitStyle.NORMAL, "fire_bolt")
	rat.take_damage(11, false, Enemy.HitStyle.NORMAL, "fireball")
	rat.take_damage(4, false, Enemy.HitStyle.SYNERGY, ManualCaster.SYNERGY_SOURCE)
	rat.take_damage(3)  # no source → other
	ogre.take_damage(20, false, Enemy.HitStyle.NORMAL, "thunderwave")
	weak.take_damage(50, false, Enemy.HitStyle.NORMAL, "magic_missile")  # only 5 health left
	ogre.apply_burning(1, 3.0)
	for i: int in 200:
		ogre.tick_status(FRAME)
	# A real cast: the projectile carries its spell id.
	var caster: SpellCaster = _caster(["ray_of_frost"])
	var target: Enemy = _enemy("giant_rat", 100000.0, Vector2(30.0, 0.0))
	stats.watch(target)
	var shots: Array[Projectile] = caster.cast("ray_of_frost", target)
	shots[0].strike(target)
	var frost: int = roundi(100000.0 - target.health)
	assert_int(stats.by_source("fire_bolt")).is_equal(7)
	assert_int(stats.by_source("fireball")).is_equal(11)
	assert_int(stats.by_source("synergy")).is_equal(4)
	assert_int(stats.by_source("other")).is_equal(3)
	assert_int(stats.by_source("thunderwave")).is_equal(20)
	assert_int(stats.by_source("magic_missile")).is_equal(5)
	assert_int(stats.by_source("burning")).is_equal(3)
	assert_int(stats.by_source("ray_of_frost")).is_equal(frost)
	var lost: float = (100000.0 - rat.health) + (100000.0 - ogre.health) + 5.0 + frost
	assert_int(stats.total()).is_equal(roundi(lost))
	var sum: int = 0
	for source: String in DamageStats.SOURCES:
		sum += stats.by_source(source)
	assert_int(sum).is_equal(stats.total())
	assert_int(stats.by_target("ogre")).is_equal(23)
	assert_int(stats.by_target("boss")).is_equal(0)
	var lines: PackedStringArray = stats.log_lines(10.0)
	assert_int(lines.size()).is_equal(DamageStats.SOURCES.size() + 1 + DamageStats.TARGETS.size())
	assert_str(lines[0]).is_equal("BOT damage fire_bolt 7 (%.1f%%)" % (700.0 / stats.total()))
	assert_str(lines[DamageStats.SOURCES.size()]).is_equal(
		"BOT damage total %d dps %.1f" % [stats.total(), stats.total() / 10.0])
	assert_array(Array(lines)).contains(["BOT damage vs ogre 23", "BOT damage vs boss 0"])


# (е) bot_summary.py averages the damage lines over the seeds.
# T-015: without a working python3 (a Mac without the developer tools) the test is skipped, not failed.
func test_bot_summary_reads_damage_lines(do_skip := not has_python3(), skip_reason := "python3 is not available") -> void:
	var reports: String = ProjectSettings.globalize_path("res://reports")
	DirAccess.make_dir_recursive_absolute(reports)
	var logs: Array[String] = [
		"BOT damage fire_bolt 300 (75.0%)\nBOT damage burning 100 (25.0%)\nBOT damage total 400 dps 2.0\nBOT damage vs ogre 50\nBOT end at 200.0 s level 3\n",
		"BOT damage fire_bolt 500 (83.3%)\nBOT damage burning 100 (16.7%)\nBOT damage total 600 dps 3.0\nBOT damage vs ogre 70\nBOT end at 200.0 s level 3\n",
	]
	for i: int in logs.size():
		var file: FileAccess = FileAccess.open("%s/bot_t014selftest_seed%d.log" % [reports, i + 1], FileAccess.WRITE)
		file.store_string(logs[i])
		file.close()
	var output: Array = []
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tools/bot_summary.py"),
		"t014selftest", "1", "2"], output, true)
	for i: int in logs.size():
		DirAccess.remove_absolute("%s/bot_t014selftest_seed%d.log" % [reports, i + 1])
	assert_int(code).override_failure_message("python3 failed: %s" % str(output)).is_equal(0)
	var text: String = "\n".join(output)
	assert_str(text).contains("fire_bolt       |       400 |  80.0%")
	assert_str(text).contains("burning         |       100 |  20.0%")
	assert_str(text).contains("total           |     500.0")
	assert_str(text).contains("dps             |       2.5")
	assert_str(text).contains("vs ogre         |      60.0")
	assert_str(text).not_contains("seed 1: damage")


## True when `python3 --version` runs and exits with 0 (on macOS without the developer tools
## /usr/bin/python3 is a stub that only offers to install them and exits with an error).
static func has_python3() -> bool:
	var output: Array = []
	return OS.execute("python3", ["--version"], output, true) == 0
