class_name CardText
extends RefCounted
## Texts of the level-up cards in the simple view of numbers (D-030, T-005):
## «Damage 1–10 (avg 5.5)», «Cooldown 1.0 s», upgrades as before → after
## («Damage 1–10 → 1–12», T-014: «bigger die» of auto attacks). Every word comes from data/translations.csv; digits and
## the signs – × → are not words and stay in code.


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


## Number for the card: at least min_decimals, at most 2, trailing zeros removed;
## decimal separator from UI_DECIMAL_SEPARATOR (en ".", ru ","). 5.5 → "5.5", 28 → "28",
## 1.0 with min_decimals 1 → "1.0", 0.85 → "0.85".
static func number(value: float, min_decimals: int = 0) -> String:
	var text: String = "%.2f" % value
	var decimals: int = 2
	while decimals > min_decimals and text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
		decimals -= 1
	if text.ends_with("."):
		text = text.substr(0, text.length() - 1)
	return text.replace(".", _t("UI_DECIMAL_SEPARATOR"))


## Damage range: "1–10"; several projectiles: "3 × 2–5".
static func damage_range(damage: DamageDice) -> String:
	var range_text: String = "%d–%d" % [damage.minimum(), damage.maximum()]
	return range_text if damage.count == 1 else "%d × %s" % [damage.count, range_text]


static func damage_line(damage: DamageDice) -> String:
	return _t("UI_CARD_DAMAGE") % [damage_range(damage), number(damage.total_average())]


static func damage_change_line(before: DamageDice, after: DamageDice) -> String:
	return _t("UI_CARD_DAMAGE_CHANGE") % [
		damage_range(before), damage_range(after),
		number(before.total_average()), number(after.total_average()),
	]


static func cooldown_line(seconds: float) -> String:
	return _t("UI_CARD_COOLDOWN") % number(seconds, 1)


static func cooldown_change_line(before: float, after: float) -> String:
	return _t("UI_CARD_COOLDOWN_CHANGE") % [number(before, 1), number(after, 1)]


static func radius_line(px: float) -> String:
	return _t("UI_CARD_RADIUS") % number(px)


static func radius_change_line(before: float, after: float) -> String:
	return _t("UI_CARD_RADIUS_CHANGE") % [number(before), number(after)]


## Title, tag and lines of one card (LevelUpChoices card) for the current numbers of the caster.
## Returns {"title": String, "tag": String, "lines": PackedStringArray}.
static func describe(card: Dictionary, caster: SpellCaster) -> Dictionary:
	var id: String = card["spell_id"]
	var title: String = _t("SPELL_%s_NAME" % id.to_upper())
	var lines: PackedStringArray = []
	if card["type"] == LevelUpChoices.TYPE_SPELL:
		lines.append(_t("SPELL_%s_DESC" % id.to_upper()))
		var damage: DamageDice = caster.damage_for(id)
		if damage != null:
			lines.append(damage_line(damage))
		lines.append(cooldown_line(caster.cooldown_for(id)))
		if caster.radius_for(id) > 0.0:
			lines.append(radius_line(caster.radius_for(id)))
		return {"title": title, "tag": _t("UI_CARD_NEW_SPELL"), "lines": lines}

	var kind: String = card["upgrade"]
	match kind:
		SpellCaster.UPGRADE_DICE:
			lines.append(_t("UI_UPGRADE_DICE"))
			if SpellCaster.dice_go_to_burst(id):  # T-020: Ice Knife — the die goes to the burst
				lines.append(damage_change_line(caster.burst_damage_for(id), caster.burst_damage_for(id, 1)))
			else:
				lines.append(damage_change_line(caster.damage_for(id), caster.damage_for(id, 1)))
		SpellCaster.UPGRADE_DIE_SIZE:
			lines.append(_t("UI_UPGRADE_DIE_SIZE"))
			lines.append(damage_change_line(caster.damage_for(id), caster.damage_for(id, 0, 1)))
		SpellCaster.UPGRADE_COOLDOWN:
			lines.append(_t("UI_UPGRADE_COOLDOWN") % roundi((1.0 - caster.cooldown_upgrade_factor) * 100.0))
			lines.append(cooldown_change_line(caster.cooldown_for(id), caster.cooldown_for(id, 1)))
		SpellCaster.UPGRADE_RADIUS:
			lines.append(_t("UI_UPGRADE_RADIUS") % roundi((caster.radius_upgrade_factor - 1.0) * 100.0))
			lines.append(radius_change_line(caster.radius_for(id), caster.radius_for(id, 1)))
	var tag: String = _t("UI_CARD_UPGRADE") % [caster.upgrade_count(id) + 1, SpellCaster.MAX_UPGRADES]
	return {"title": title, "tag": tag, "lines": lines}


## «Received: …» line of one special reward ({"key", "args"} from Player.leveled_up).
## T-018: "tr_args": true — the args are translation keys (a spell name), translated here.
static func reward_line(reward: Dictionary) -> String:
	var text: String = _t(reward["key"])
	var args: Array = reward.get("args", []).duplicate()
	if reward.get("tr_args", false):
		for i: int in args.size():
			args[i] = _t(str(args[i]))
	if not args.is_empty():
		text = text % args
	return _t("UI_REWARD_RECEIVED") % text
