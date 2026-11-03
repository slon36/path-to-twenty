class_name GameData
extends RefCounted
## Loads content tables data/spells.csv and data/enemies.csv into dictionaries by id (T-002).
## Columns — docs/templates.md («Заклинание», «Враг»). Values are kept as strings;
## the systems that use them convert numbers themselves.
## A missing column, a broken row or a duplicate id is reported with push_error.

const SPELLS_PATH: String = "res://data/spells.csv"
const ENEMIES_PATH: String = "res://data/enemies.csv"

const SPELL_COLUMNS: PackedStringArray = [
	"id", "name_en", "name_ru", "class", "circle", "school", "trigger", "slot_cost",
	"cooldown_s", "damage_dice", "damage_type", "area", "radius_px", "save", "condition",
	"upgrades", "synergy", "source", "numbers_from", "status",
]
const ENEMY_COLUMNS: PackedStringArray = [
	"id", "name_en", "name_ru", "role", "hp_at_min1", "hp_growth_per_min", "speed", "damage",
	"attack_pattern", "ac", "save_bonus", "first_minute", "teaches", "source", "numbers_from",
	"status",
]

## spell id → {column: value}
var spells: Dictionary[String, Dictionary] = {}
## enemy id → {column: value}
var enemies: Dictionary[String, Dictionary] = {}


## Loads both tables. Returns false if any table failed (details are in the output).
func load_all() -> bool:
	spells = load_table(SPELLS_PATH, SPELL_COLUMNS)
	enemies = load_table(ENEMIES_PATH, ENEMY_COLUMNS)
	return not spells.is_empty() and not enemies.is_empty()


## Reads a CSV with a header row. Every column from required_columns must be present,
## otherwise the error is printed and an empty dictionary is returned.
static func load_table(path: String, required_columns: PackedStringArray) -> Dictionary[String, Dictionary]:
	var result: Dictionary[String, Dictionary] = {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("GameData: cannot open %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return result

	var header: PackedStringArray = file.get_csv_line()
	for i: int in header.size():
		header[i] = header[i].strip_edges()
	var missing: PackedStringArray = []
	for column: String in required_columns:
		if not header.has(column):
			missing.append(column)
	if not missing.is_empty():
		push_error("GameData: %s is missing columns: %s" % [path, ", ".join(missing)])
		return result

	var line_number: int = 1
	while not file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		line_number += 1
		if line.size() == 1 and line[0].strip_edges().is_empty():
			continue  # empty line, usually the last one
		if line.size() != header.size():
			push_error("GameData: %s line %d has %d values, expected %d" % [path, line_number, line.size(), header.size()])
			continue
		var row: Dictionary = {}
		for i: int in header.size():
			row[header[i]] = line[i].strip_edges()
		var id: String = row["id"]
		if id.is_empty():
			push_error("GameData: %s line %d has an empty id" % [path, line_number])
			continue
		if result.has(id):
			push_error("GameData: %s line %d duplicates id %s" % [path, line_number, id])
			continue
		result[id] = row
	return result
