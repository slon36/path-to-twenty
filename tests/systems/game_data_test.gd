extends GdUnitTestSuite
## GameData (T-002): 8 spells and 6 enemies from prototype.md, all template columns,
## name keys in translations.csv, error on a missing column.
## T-004: autoload Data, column hp_base (was hp_base), spell params parsed into a Dictionary.

const GAME_DATA_SCRIPT: GDScript = preload("res://game/systems/game_data.gd")

const TRANSLATIONS_PATH: String = "res://data/translations.csv"
const BROKEN_PATH: String = "user://t002_broken_enemies.csv"


func after() -> void:
	if FileAccess.file_exists(BROKEN_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BROKEN_PATH))


func _loaded() -> Node:
	var data: Node = auto_free(GAME_DATA_SCRIPT.new())
	assert_bool(data.load_all()).is_true()
	return data


func _translation_keys() -> Dictionary:
	var keys: Dictionary = {}
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	assert_object(file).is_not_null()
	file.get_csv_line()  # header keys,en,ru
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() == 3:
			keys[line[0]] = line
	return keys


## T-018: + Burning Hands and Lightning Bolt (D-040, prototype.md §4b).
## T-019: + Chromatic Orb, Ice Knife, Grease, Ice Storm, Vitriolic Sphere (D-041); Thunderwave and
## Burning Hands stay in the table, switched off.
func test_exactly_10_spells_and_6_enemies() -> void:
	var data: Node = _loaded()
	assert_int(data.spells.size()).is_equal(17)
	assert_int(data.enemies.size()).is_equal(6)
	assert_array(data.spells.keys()).contains_exactly_in_any_order([
		"fire_bolt", "ray_of_frost", "shocking_grasp", "magic_missile",
		"scorching_ray", "thunderwave", "misty_step", "fireball", "burning_hands", "lightning_bolt",
		"chromatic_orb", "ice_knife", "grease", "ice_storm", "vitriolic_sphere", "web", "hold_person",
	])
	for id: String in ["thunderwave", "burning_hands"]:
		assert_str(data.spells[id]["status"]).is_equal("выключено (D-041)")
	assert_array(data.enemies.keys()).contains_exactly_in_any_order([
		"giant_rat", "wolf", "goblin_archer", "zombie", "ogre", "bone_warden",
	])


func test_every_row_has_all_columns() -> void:
	var data: Node = _loaded()
	for id: String in data.spells:
		var row: Dictionary = data.spells[id]
		for column: String in GAME_DATA_SCRIPT.SPELL_COLUMNS:
			assert_bool(row.has(column)).override_failure_message("spell %s: no column %s" % [id, column]).is_true()
		assert_str(row["id"]).is_equal(id)
	for id: String in data.enemies:
		var row: Dictionary = data.enemies[id]
		for column: String in GAME_DATA_SCRIPT.ENEMY_COLUMNS:
			assert_bool(row.has(column)).override_failure_message("enemy %s: no column %s" % [id, column]).is_true()
		assert_str(row["id"]).is_equal(id)


func test_spot_values_from_prototype() -> void:
	var data: Node = _loaded()
	assert_str(data.spells["fireball"]["damage_dice"]).is_equal("8d6")
	assert_str(data.spells["fireball"]["save"]).is_equal("DEX")
	assert_str(data.spells["thunderwave"]["trigger"]).is_equal("manual")
	assert_str(data.spells["fire_bolt"]["numbers_from"]).is_equal("prototype.md, стартовое")
	assert_str(data.spells["fire_bolt"]["status"]).is_equal("в прототипе")
	assert_str(data.enemies["ogre"]["hp_base"]).is_equal("200")
	assert_str(data.enemies["zombie"]["ac"]).is_equal("8")
	# prototype.md §6, version 1.2 (T-003)
	assert_str(data.enemies["giant_rat"]["hp_base"]).is_equal("7")
	assert_str(data.enemies["giant_rat"]["ac"]).is_equal("13")
	assert_str(data.enemies["wolf"]["ac"]).is_equal("12")
	assert_str(data.enemies["goblin_archer"]["ac"]).is_equal("12")
	assert_str(data.enemies["bone_warden"]["role"]).is_equal("boss")


func test_every_id_has_name_keys_in_en_and_ru() -> void:
	var data: Node = _loaded()
	var keys: Dictionary = _translation_keys()
	var expected: Array[String] = []
	for id: String in data.spells:
		expected.append("SPELL_%s_NAME" % id.to_upper())
	for id: String in data.enemies:
		expected.append("ENEMY_%s_NAME" % id.to_upper())
	for key: String in expected:
		assert_bool(keys.has(key)).override_failure_message("no translation key %s" % key).is_true()
		if keys.has(key):
			var line: PackedStringArray = keys[key]
			assert_str(line[1].strip_edges()).override_failure_message("%s: empty en" % key).is_not_empty()
			assert_str(line[2].strip_edges()).override_failure_message("%s: empty ru" % key).is_not_empty()


func test_names_match_csv() -> void:
	var data: Node = _loaded()
	var keys: Dictionary = _translation_keys()
	assert_str(keys["SPELL_FIREBALL_NAME"][1]).is_equal(data.spells["fireball"]["name_en"])
	assert_str(keys["SPELL_FIREBALL_NAME"][2]).is_equal("Огненный шар")
	assert_str(keys["ENEMY_GIANT_RAT_NAME"][2]).is_equal(data.enemies["giant_rat"]["name_ru"])


func test_missing_column_is_reported() -> void:
	var file: FileAccess = FileAccess.open(BROKEN_PATH, FileAccess.WRITE)
	file.store_line("id,name_en,name_ru")
	file.store_line("giant_rat,Giant Rat,Гигантская крыса")
	file.close()
	var result: Array = []
	await assert_error(func() -> void: result.append(GAME_DATA_SCRIPT.load_table(BROKEN_PATH, GAME_DATA_SCRIPT.ENEMY_COLUMNS))) \
		.is_push_error("GameData: %s is missing columns: role, hp_base, hp_growth_per_min, speed, damage, attack_pattern, ac, save_bonus, first_minute, spawn, xp, teaches, source, numbers_from, status, creature_type" % BROKEN_PATH)
	assert_int(result.size()).is_equal(1)
	assert_bool((result[0] as Dictionary).is_empty()).is_true()


func test_autoload_data_is_registered_and_loaded() -> void:
	assert_object(Data).is_not_null()
	assert_object(Data.get_script()).is_equal(GAME_DATA_SCRIPT)
	assert_int(Data.spells.size()).is_equal(17)
	assert_int(Data.enemies.size()).is_equal(6)


# (з) T-004: the column is called hp_base and the enemy reads it.
func test_hp_base_column_is_used() -> void:
	assert_bool(GAME_DATA_SCRIPT.ENEMY_COLUMNS.has("hp_base")).is_true()
	assert_bool(GAME_DATA_SCRIPT.ENEMY_COLUMNS.has("hp_at_min1")).is_false()
	assert_bool(Data.enemies["giant_rat"].has("hp_at_min1")).is_false()
	assert_str(Data.enemies["giant_rat"]["hp_base"]).is_equal("7")
	var rat: Enemy = auto_free(preload("res://game/enemies/enemy.tscn").instantiate()) as Enemy
	assert_bool(rat.setup("giant_rat", 0.0)).is_true()
	assert_float(rat.max_health).is_equal_approx(7.0, 0.0001)


# (б) params from templates.md, as given in T-004.
func test_spell_params_are_parsed() -> void:
	var fire_bolt: Dictionary = Data.spells["fire_bolt"]["params"]
	assert_dict(fire_bolt).is_equal({"projectile_speed": 750, "cantrip_scale_lvl": 5})
	var frost: Dictionary = Data.spells["ray_of_frost"]["params"]
	assert_dict(frost).is_equal({"projectile_speed": 900, "slow": 0.3, "slow_s": 2, "cantrip_scale_lvl": 5})
	assert_float(frost["slow"]).is_equal_approx(0.3, 0.0001)
	assert_dict(Data.spells["shocking_grasp"]["params"]).is_equal({"cantrip_scale_lvl": 5, "shocked_s": 0.6})
	var missile: Dictionary = Data.spells["magic_missile"]["params"]
	assert_dict(missile).is_equal({"homing": true, "projectile_speed": 550})
	assert_bool(missile["homing"] is bool).is_true()
	assert_dict(Data.spells["thunderwave"]["params"]).is_equal({"knockback_px": 150, "synergy_burning_dice": "2d6"})
	assert_dict(Data.spells["misty_step"]["params"]).is_equal({"teleport_px": 200})
	assert_dict(Data.spells["scorching_ray"]["params"]).is_equal(
		{"projectile_speed": 900, "spread_targets": true, "burning_dps": 1, "burning_s": 3})
	assert_dict(Data.spells["fireball"]["params"]).is_equal({"target_range_px": 500, "travel_s": 0.25})


func test_parse_params_value_types() -> void:
	var params: Dictionary = GAME_DATA_SCRIPT.parse_params("a=1; b=0.5 ;c=true;d=false;e=fire")
	assert_dict(params).is_equal({"a": 1, "b": 0.5, "c": true, "d": false, "e": "fire"})
	assert_bool(params["a"] is int).is_true()
	assert_bool(params["b"] is float).is_true()
	assert_dict(GAME_DATA_SCRIPT.parse_params("")).is_empty()


func test_broken_params_are_reported() -> void:
	var result: Array = []
	await assert_error(func() -> void: result.append(GAME_DATA_SCRIPT.parse_params("speed"))) \
		.is_push_error("GameData: cannot parse params 'speed'")
	assert_dict(result[0]).is_empty()


# T-005: experience per role (prototype.md §2 via T-005): rat 1, wolf and archer 2, zombie 3, ogre 25.
func test_xp_column_per_role() -> void:
	assert_bool(GAME_DATA_SCRIPT.ENEMY_COLUMNS.has("xp")).is_true()
	var expected: Dictionary = {"giant_rat": "1", "wolf": "2", "goblin_archer": "2", "zombie": "3", "ogre": "25"}
	for id: String in expected:
		assert_str(Data.enemies[id]["xp"]).is_equal(expected[id])
