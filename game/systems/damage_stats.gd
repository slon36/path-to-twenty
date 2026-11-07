class_name DamageStats
extends RefCounted
## Damage of a run by source (T-014, bot measurement): every hit adds the health it really took
## (Enemy.damage_dealt: no overkill, a blocked boss hit is 0) to its source. Sources outside
## SOURCES (and an empty one) go to OTHER. Damage on the ogre and on the boss is also kept apart.
## Bot log lines (conventions.md §9):
##   BOT damage <source> <total> (<share>%)      — one per source, SOURCES order
##   BOT damage total <sum> dps <sum / run seconds>
##   BOT damage vs ogre <total> / BOT damage vs boss <total>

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


## Counts one hit. source — Enemy.take_damage source; enemy_id — who took it.
func add(source: String, amount: int, enemy_id: String = "") -> void:
	if amount <= 0:
		return
	var key: String = source if SOURCES.has(source) else OTHER
	_by_source[key] = _by_source.get(key, 0) + amount
	for target: String in TARGETS:
		if TARGETS[target] == enemy_id:
			_by_target[target] = _by_target.get(target, 0) + amount


## Listens to an enemy (main scene: every spawned enemy in bot mode).
func watch(enemy: Enemy) -> void:
	enemy.damage_dealt.connect(func(hit: Enemy, amount: int, source: String) -> void:
		add(source, amount, hit.enemy_id))


func by_source(source: String) -> int:
	return _by_source.get(source, 0)


func by_target(target: String) -> int:
	return _by_target.get(target, 0)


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
