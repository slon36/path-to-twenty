class_name DamageStats
extends RefCounted
## Damage of a run by source (T-014, bot measurement): every hit adds the health it really took
## (Enemy.damage_dealt: no overkill, a blocked boss hit is 0) to its source. Sources outside
## SOURCES (and an empty one) go to OTHER. Damage on the ogre and on the boss is also kept apart.
## Bot log lines (conventions.md §9):
##   BOT damage <source> <total> (<share>%)      — one per source, SOURCES order
##   BOT damage total <sum> dps <sum / run seconds>
##   BOT damage vs ogre <total> / BOT damage vs boss <total>
## T-023: overkill — the part of a killing hit above the health the enemy had left, by source (the run
## journal and «BOT overkill …»; not on the results screen). The main scene now watches every run.
##   BOT overkill total <sum> <source>:<sum> …   — sources with overkill, most first

## Sources in log order (T-014 step 5; T-016: item_wand — the Wand of Lightning Bolts;
## T-018: burning_hands, lightning_bolt — the new manual spells; T-019: chromatic_orb, ice_knife,
## ice_storm, vitriolic_sphere; thunderwave and burning_hands are off (D-041) and stay at 0;
## T-021: web_fire — a burning Web, 2d4 fire to everyone in it).
const SOURCES: PackedStringArray = [
	"fire_bolt", "ray_of_frost", "shocking_grasp", "magic_missile", "scorching_ray", "burning",
	"thunderwave", "burning_hands", "chromatic_orb", "ice_knife",
	"fireball", "lightning_bolt", "ice_storm", "vitriolic_sphere", "web_fire", "synergy", "item_wand", "other",
]
const OTHER: String = "other"
## Enemy ids whose damage is kept apart: log name → enemy id.
const TARGETS: Dictionary[String, String] = {"ogre": "ogre", "boss": "bone_warden"}

var _by_source: Dictionary[String, int] = {}
var _by_target: Dictionary[String, int] = {}
var _overkill: Dictionary[String, int] = {}
## Amount of the hit going on now (Enemy.damaged comes right before Enemy.damage_dealt).
var _hit_amount: int = 0


## Counts one hit. source — Enemy.take_damage source; enemy_id — who took it.
func add(source: String, amount: int, enemy_id: String = "") -> void:
	if amount <= 0:
		return
	var key: String = source if SOURCES.has(source) else OTHER
	_by_source[key] = _by_source.get(key, 0) + amount
	for target: String in TARGETS:
		if TARGETS[target] == enemy_id:
			_by_target[target] = _by_target.get(target, 0) + amount


## Counts the overkill of a killing hit: amount of the hit − health it took (T-023).
func add_overkill(source: String, hit_amount: int, dealt: int) -> void:
	if hit_amount <= dealt:
		return
	var key: String = source if SOURCES.has(source) else OTHER
	_overkill[key] = _overkill.get(key, 0) + hit_amount - dealt


## Listens to an enemy (main scene: every spawned enemy; T-023 — every run, not only the bot).
func watch(enemy: Enemy) -> void:
	enemy.damaged.connect(func(_hit: Enemy, amount: int, _crit: bool, _style: Enemy.HitStyle) -> void:
		_hit_amount = amount)
	enemy.damage_dealt.connect(func(hit: Enemy, amount: int, source: String) -> void:
		add(source, amount, hit.enemy_id)
		if hit.is_dead():
			add_overkill(source, _hit_amount, amount)
		_hit_amount = 0)


func by_source(source: String) -> int:
	return _by_source.get(source, 0)


func by_target(target: String) -> int:
	return _by_target.get(target, 0)


func overkill_by_source(source: String) -> int:
	return _overkill.get(source, 0)


func overkill_total() -> int:
	var sum: int = 0
	for source: String in _overkill:
		sum += _overkill[source]
	return sum


## Sources with overkill, most first: [[source, amount], …].
func overkill_ranked() -> Array:
	return RunJournal.ranked(_overkill)


## Sources with damage, most first: [[source, amount], …] (T-023: the results screen shows the top 5).
func ranked() -> Array:
	return RunJournal.ranked(_by_source)


## «BOT overkill total <sum> <source>:<sum> …» (T-023).
func overkill_log_line() -> String:
	var parts: PackedStringArray = ["BOT overkill total %d" % overkill_total()]
	for pair: Array in overkill_ranked():
		parts.append("%s:%d" % [pair[0], pair[1]])
	return " ".join(parts)


func total() -> int:
	var sum: int = 0
	for source: String in _by_source:
		sum += _by_source[source]
	return sum


## Share of a source in the total, percent (0 when nothing was dealt).
func share(source: String) -> float:
	var sum: int = total()
	return 0.0 if sum == 0 else 100.0 * by_source(source) / sum


## Bot log lines for a run of `seconds` (dps = total / seconds).
func log_lines(seconds: float) -> PackedStringArray:
	var lines: PackedStringArray = []
	for source: String in SOURCES:
		lines.append("BOT damage %s %d (%.1f%%)" % [source, by_source(source), share(source)])
	var dps: float = 0.0 if seconds <= 0.0 else total() / seconds
	lines.append("BOT damage total %d dps %.1f" % [total(), dps])
	for target: String in TARGETS:
		lines.append("BOT damage vs %s %d" % [target, by_target(target)])
	return lines
