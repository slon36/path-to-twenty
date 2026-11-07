class_name SpellScroll
extends RefCounted
## Spell scrolls of the ogre chest (T-022, D-040, SRD 5.2.1 Spell Scroll; prototype.md §4b). A scroll is
## {"button": 0..2, "id": spell id}: an option of an open button (ManualCaster.options) that the hero does
## not have now. Button 3 is offered only once it is open (level 5); a closed button is never offered.
## The chest holds SCROLLS_IN_CHEST of them, picked through Dice (the run's rolls).

## Scrolls in one chest (prototype.md §4b: «внутри 2 свитка»).
const SCROLLS_IN_CHEST: int = 2


## Every scroll the hero could get now, button by button in the options order.
static func offers(caster: ManualCaster) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for button: int in ManualCaster.BUTTON_OPTIONS.size():
		if not caster.is_unlocked(button):
			continue
		for id: String in ManualCaster.options(button):
			if not caster.button_spells.has(id):
				result.append({"button": button, "id": id})
	return result


## count different scrolls out of offers (fewer when there are fewer), in the order they were drawn.
static func draw(pool: Array[Dictionary], count: int = SCROLLS_IN_CHEST) -> Array[Dictionary]:
	var left: Array[Dictionary] = pool.duplicate()
	var result: Array[Dictionary] = []
	while result.size() < count and not left.is_empty():
		result.append(left.pop_at(Dice.roll(1, left.size()) - 1))
	return result


## Translation key of a scroll's spell name.
static func name_key(scroll: Dictionary) -> String:
	return "SPELL_%s_NAME" % str(scroll["id"]).to_upper()
