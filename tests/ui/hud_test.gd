extends GdUnitTestSuite
## HUD (T-003): timer m:ss, HP text in en and ru.

const HUD_SCENE: PackedScene = preload("res://game/ui/hud.tscn")


func after_test() -> void:
	TranslationServer.set_locale("en")


func test_format_time() -> void:
	assert_str(Hud.format_time(0.0)).is_equal("0:00")
	assert_str(Hud.format_time(9.9)).is_equal("0:09")
	assert_str(Hud.format_time(65.7)).is_equal("1:05")
	assert_str(Hud.format_time(600.0)).is_equal("10:00")


func test_hp_text_in_both_languages() -> void:
	var hud: Hud = auto_free(HUD_SCENE.instantiate()) as Hud
	add_child(hud)
	hud.set_health(8, 8)
	TranslationServer.set_locale("en")
	assert_str(hud.hp_text()).is_equal("HP 8/8")
	TranslationServer.set_locale("ru")
	assert_str(hud.hp_text()).is_equal("Здоровье 8/8")


func test_game_over_texts() -> void:
	TranslationServer.set_locale("en")
	assert_str(TranslationServer.translate("UI_GAME_OVER")).is_equal("You fell")
	assert_str(TranslationServer.translate("UI_PLAY_AGAIN")).is_equal("Play again")
	TranslationServer.set_locale("ru")
	assert_str(TranslationServer.translate("UI_GAME_OVER")).is_equal("Вы пали")
	assert_str(TranslationServer.translate("UI_PLAY_AGAIN")).is_equal("Ещё раз")
