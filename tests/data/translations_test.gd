extends GdUnitTestSuite
## Checks data/translations.csv: every key has both en and ru filled.

const CSV_PATH: String = "res://data/translations.csv"


func _read_rows() -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var file: FileAccess = FileAccess.open(CSV_PATH, FileAccess.READ)
	assert_object(file).is_not_null()
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() == 1 and line[0].strip_edges().is_empty():
			continue  # trailing empty line
		rows.append(line)
	return rows


func test_header_is_keys_en_ru() -> void:
	var rows: Array[PackedStringArray] = _read_rows()
	assert_int(rows.size()).is_greater(1)
	assert_array(Array(rows[0])).is_equal(["keys", "en", "ru"])


func test_every_key_has_en_and_ru() -> void:
	var rows: Array[PackedStringArray] = _read_rows()
	var seen: Dictionary = {}
	for i: int in range(1, rows.size()):
		var row: PackedStringArray = rows[i]
		assert_int(row.size()).override_failure_message("Row %d: expected 3 columns, got %d" % [i + 1, row.size()]).is_equal(3)
		if row.size() != 3:
			continue
		var key: String = row[0].strip_edges()
		assert_str(key).override_failure_message("Row %d: empty key" % [i + 1]).is_not_empty()
		assert_bool(seen.has(key)).override_failure_message("Duplicate key %s" % key).is_false()
		seen[key] = true
		assert_str(row[1].strip_edges()).override_failure_message("%s: empty en" % key).is_not_empty()
		assert_str(row[2].strip_edges()).override_failure_message("%s: empty ru" % key).is_not_empty()


func test_required_t001_keys_exist() -> void:
	var keys: Array[String] = []
	for row: PackedStringArray in _read_rows():
		keys.append(row[0])
	assert_array(keys).contains(["GAME_TITLE", "UI_HINT_MOVE", "UI_HINT_LANGUAGE"])


func test_translation_is_loaded_for_both_locales() -> void:
	var previous: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	assert_str(TranslationServer.translate("GAME_TITLE")).is_equal("Path to Twenty")
	TranslationServer.set_locale("ru")
	assert_str(TranslationServer.translate("GAME_TITLE")).is_equal("Путь к Двадцати")
	TranslationServer.set_locale(previous)
