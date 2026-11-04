extends GdUnitTestSuite
## Level-up cards (T-005, test г): no repeats, Scorching Ray not before level 3, at most
## 5 upgrades per spell, radius only for spells with a radius; T-007: Shocking Grasp and
## Scorching Ray are shown, Fireball takes «+1 damage die» once learned.


func _caster(spells: PackedStringArray = ["fire_bolt"]) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)
	return caster


func _all_ready(_id: String) -> bool:
	return true


func _keys(cards: Array[Dictionary]) -> PackedStringArray:
	var result: PackedStringArray = []
	for card: Dictionary in cards:
		result.append("%s/%s/%s" % [card["type"], card["spell_id"], card.get("upgrade", "")])
	return result


func _has_spell(cards: Array[Dictionary], id: String) -> bool:
	for card: Dictionary in cards:
		if card["type"] == LevelUpChoices.TYPE_SPELL and card["spell_id"] == id:
			return true
	return false


# (г) Three different cards every time, over many seeded draws.
func test_three_cards_without_repeats() -> void:
	var caster: SpellCaster = _caster(["fire_bolt", "ray_of_frost"])
	for seed_value: int in 200:
		Dice.set_seed(seed_value)
		var cards: Array[Dictionary] = LevelUpChoices.roll(caster, 4, _all_ready)
		assert_int(cards.size()).is_equal(3)
		var keys: PackedStringArray = _keys(cards)
		for key: String in keys:
			assert_int(keys.count(key)).override_failure_message("repeat %s" % key).is_equal(1)


func test_draw_is_repeatable_with_seed() -> void:
	var caster: SpellCaster = _caster()
	Dice.set_seed(42)
	var first: PackedStringArray = _keys(LevelUpChoices.roll(caster, 2))
	Dice.set_seed(42)
	assert_array(Array(_keys(LevelUpChoices.roll(caster, 2)))).is_equal(Array(first))


# (г) Scorching Ray (circle 2) is offered from level 3, not on 2.
func test_scorching_ray_not_before_level_3() -> void:
	var caster: SpellCaster = _caster()
	assert_bool(_has_spell(LevelUpChoices.candidates(caster, 2, _all_ready), "scorching_ray")).is_false()
	assert_bool(_has_spell(LevelUpChoices.candidates(caster, 3, _all_ready), "scorching_ray")).is_true()
	assert_int(LevelUpChoices.min_level("scorching_ray")).is_equal(3)
	assert_int(LevelUpChoices.min_level("magic_missile")).is_equal(1)


# T-007: Shocking Grasp and Scorching Ray have behaviour now and are shown in the game.
func test_all_auto_spells_are_shown() -> void:
	var caster: SpellCaster = _caster()
	var cards: Array[Dictionary] = LevelUpChoices.candidates(caster, 9)
	assert_bool(_has_spell(cards, "shocking_grasp")).is_true()
	assert_bool(_has_spell(cards, "scorching_ray")).is_true()
	assert_bool(_has_spell(cards, "ray_of_frost")).is_true()
	assert_bool(_has_spell(cards, "magic_missile")).is_true()
	assert_bool(_has_spell(cards, "fire_bolt")).is_false()  # already known
	# Manual spells never come from this choice.
	assert_bool(_has_spell(LevelUpChoices.candidates(caster, 9, _all_ready), "fireball")).is_false()


# (ж) T-007: with the real behaviour check, Scorching Ray is not offered on levels 1–2,
# and over many draws on level 2 it never comes; on level 3 it is a candidate.
func test_scorching_ray_not_on_cards_before_level_3() -> void:
	var caster: SpellCaster = _caster()
	for level: int in [1, 2]:
		assert_bool(_has_spell(LevelUpChoices.candidates(caster, level), "scorching_ray")).is_false()
	for seed_value: int in 200:
		Dice.set_seed(seed_value)
		assert_bool(_has_spell(LevelUpChoices.roll(caster, 2), "scorching_ray")).is_false()
	assert_bool(_has_spell(LevelUpChoices.candidates(caster, 3), "scorching_ray")).is_true()
	assert_bool(_has_spell(LevelUpChoices.candidates(caster, 1), "shocking_grasp")).is_true()


# Fireball takes only «+1 damage die», and only once it is learned (level 5, T-007 step 6).
func test_fireball_card_only_dice_after_level_5() -> void:
	var player: Player = auto_free(preload("res://game/player/player.tscn").instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	var thresholds: PackedInt32Array = player.experience.thresholds
	player.experience.add(thresholds[2] - player.experience.total)  # level 4
	assert_int(player.level).is_equal(4)
	var keys: PackedStringArray = _keys(LevelUpChoices.candidates(player.spell_caster, 4))
	for key: String in keys:
		assert_bool(key.contains("fireball")).override_failure_message(key).is_false()
	player.experience.add(thresholds[3] - player.experience.total)  # level 5
	keys = _keys(LevelUpChoices.candidates(player.spell_caster, 5))
	assert_bool(keys.has("upgrade/fireball/dice")).is_true()
	assert_bool(keys.has("upgrade/fireball/cooldown")).is_false()
	assert_bool(keys.has("upgrade/fireball/radius")).is_false()
	assert_bool(keys.has("spell/fireball/")).is_false()


# Upgrades: bigger die and cooldown for every known auto spell (T-014: no «+1 die» for them);
# radius only with radius_px > 0.
func test_upgrade_candidates() -> void:
	var caster: SpellCaster = _caster()
	var keys: PackedStringArray = _keys(LevelUpChoices.candidates(caster, 2))
	assert_bool(keys.has("upgrade/fire_bolt/die_size")).is_true()
	assert_bool(keys.has("upgrade/fire_bolt/dice")).is_false()
	assert_bool(keys.has("upgrade/fire_bolt/cooldown")).is_true()
	assert_bool(keys.has("upgrade/fire_bolt/radius")).is_false()
	assert_bool(caster.can_upgrade("fire_bolt", SpellCaster.UPGRADE_RADIUS)).is_false()


# (г) Five upgrades in total per spell, then no more upgrade cards for it.
func test_at_most_5_upgrades_per_spell() -> void:
	var caster: SpellCaster = _caster(["fire_bolt", "ray_of_frost"])
	assert_bool(caster.upgrade("fire_bolt", SpellCaster.UPGRADE_DIE_SIZE)).is_true()  # d10 → d12
	for i: int in 4:
		assert_bool(caster.upgrade("fire_bolt", SpellCaster.UPGRADE_COOLDOWN)).is_true()
	assert_int(caster.upgrade_count("fire_bolt")).is_equal(5)
	assert_bool(caster.upgrade("fire_bolt", SpellCaster.UPGRADE_COOLDOWN)).is_false()
	assert_int(caster.upgrade_count("fire_bolt")).is_equal(5)
	for key: String in _keys(LevelUpChoices.candidates(caster, 5)):
		assert_bool(key.begins_with("upgrade/fire_bolt")).override_failure_message(key).is_false()
	assert_bool(_keys(LevelUpChoices.candidates(caster, 5)).has("upgrade/ray_of_frost/die_size")).is_true()


func test_fewer_candidates_give_fewer_cards() -> void:
	var pool: Array[Dictionary] = [{"type": LevelUpChoices.TYPE_SPELL, "spell_id": "ray_of_frost"}]
	assert_int(LevelUpChoices.draw(pool).size()).is_equal(1)
	assert_int(LevelUpChoices.draw([] as Array[Dictionary]).size()).is_equal(0)


func test_apply_learns_or_upgrades() -> void:
	var caster: SpellCaster = _caster()
	assert_bool(LevelUpChoices.apply({"type": LevelUpChoices.TYPE_SPELL, "spell_id": "magic_missile"}, caster)).is_true()
	assert_bool(caster.knows("magic_missile")).is_true()
	var card: Dictionary = {"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "fire_bolt", "upgrade": SpellCaster.UPGRADE_DIE_SIZE}
	assert_bool(LevelUpChoices.apply(card, caster)).is_true()
	assert_int(caster.upgrade_level("fire_bolt", SpellCaster.UPGRADE_DIE_SIZE)).is_equal(1)
