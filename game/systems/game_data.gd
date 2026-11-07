extends Node
## Loads content tables data/spells.csv and data/enemies.csv into dictionaries by id (T-002);
## T-009: and data/dm_rolls.csv (DM Roll events; its effect column is parsed like params).
## T-013: and data/subclasses.csv (subclasses of level 3, D-034; effect_params parsed like params).
## T-016: and data/items.csv (magic items of the ogre chest, D-039; params parsed like spells).
## T-020: and data/tempo.csv (tempo modes of F7, D-041, prototype.md §4c; see Tempo).
## T-021: enemies.csv has creature_type (SRD: beast, humanoid, undead, giant — Hold Person targets humanoids).
## Registered as autoload "Data" (T-004; no class_name, conventions.md §4), loaded once at start.
## Columns — docs/templates.md («Заклинание», «Враг»). Values are kept as strings;
## the systems that use them convert numbers themselves. Exception: the spell column params
## ("key=value;key=value") is parsed into a Dictionary (see parse_params).
## A missing column, a broken row or a duplicate id is reported with push_error.

const SPELLS_PATH: String = "res://data/spells.csv"
const ENEMIES_PATH: String = "res://data/enemies.csv"
const DM_ROLLS_PATH: String = "res://data/dm_rolls.csv"
const SUBCLASSES_PATH: String = "res://data/subclasses.csv"
const ITEMS_PATH: String = "res://data/items.csv"
const TEMPO_PATH: String = "res://data/tempo.csv"

const SPELL_COLUMNS: PackedStringArray = [
	"id", "name_en", "name_ru", "class", "circle", "school", "trigger", "slot_cost",
	"cooldown_s", "damage_dice", "damage_type", "area", "radius_px", "save", "condition",
	"upgrades", "synergy", "source", "numbers_from", "status", "params",
]
const ENEMY_COLUMNS: PackedStringArray = [
	"id", "name_en", "name_ru", "role", "hp_base", "hp_growth_per_min", "speed", "damage",
	"attack_pattern", "ac", "save_bonus", "first_minute", "spawn", "xp", "teaches", "source",
	"numbers_from", "status", "creature_type",
]
## DM Roll events (T-009, templates.md «Событие Броска Мастера»).
const DM_ROLL_COLUMNS: PackedStringArray = ["face_from", "face_to", "id", "effect", "duration_s", "tone"]
## Subclasses (T-013, templates.md «Подкласс»): name and text — keys SUBCLASS_<ID>_NAME / _DESC.
const SUBCLASS_COLUMNS: PackedStringArray = ["id", "effect_params"]
## Magic items (T-016, templates.md «Предмет»): name and phrase — keys ITEM_<ID>_NAME / _DESC.
const ITEM_COLUMNS: PackedStringArray = [
	"id", "name_en", "name_ru", "rarity", "charges_max", "regain", "key", "damage_dice", "save",
	"dc", "area_px", "source", "numbers_from", "status", "params",
]

## Tempo modes (T-020, prototype.md §4c): numbers of each lever, see Tempo.
const TEMPO_COLUMNS: PackedStringArray = ["id", "swarm_interval_s", "slot1_recharge_s", "magnet_px", "xp_level2"]

## spell id → {column: value}
var spells: Dictionary[String, Dictionary] = {}
## enemy id → {column: value}
var enemies: Dictionary[String, Dictionary] = {}
## DM Roll event id → {column: value}; effect is parsed into a Dictionary ("xp=2" → {"xp": 2}).
var dm_rolls: Dictionary[String, Dictionary] = {}
## subclass id → {column: value}; effect_params is parsed into a Dictionary, in file order.
var subclasses: Dictionary[String, Dictionary] = {}
## item id → {column: value}; params is parsed into a Dictionary, in file order (T-016).
var items: Dictionary[String, Dictionary] = {}
## tempo mode id → {column: value} (T-020).
var tempo: Dictionary[String, Dictionary] = {}


func _init() -> void:
	load_all()


## Loads all tables. Returns false if any table failed (details are in the output).
func load_all() -> bool:
	spells = load_table(SPELLS_PATH, SPELL_COLUMNS)
	for id: String in spells:
		spells[id]["params"] = parse_params(spells[id]["params"])
	enemies = load_table(ENEMIES_PATH, ENEMY_COLUMNS)
	dm_rolls = load_table(DM_ROLLS_PATH, DM_ROLL_COLUMNS)
	for id: String in dm_rolls:
		dm_rolls[id]["effect"] = parse_params(dm_rolls[id]["effect"])
	subclasses = load_table(SUBCLASSES_PATH, SUBCLASS_COLUMNS)
	for id: String in subclasses:
		subclasses[id]["effect_params"] = parse_params(subclasses[id]["effect_params"])
	items = load_table(ITEMS_PATH, ITEM_COLUMNS)
	for id: String in items:
		items[id]["params"] = parse_params(items[id]["params"])
	tempo = load_table(TEMPO_PATH, TEMPO_COLUMNS)
	return not spells.is_empty() and not enemies.is_empty() and not dm_rolls.is_empty() \
		and not subclasses.is_empty() and not items.is_empty() and not tempo.is_empty()


## Parses the params column (templates.md): "projectile_speed=600;homing=true;slow=0.3" →
## {"projectile_speed": 600, "homing": true, "slow": 0.3}. Integers become int, other numbers
## float, true/false bool, the rest String. Empty text → empty Dictionary.
static func parse_params(text: String) -> Dictionary:
	var result: Dictionary = {}
	for pair: String in text.split(";", false):
		var parts: PackedStringArray = pair.split("=")
		var key: String = parts[0].strip_edges() if parts.size() == 2 else ""
		if key.is_empty():
			push_error("GameData: cannot parse params '%s'" % text)
			continue
		result[key] = parse_value(parts[1].strip_edges())
	return result


static func parse_value(text: String) -> Variant:
	if text.is_valid_int():
		return text.to_int()
	if text.is_valid_float():
		return text.to_float()
	if text == "true" or text == "false":
		return text == "true"
	return text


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
