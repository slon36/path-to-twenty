extends GdUnitTestSuite
## Card texts in the simple view (D-030, T-005): ranges, averages, before → after, en and ru;
## every key of the cards exists in both languages.

const TRANSLATIONS_PATH: String = "res://data/translations.csv"


func after_test() -> void:
	TranslationServer.set_locale("en")


func _caster(spells: PackedStringArray = ["fire_bolt"]) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)
	return caster


func test_number_format() -> void:
	TranslationServer.set_locale("en")
	assert_str(CardText.number(5.5)).is_equal("5.5")
	assert_str(CardText.number(28.0)).is_equal("28")
	assert_str(CardText.number(1.0, 1)).is_equal("1.0")
	assert_str(CardText.number(0.85, 1)).is_equal("0.85")
	assert_str(CardText.number(10.5)).is_equal("10.5")
	TranslationServer.set_locale("ru")
	assert_str(CardText.number(5.5)).is_equal("5,5")
	assert_str(CardText.number(1.0, 1)).is_equal("1,0")


func test_new_spell_card_ru() -> void:
	TranslationServer.set_locale("ru")
	var caster: SpellCaster = _caster(["ray_of_frost"])
	var texts: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_SPELL, "spell_id": "fire_bolt"}, caster)
	assert_str(texts["title"]).is_equal("Огненный снаряд")
	assert_str(texts["tag"]).is_equal("Новое заклинание")
	assert_array(Array(texts["lines"])).contains(["Урон 1–10 (в среднем 5,5)", "Перезарядка 1,0 с"])


func test_magic_missile_card_en() -> void:
	TranslationServer.set_locale("en")
	var caster: SpellCaster = _caster()
	var texts: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_SPELL, "spell_id": "magic_missile"}, caster)
	assert_array(Array(texts["lines"])).contains(["Damage 3 × 2–5 (avg 10.5)", "Cooldown 2.0 s"])


func test_upgrade_cards_show_before_and_after() -> void:
	TranslationServer.set_locale("ru")
	var caster: SpellCaster = _caster()
	var dice: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "fire_bolt", "upgrade": SpellCaster.UPGRADE_DIE_SIZE}, caster)
	assert_str(dice["tag"]).is_equal("Улучшение 1/5")
	assert_array(Array(dice["lines"])).is_equal(["Кубик урона крупнее", "Урон 1–10 → 1–12 (в среднем 5,5 → 6,5)"])
	var cooldown: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "fire_bolt", "upgrade": SpellCaster.UPGRADE_COOLDOWN}, caster)
	assert_array(Array(cooldown["lines"])).is_equal(["Перезарядка −15%", "Перезарядка 1,0 с → 0,85 с"])
	TranslationServer.set_locale("en")
	var radius: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "shocking_grasp", "upgrade": SpellCaster.UPGRADE_RADIUS}, caster)
	assert_array(Array(radius["lines"])).is_equal(["Radius +20%", "Radius 110 px → 132 px"])


func test_card_numbers_include_ruin_bonus() -> void:
	TranslationServer.set_locale("en")
	var caster: SpellCaster = _caster()
	caster.add_type_bonus("fire", 2)
	var texts: Dictionary = CardText.describe({"type": LevelUpChoices.TYPE_SPELL, "spell_id": "fire_bolt"}, caster)
	assert_array(Array(texts["lines"])).contains(["Damage 3–12 (avg 7.5)"])


func test_card_keys_exist_in_en_and_ru() -> void:
	var keys: Dictionary = {}
	var file: FileAccess = FileAccess.open(TRANSLATIONS_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() == 3:
			keys[line[0]] = line
	var expected: Array[String] = [
		"UI_LEVEL", "UI_LEVEL_UP_TITLE", "UI_LEVEL_UP_HINT", "UI_CARD_NEW_SPELL", "UI_CARD_UPGRADE",
		"UI_UPGRADE_DICE", "UI_UPGRADE_DIE_SIZE", "UI_UPGRADE_COOLDOWN", "UI_UPGRADE_RADIUS", "UI_CARD_DAMAGE",
		"UI_CARD_DAMAGE_CHANGE", "UI_CARD_COOLDOWN", "UI_CARD_COOLDOWN_CHANGE", "UI_CARD_RADIUS",
		"UI_CARD_RADIUS_CHANGE", "UI_DECIMAL_SEPARATOR", "UI_REWARD_RECEIVED", "UI_REWARD_RUIN",
		"UI_REWARD_ASI", "UI_REWARD_CANTRIPS", "UI_REWARD_FIREBALL",
	]
	for id: String in Data.spells:
		expected.append("SPELL_%s_DESC" % id.to_upper())
	for key: String in expected:
		assert_bool(keys.has(key)).override_failure_message("no key %s" % key).is_true()
		if keys.has(key):
			assert_str(keys[key][1]).override_failure_message("%s: empty en" % key).is_not_empty()
			assert_str(keys[key][2]).override_failure_message("%s: empty ru" % key).is_not_empty()
