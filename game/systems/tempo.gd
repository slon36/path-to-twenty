class_name Tempo
extends RefCounted
## Game tempo (T-020, D-041, prototype.md §4c): three modes the owner switches with F7 to choose by
## feel. Numbers — data/tempo.csv (calculation: tools/tempo_presets.py); here only the formulas:
## - enemy stream of every role ×k, k = swarm interval of «now» / swarm interval of the mode
##   (1.5 / 1.0 = ×1.5, 1.5 / 0.7 = ×2.14); every spawn interval is divided by k (Spawner);
## - circle 1 slot recharge, s; crystal magnet radius, px;
## - experience thresholds: level 2 — xp_level2 of the mode, from level 3 — the base thresholds of
##   prototype.md §2 × k, rounded.
## The mode is a static of the session: it survives «play again» and is lost when the game quits
## (like the F2 dice mode). Default — «now» until the owner chooses (prototype.md §4c).

## Modes in F7 order (rows of data/tempo.csv).
const MODES: PackedStringArray = ["now", "fast", "very_fast"]
const DEFAULT: String = "now"

## Mode of this session.
static var current: String = DEFAULT


## Row of a mode in data/tempo.csv; the default row for an unknown id.
static func row(id: String) -> Dictionary:
	return Data.tempo.get(id, Data.tempo.get(DEFAULT, {}))


static func is_mode(id: String) -> bool:
	return MODES.has(id) and Data.tempo.has(id)


## Next mode after `id` for F7, in a circle: now → fast → very_fast → now.
static func next(id: String) -> String:
	return MODES[(MODES.find(id) + 1) % MODES.size()]


## Spawn multiplier k of a mode: every enemy interval is divided by it (now — 1).
static func spawn_multiplier(id: String) -> float:
	var own: float = float(row(id).get("swarm_interval_s", "1"))
	var base: float = float(row(DEFAULT).get("swarm_interval_s", "1"))
	return base / maxf(own, 0.01)


## Seconds to recharge one circle 1 slot in a mode.
static func slot1_recharge(id: String) -> float:
	return float(row(id).get("slot1_recharge_s", "15"))


## Radius in which crystals fly to the hero in a mode, px.
static func magnet_px(id: String) -> float:
	return float(row(id).get("magnet_px", "80"))


## Experience thresholds of levels 2… in a mode: level 2 — xp_level2, the rest — base × k, rounded.
static func xp_thresholds(id: String, base: PackedInt32Array) -> PackedInt32Array:
	var k: float = spawn_multiplier(id)
	var result: PackedInt32Array = []
	for i: int in base.size():
		result.append(int(row(id).get("xp_level2", str(base[0]))) if i == 0 else roundi(base[i] * k))
	return result


## Translation key of the mode name: UI_TEMPO_NOW, UI_TEMPO_FAST, UI_TEMPO_VERY_FAST.
static func name_key(id: String) -> String:
	return "UI_TEMPO_%s" % id.to_upper()


## --tempo=now|fast|very_fast from the user arguments (bot); "" when absent or unknown.
static func from_args(args: PackedStringArray) -> String:
	for arg: String in args:
		if arg.begins_with("--tempo="):
			var id: String = arg.trim_prefix("--tempo=")
			return id if is_mode(id) else ""
	return ""
