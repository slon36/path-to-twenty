class_name RunJournal
extends RefCounted
## Run journal (T-023, D-027, prototype.md §9): what happened in a run, for the results screen and two
## files — user://runs.csv (a row per run) and user://choices.csv (a row per choice: level cards, subclass,
## spell of a button, scroll). The owner fills the D-027 criteria from them; the designer sees the choices
## and the damage of live players, not only of the bot. Columns — docs/conventions.md §9a.
## The main scene owns one journal per run: it feeds the events (natural 20s, the ogre and boss kills,
## FPS, modes) and writes the run row once, when the scene leaves the tree (play again, window closed,
## the end of a bot run). Choices are written at once (a closed window keeps them).

const RUNS_FILE: String = "runs.csv"
const CHOICES_FILE: String = "choices.csv"
const DEFAULT_FOLDER: String = "user://"
const RUNS_HEADER: PackedStringArray = [
	"date", "duration_s", "outcome", "level", "subclass", "key1", "key2", "key3", "tempo", "dice_mode",
	"nat20_total", "nat20_cast", "nat20_dm_roll", "nat20_chest", "ogre_killed_s", "boss_killed_s",
	"hp_lost_total", "hp_lost_top3", "replay_after_s", "overkill_total", "overkill_by_source", "min_fps",
	"seed", "bot",
]
const CHOICES_HEADER: PackedStringArray = [
	"run_date", "time_s", "level", "kind", "offered", "taken", "bot",
]
## Outcomes of a run (column outcome): the hero fell, the boss died, the window closed (or the bot run
## ended) before either.
const OUTCOME_DEATH: String = "death"
const OUTCOME_VICTORY: String = "victory"
const OUTCOME_QUIT: String = "quit"
## Kinds of a choice (column kind).
const KIND_CARD: String = "card"
const KIND_SUBCLASS: String = "subclass"
const KIND_SPELL: String = "spell"
const KIND_SCROLL: String = "scroll"
## Where natural 20s come from (results screen and columns nat20_*).
const NAT20_CAST: String = "cast"
const NAT20_DM_ROLL: String = "dm_roll"
const NAT20_CHEST: String = "chest"
## Separator of the items inside one field (hp_lost_top3, offered, …).
const LIST_SEPARATOR: String = "; "
## FPS is not counted for the first seconds of a run (loading, the first frames), real time.
const FPS_WARMUP_SECONDS: float = 2.0
## How many damage sources the results screen shows; hp sources in the row.
const DAMAGE_TOP: int = 5
const HP_TOP: int = 3

## Folder of the two files (tests write elsewhere).
var folder: String = DEFAULT_FOLDER
## Local date and time the run started: «2026-11-08 21:05:33».
var started: String = ""
var seed_value: int = 0
var bot: bool = false
## Natural 20s by where they came from.
var nat20: Dictionary[String, int] = {NAT20_CAST: 0, NAT20_DM_ROLL: 0, NAT20_CHEST: 0}
## Run time of the first ogre kill and of the boss kill, s; −1 — not yet.
var ogre_killed_at: float = -1.0
var boss_killed_at: float = -1.0
## Tempo modes and cast die modes of the run, in the order they were used (F7 / F2 can change them).
var tempos: PackedStringArray = []
var dice_modes: PackedStringArray = []
## Lowest FPS of the run after the warm-up; 0 — not measured yet.
var min_fps: int = 0
## Real time the results screen showed (Time.get_ticks_msec), −1 — not shown.
var results_shown_msec: int = -1
## Seconds from the results screen to «play again»; −1 — not pressed (empty in the row).
var replay_after: float = -1.0
var _written: bool = false
## The choice on screen now: {"kind", "level", "time", "offered"}; empty when none.
var _offer: Dictionary = {}


func _init(run_seed: int = 0, is_bot: bool = false, journal_folder: String = DEFAULT_FOLDER) -> void:
	seed_value = run_seed
	bot = is_bot
	folder = journal_folder
	started = Time.get_datetime_string_from_system(false, true)


# --- CSV ----------------------------------------------------------------------------------------

## One CSV field: quoted when it has a comma, a quote or a line break (quotes doubled, RFC 4180).
static func csv_field(value: Variant) -> String:
	var text: String = str(value)
	if text.contains(",") or text.contains("\"") or text.contains("\n") or text.contains("\r"):
		return "\"%s\"" % text.replace("\"", "\"\"")
	return text


static func csv_line(fields: Array) -> String:
	var parts: PackedStringArray = []
	for field: Variant in fields:
		parts.append(csv_field(field))
	return ",".join(parts)


## Appends a row to a CSV file; a new file starts with the header. Returns false when it cannot write.
static func append_row(path: String, header: PackedStringArray, fields: Array) -> bool:
	var exists: bool = FileAccess.file_exists(path)
	if not exists:
		DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if file == null:
		push_warning("RunJournal: cannot write %s (%s)" % [path, error_string(FileAccess.get_open_error())])
		return false
	file.seek_end()
	if not exists:
		file.store_line(csv_line(Array(header)))
	file.store_line(csv_line(fields))
	file.close()
	return true


func runs_path() -> String:
	return folder.path_join(RUNS_FILE)


func choices_path() -> String:
	return folder.path_join(CHOICES_FILE)


## Where user:// is on this computer (the report and the owner: macOS —
## ~/Library/Application Support/Godot/app_userdata/Path to Twenty/).
static func user_folder() -> String:
	return ProjectSettings.globalize_path(DEFAULT_FOLDER)


## Pairs [key, amount] of a dictionary, amount > 0, most first (equal — by key).
static func ranked(amounts: Dictionary) -> Array:
	var pairs: Array = []
	for key: Variant in amounts:
		if int(amounts[key]) > 0:
			pairs.append([str(key), int(amounts[key])])
	pairs.sort_custom(func(a: Array, b: Array) -> bool:
		return a[1] > b[1] or (a[1] == b[1] and a[0] < b[0]))
	return pairs


## «a:3; b:2» of the first `count` pairs (all when count < 0).
static func pairs_text(pairs: Array, count: int = -1) -> String:
	var parts: PackedStringArray = []
	for pair: Array in pairs:
		if count >= 0 and parts.size() >= count:
			break
		parts.append("%s:%d" % [pair[0], pair[1]])
	return LIST_SEPARATOR.join(parts)


static func seconds_text(seconds: float) -> String:
	return "" if seconds < 0.0 else "%.1f" % seconds


# --- Events -------------------------------------------------------------------------------------

func add_nat20(where: String) -> void:
	nat20[where] = nat20.get(where, 0) + 1


func nat20_total() -> int:
	var sum: int = 0
	for where: String in nat20:
		sum += nat20[where]
	return sum


func note_ogre_killed(run_time: float) -> void:
	if ogre_killed_at < 0.0:
		ogre_killed_at = run_time


func note_boss_killed(run_time: float) -> void:
	if boss_killed_at < 0.0:
		boss_killed_at = run_time


## A tempo or cast die mode in use now (kept once, in order).
func note_tempo(id: String) -> void:
	if not tempos.has(id):
		tempos.append(id)


func note_dice_mode(id: String) -> void:
	if not dice_modes.has(id):
		dice_modes.append(id)


## FPS now (Engine.get_frames_per_second); real_seconds — real time since the run began.
func note_fps(fps: float, real_seconds: float) -> void:
	if real_seconds < FPS_WARMUP_SECONDS or fps <= 0.0:
		return
	var value: int = roundi(fps)
	min_fps = value if min_fps == 0 else mini(min_fps, value)


## The results screen is on screen now (real time).
func note_results_shown(now_msec: int) -> void:
	if results_shown_msec < 0:
		results_shown_msec = now_msec


## «Play again» was pressed now (real time): the seconds since the results screen.
func note_replay(now_msec: int) -> void:
	if results_shown_msec >= 0 and replay_after < 0.0:
		replay_after = (now_msec - results_shown_msec) / 1000.0


# --- Choices ------------------------------------------------------------------------------------

## A choice opened: what is offered (texts, in card order).
func offer(kind: String, level: int, run_time: float, offered: PackedStringArray) -> void:
	_offer = {"kind": kind, "level": level, "time": run_time, "offered": offered.duplicate()}


func has_offer(kind: String) -> bool:
	return not _offer.is_empty() and _offer["kind"] == kind


## The open choice was made: its row (written at once when write is true). Returns the row, or [] when no
## choice of this kind is open.
func take(kind: String, taken: String, write: bool = true) -> Array:
	if not has_offer(kind):
		return []
	var row: Array = choice_row(_offer["kind"], _offer["level"], _offer["time"], _offer["offered"], taken)
	_offer = {}
	if write:
		append_row(choices_path(), CHOICES_HEADER, row)
	return row


func choice_row(kind: String, level: int, run_time: float, offered: PackedStringArray, taken: String) -> Array:
	return [started, "%.1f" % run_time, level, kind, LIST_SEPARATOR.join(offered), taken, 1 if bot else 0]


# --- Run row ------------------------------------------------------------------------------------

## The row of runs.csv. summary — Main.run_summary(); damage — the run's DamageStats.
func run_row(summary: Dictionary, damage: DamageStats, hp_lost_by_source: Dictionary) -> Array:
	var keys: Array = []
	for button: Dictionary in summary.get("buttons", []):
		keys.append(button_text(button))
	while keys.size() < 3:
		keys.append("")
	var hp_lost: int = 0
	for source: String in hp_lost_by_source:
		hp_lost += int(hp_lost_by_source[source])
	return [
		started, "%.1f" % float(summary.get("seconds", 0.0)), summary.get("outcome", OUTCOME_QUIT),
		summary.get("level", 1), summary.get("subclass", ""), keys[0], keys[1], keys[2],
		"+".join(tempos), "+".join(dice_modes),
		nat20_total(), nat20[NAT20_CAST], nat20[NAT20_DM_ROLL], nat20[NAT20_CHEST],
		seconds_text(ogre_killed_at), seconds_text(boss_killed_at),
		hp_lost, pairs_text(ranked(hp_lost_by_source), HP_TOP), seconds_text(replay_after),
		damage.overkill_total(), pairs_text(damage.overkill_ranked()),
		"" if min_fps == 0 else str(min_fps), seed_value, 1 if bot else 0,
	]


## Writes the run row once (later calls do nothing). Returns true when it wrote now.
func write_run(summary: Dictionary, damage: DamageStats, hp_lost_by_source: Dictionary) -> bool:
	if _written:
		return false
	_written = true
	return append_row(runs_path(), RUNS_HEADER, run_row(summary, damage, hp_lost_by_source))


func is_written() -> bool:
	return _written


## Button in a row: its spell id, «chromatic_orb:fire» with the element; "" for a closed button.
static func button_text(button: Dictionary) -> String:
	if not button.get("unlocked", false):
		return ""
	var id: String = str(button.get("id", ""))
	var element: String = str(button.get("element", ""))
	return id if element.is_empty() else "%s:%s" % [id, element]
