class_name LevelUpChoices
extends RefCounted
## Cards of the level-up choice 1 of 3 (T-005, prototype.md §4 «Выбор уровня»).
## A card is a Dictionary:
##   {"type": TYPE_SPELL, "spell_id": id} — learn a new spell;
##   {"type": TYPE_UPGRADE, "spell_id": id, "upgrade": SpellCaster.UPGRADE_*} — upgrade a known one.
## Cards are drawn from all candidates without repeats, through Dice (conventions.md §4).

const TYPE_SPELL: String = "spell"
const TYPE_UPGRADE: String = "upgrade"
## Cards per level (prototype.md §4: 1 of 3).
const CARDS: int = 3
## New spells that a level-up can give (prototype.md §4, spells 1–5; manual 6–8 come elsewhere).
const NEW_SPELL_POOL: PackedStringArray = [
	"fire_bolt", "ray_of_frost", "shocking_grasp", "magic_missile", "scorching_ray",
]
## Hero level from which a spell circle can be learned (prototype.md §5: circle 2 from level 3,
## circle 3 from level 5).
const CIRCLE_MIN_LEVEL: Dictionary[int, int] = {0: 1, 1: 1, 2: 3, 3: 5}


## Hero level from which a spell can be offered.
static func min_level(spell_id: String) -> int:
	var circle: int = int(Data.spells[spell_id]["circle"])
	return CIRCLE_MIN_LEVEL.get(circle, 99)


## All possible cards for a hero level. is_ready(spell_id) -> bool tells whether the spell's
## behaviour exists; by default SpellCaster.is_castable (Shocking Grasp and Scorching Ray — T-007).
static func candidates(caster: SpellCaster, level: int, is_ready: Callable = Callable()) -> Array[Dictionary]:
	var ready_check: Callable = is_ready
	if not ready_check.is_valid():
		ready_check = func(id: String) -> bool: return SpellCaster.is_castable(id)
	var result: Array[Dictionary] = []
	for id: String in NEW_SPELL_POOL:
		if caster.knows(id) or level < min_level(id) or not ready_check.call(id):
			continue
		result.append({"type": TYPE_SPELL, "spell_id": id})
	for id: String in caster.upgradable_spells():
		for kind: String in SpellCaster.UPGRADE_KINDS:
			if caster.can_upgrade(id, kind):
				result.append({"type": TYPE_UPGRADE, "spell_id": id, "upgrade": kind})
	return result


## Draws up to `count` different cards through Dice. Fewer candidates → fewer cards.
static func draw(pool: Array[Dictionary], count: int = CARDS) -> Array[Dictionary]:
	var left: Array[Dictionary] = pool.duplicate()
	var result: Array[Dictionary] = []
	while result.size() < count and not left.is_empty():
		var index: int = Dice.roll(1, left.size()) - 1
		result.append(left[index])
		left.remove_at(index)
	return result


## Cards for a level: candidates, then a random draw of CARDS.
static func roll(caster: SpellCaster, level: int, is_ready: Callable = Callable()) -> Array[Dictionary]:
	return draw(candidates(caster, level, is_ready))


## Applies a chosen card to the caster. Returns false when it cannot be applied.
static func apply(card: Dictionary, caster: SpellCaster) -> bool:
	if card.get("type", "") == TYPE_SPELL:
		return caster.learn(card["spell_id"])
	if card.get("type", "") == TYPE_UPGRADE:
		return caster.upgrade(card["spell_id"], card["upgrade"])
	return false
