extends GdUnitTestSuite
## Manual spells (T-006): slots on cast (а), buttons by level (б), cast die modes (в),
## save DC (г), saving throw half damage (д), knockback 150 px (е), Misty Step 200 px (ж),
## natural 20, «+1 damage die» for Thunderwave (step 9).
## T-019 (D-041): Thunderwave is off — its own tests are skipped (reason D-041); the shared cast tests
## use button 1 with its default spell now, Chromatic Orb (it needs an enemy to aim at).

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const FRAME: float = 1.0 / 60.0
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
const BOTH: ManualCaster.DiceMode = ManualCaster.DiceMode.BOTH_WAYS


func after_test() -> void:
	for action: StringName in [&"move_left", &"move_right", &"move_up", &"move_down"]:
		Input.action_release(action)
	ManualCaster.dice_mode = UP


## Hero at (0, 0) whose time is driven by the test.
func _player() -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.global_position = Vector2.ZERO
	return player


## Giant rat (save +0) that stands still at a point; health is high so it survives.
func _rat(at: Vector2, health: float = 1000.0) -> Enemy:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(rat.setup("giant_rat", 0.0)).is_true()
	rat.max_health = health
	rat.health = health
	add_child(rat)
	rat.global_position = at
	return rat


func _level(player: Player, level: int) -> void:
	var thresholds: PackedInt32Array = player.experience.thresholds
	player.experience.add(thresholds[level - 2] - player.experience.total)
	assert_int(player.level).is_equal(level)


func _cast_and_finish(player: Player, button: int) -> ManualCaster.Result:
	var result: ManualCaster.Result = player.manual_caster.try_cast(button)
	player.manual_caster.advance(player.manual_caster.roll_seconds + FRAME)
	return result


## Seed whose first d20 is `face`.
func _seed_for_first_d20(face: int) -> int:
	for value: int in 10000:
		Dice.set_seed(value)
		if Dice.d20() == face:
			return value
	return -1


# (а) Thunderwave spends a circle 1 slot; with both spent the cast does not happen and the button
# is told to blink; after 15 s one slot is back and the cast works again.
func test_cast_spends_slot_empty_slot_blocks_cast() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var failed: Array[int] = []
	var casts: Array[String] = []
	caster.cast_failed.connect(func(b: int, _r: ManualCaster.Result) -> void: failed.append(b))
	caster.spell_cast.connect(func(id: String) -> void: casts.append(id))
	_rat(Vector2(60.0, 0.0))
	assert_int(_cast_and_finish(player, 0)).is_equal(ManualCaster.Result.CAST)
	assert_int(player.spell_slots.current(1)).is_equal(1)
	assert_int(_cast_and_finish(player, 0)).is_equal(ManualCaster.Result.CAST)
	assert_int(player.spell_slots.current(1)).is_equal(0)
	assert_int(_cast_and_finish(player, 0)).is_equal(ManualCaster.Result.NO_SLOT)
	assert_array(failed).is_equal([0])
	assert_array(casts).is_equal(["chromatic_orb", "chromatic_orb"])
	for i: int in 15 * 60 + 1:
		player.spell_slots.advance(FRAME)
	assert_int(player.spell_slots.current(1)).is_equal(1)
	assert_int(_cast_and_finish(player, 0)).is_equal(ManualCaster.Result.CAST)


## T-019: with Chromatic Orb on button 1 — the die, then the orb flies and lands.
func test_thunderwave_rolls_die_then_lands() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var rat: Enemy = _rat(Vector2(60.0, 0.0))
	var faces: Array[int] = []
	caster.roll_revealed.connect(func(f: int, _m: ManualCaster.DiceMode) -> void: faces.append(f))
	assert_int(caster.try_cast(0)).is_equal(ManualCaster.Result.CAST)
	assert_bool(caster.is_rolling()).is_true()
	assert_bool(caster.die().is_rolling()).is_true()
	assert_bool(caster.die().visible).is_true()
	# While the die rolls: no damage yet, and a second press waits (one die at a time).
	assert_float(rat.health).is_equal(1000.0)
	assert_int(caster.try_cast(0)).is_equal(ManualCaster.Result.BUSY)
	assert_int(player.spell_slots.current(1)).is_equal(1)
	caster.advance(0.2)
	assert_bool(caster.is_rolling()).is_true()
	caster.advance(0.11)
	assert_bool(caster.is_rolling()).is_false()
	assert_int(faces.size()).is_equal(1)
	assert_int(caster.die().shown_face).is_equal(faces[0])
	assert_int(caster.motes_in_flight()).is_equal(1)
	caster.advance(0.1)
	assert_float(rat.health).is_less(1000.0)


# (б) Misty Step opens on level 3, Fireball on level 5 (T-007: from then on it works).
func test_buttons_open_by_level() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	assert_int(caster.try_cast(1)).is_equal(ManualCaster.Result.LOCKED)
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.LOCKED)
	assert_int(caster.unlock_level(1)).is_equal(3)
	assert_int(caster.unlock_level(2)).is_equal(5)
	_level(player, 2)
	assert_int(caster.try_cast(1)).is_equal(ManualCaster.Result.LOCKED)
	_level(player, 3)
	assert_int(caster.try_cast(1)).is_equal(ManualCaster.Result.CAST)
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.LOCKED)
	_level(player, 4)
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.LOCKED)
	_level(player, 5)
	_rat(Vector2(200.0, 0.0))
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.CAST)
	assert_int(player.spell_slots.current(3)).is_equal(0)


# (в) Multipliers of both modes on faces 1, 10, 11, 19, 20 (prototype.md §5).
func test_dice_mode_multipliers() -> void:
	var caster: ManualCaster = auto_free(ManualCaster.new()) as ManualCaster
	var expected_up: Dictionary = {1: 1.0, 10: 1.0, 11: 1.1, 19: 1.1, 20: 1.0}
	var expected_both: Dictionary = {1: 0.5, 10: 1.0, 11: 1.0, 19: 1.0, 20: 1.0}
	for face: int in expected_up:
		assert_float(caster.multiplier(face, UP)).override_failure_message("up %d" % face) \
			.is_equal_approx(expected_up[face], 0.0001)
		assert_float(caster.multiplier(face, BOTH)).override_failure_message("both %d" % face) \
			.is_equal_approx(expected_both[face], 0.0001)
		assert_bool(caster.doubles_dice(face)).is_equal(face == 20)
		assert_bool(ManualCaster.is_fizzle(face, UP)).is_false()
		assert_bool(ManualCaster.is_fizzle(face, BOTH)).is_equal(face == 1)


func test_roll_damage_by_face() -> void:
	var caster: ManualCaster = auto_free(ManualCaster.new()) as ManualCaster
	var flat: DamageDice = DamageDice.new()  # always 10: no dice, flat 10
	flat.dice = 0
	flat.sides = 6
	flat.flat = 10
	assert_int(caster.roll_damage(flat, 10, UP)).is_equal(10)
	assert_int(caster.roll_damage(flat, 11, UP)).is_equal(11)
	assert_int(caster.roll_damage(flat, 1, BOTH)).is_equal(5)
	assert_int(caster.roll_damage(flat, 1, UP)).is_equal(10)
	# Natural 20 doubles the dice: 2d8 → 4d8, so on a seed it equals a 4d8 roll.
	var dice: DamageDice = DamageDice.parse("2d8")
	Dice.set_seed(5)
	var four_d8: int = Dice.roll(4, 8)
	Dice.set_seed(5)
	assert_int(caster.roll_damage(dice, 20, UP)).is_equal(four_d8)
	Dice.set_seed(5)
	assert_int(caster.roll_damage(dice, 20, BOTH)).is_equal(four_d8)


# (г) Save DC by level: 13 before level 4, 14 on 4, 15 on 5 (prototype.md §3).
func test_save_dc_by_level() -> void:
	var player: Player = _player()
	assert_int(player.manual_caster.save_dc()).is_equal(13)
	_level(player, 3)
	assert_int(player.manual_caster.save_dc()).is_equal(13)
	_level(player, 4)
	assert_int(player.manual_caster.save_dc()).is_equal(14)
	_level(player, 5)
	assert_int(player.manual_caster.save_dc()).is_equal(15)


# (д) On a known roll sequence: damage 2d8 first, then the enemy's d20 save; a success halves it.
func test_successful_save_halves_damage(_do_skip := true, _skip_reason := "D-041") -> void:
	assert_int(ManualCaster.damage_after_save(9, true)).is_equal(4)
	assert_int(ManualCaster.damage_after_save(9, false)).is_equal(9)
	var player: Player = _player()
	var saved_seen: bool = false
	var failed_seen: bool = false
	for seed_value: int in 60:
		Dice.set_seed(seed_value)
		var rolled: int = Dice.roll(2, 8)
		var save: int = Dice.d20()  # giant rat: save +0, DC 13
		var rat: Enemy = _rat(Vector2(40.0, 0.0))
		Dice.set_seed(seed_value)
		var hits: Array[Dictionary] = player.manual_caster.thunderwave(10, UP, Vector2.ZERO)
		assert_int(hits.size()).is_equal(1)
		assert_int(hits[0]["save"]).is_equal(save)
		var expected: int = floori(rolled / 2.0) if save >= 13 else rolled
		assert_bool(hits[0]["saved"]).is_equal(save >= 13)
		assert_int(hits[0]["amount"]).is_equal(expected)
		assert_float(rat.health).is_equal(1000.0 - expected)
		saved_seen = saved_seen or save >= 13
		failed_seen = failed_seen or save < 13
		rat.remove_from_group(Enemy.GROUP)
	assert_bool(saved_seen).is_true()
	assert_bool(failed_seen).is_true()


func test_thunderwave_hits_only_inside_radius(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = _player()
	var near: Enemy = _rat(Vector2(100.0, 0.0))
	var far: Enemy = _rat(Vector2(0.0, 300.0))
	var hits: Array[Dictionary] = player.manual_caster.thunderwave(10, UP, Vector2.ZERO)
	assert_int(hits.size()).is_equal(1)
	assert_object(hits[0]["enemy"]).is_same(near)
	assert_float(far.health).is_equal(1000.0)


# (е) Knockback by knockback_px = 150 straight away from the hero.
func test_knockback_150_px(_do_skip := true, _skip_reason := "D-041") -> void:
	assert_int(int(Data.spells["thunderwave"]["params"]["knockback_px"])).is_equal(150)
	assert_vector(ManualCaster.knockback_target(Vector2(50.0, 0.0), Vector2.ZERO, 150.0)) \
		.is_equal_approx(Vector2(200.0, 0.0), Vector2(0.01, 0.01))
	assert_vector(ManualCaster.knockback_target(Vector2(30.0, 40.0), Vector2.ZERO, 150.0)) \
		.is_equal_approx(Vector2(120.0, 160.0), Vector2(0.01, 0.01))
	var player: Player = _player()
	var rat: Enemy = _rat(Vector2(0.0, -60.0))
	var tween: Tween = player.manual_caster.knock_back(rat, Vector2.ZERO, 150.0)
	tween.custom_step(1.0)
	assert_vector(rat.global_position).is_equal_approx(Vector2(0.0, -210.0), Vector2(0.5, 0.5))


func test_thunderwave_pushes_enemy_150_px(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = _player()
	var rat: Enemy = _rat(Vector2(-50.0, 0.0))
	player.manual_caster.thunderwave(10, UP, Vector2.ZERO)
	await await_millis(400)
	assert_vector(rat.global_position).is_equal_approx(Vector2(-200.0, 0.0), Vector2(0.5, 0.5))


# (ж) Misty Step: 200 px in the moving direction; standing — the last direction.
func test_misty_step_teleports_200_px() -> void:
	var player: Player = _player()
	_level(player, 3)
	Input.action_press(&"move_up")
	assert_int(player.manual_caster.try_cast(1)).is_equal(ManualCaster.Result.CAST)
	assert_vector(player.global_position).is_equal_approx(Vector2(0.0, -200.0), Vector2(0.01, 0.01))
	Input.action_release(&"move_up")
	assert_int(player.manual_caster.try_cast(1)).is_equal(ManualCaster.Result.NO_SLOT)
	for i: int in 20 * 60 + 1:
		player.spell_slots.advance(FRAME)
	assert_int(player.manual_caster.try_cast(1)).is_equal(ManualCaster.Result.CAST)
	assert_vector(player.global_position).is_equal_approx(Vector2(0.0, -400.0), Vector2(0.01, 0.01))


func test_misty_step_diagonal_is_200_px() -> void:
	var player: Player = _player()
	_level(player, 3)
	Input.action_press(&"move_right")
	Input.action_press(&"move_down")
	player.manual_caster.try_cast(1)
	assert_float(player.global_position.length()).is_equal_approx(200.0, 0.01)
	assert_float(player.global_position.x).is_equal_approx(player.global_position.y, 0.01)


func test_misty_step_standing_still_from_start_goes_right() -> void:
	var player: Player = _player()
	_level(player, 3)
	player.manual_caster.try_cast(1)
	assert_vector(player.global_position).is_equal_approx(Vector2(200.0, 0.0), Vector2(0.01, 0.01))


func test_natural_20_is_announced_and_gold() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var nat20: Array[bool] = []
	caster.natural_20.connect(func() -> void: nat20.append(true))
	_rat(Vector2(60.0, 0.0))
	var seed_value: int = _seed_for_first_d20(20)
	assert_int(seed_value).is_not_equal(-1)
	Dice.set_seed(seed_value)
	_cast_and_finish(player, 0)
	assert_array(nat20).is_equal([true])
	assert_int(caster.die().shown_face).is_equal(20)
	assert_bool(caster.die().is_nat20).is_true()


func test_fizzle_only_in_both_ways_mode() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	_rat(Vector2(60.0, 0.0))
	var seed_value: int = _seed_for_first_d20(1)
	Dice.set_seed(seed_value)
	_cast_and_finish(player, 0)
	assert_bool(caster.die().is_fizzle).is_false()
	ManualCaster.dice_mode = BOTH
	Dice.set_seed(seed_value)
	_cast_and_finish(player, 0)
	assert_bool(caster.die().is_fizzle).is_true()


func test_dead_hero_cannot_cast() -> void:
	var player: Player = _player()
	player.take_damage(100)
	assert_int(player.manual_caster.try_cast(0)).is_equal(ManualCaster.Result.INACTIVE)
	assert_int(player.spell_slots.current(1)).is_equal(2)


# Step 9: the level-up card «+1 damage die» can come for the button 1 spell (and only that upgrade).
# T-019: Chromatic Orb (the default of button 1) instead of Thunderwave (D-041).
func test_thunderwave_takes_damage_die_upgrade() -> void:
	var player: Player = _player()
	var spells: SpellCaster = player.spell_caster
	assert_bool(spells.knows_manual("chromatic_orb")).is_true()
	assert_bool(spells.knows_manual("thunderwave")).is_false()
	assert_bool(spells.knows("chromatic_orb")).is_false()  # not an auto attack
	assert_bool(spells.can_upgrade("chromatic_orb", SpellCaster.UPGRADE_DICE)).is_true()
	assert_bool(spells.can_upgrade("chromatic_orb", SpellCaster.UPGRADE_COOLDOWN)).is_false()
	assert_bool(spells.can_upgrade("chromatic_orb", SpellCaster.UPGRADE_RADIUS)).is_false()
	var cards: Array[Dictionary] = LevelUpChoices.candidates(spells, 2)
	assert_bool(cards.has({"type": LevelUpChoices.TYPE_UPGRADE, "spell_id": "chromatic_orb",
		"upgrade": SpellCaster.UPGRADE_DICE})).is_true()
	assert_bool(LevelUpChoices.apply(cards[cards.find({"type": LevelUpChoices.TYPE_UPGRADE,
		"spell_id": "chromatic_orb", "upgrade": SpellCaster.UPGRADE_DICE})], spells)).is_true()
	assert_str(spells.damage_for("chromatic_orb").to_text()).is_equal("4d8")
	# Misty Step has no damage: nothing to upgrade.
	_level(player, 3)
	assert_bool(spells.knows_manual("misty_step")).is_false()
