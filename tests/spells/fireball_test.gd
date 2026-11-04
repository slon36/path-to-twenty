extends GdUnitTestSuite
## Fireball and the Thunderwave synergy (T-007): target point in the densest crowd (б),
## one damage roll for everyone, half on a DEX save, radius 150 px (в), Thunderwave uses
## Enemy.save_bonus (а), synergy only on Burning enemies, always, +2d6 (е).
## T-008 (а): the synergy gets Ruin +2 (fire) and doubles its dice on a natural 20 of the cast.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const FRAME: float = 1.0 / 60.0
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY


func after_test() -> void:
	ManualCaster.dice_mode = UP


## Hero at (0, 0) whose time is driven by the test.
func _player(level: int = 1) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.global_position = Vector2.ZERO
	if level > 1:
		var thresholds: PackedInt32Array = player.experience.thresholds
		player.experience.add(thresholds[level - 2] - player.experience.total)
	assert_int(player.level).is_equal(level)
	return player


## Giant rat (save +0) that stands still at a point; health is high so it survives.
func _rat(at: Vector2, health: float = 1000.0) -> Enemy:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(rat.setup("giant_rat", 0.0)).is_true()
	rat.max_health = health
	rat.health = health
	add_child(rat)
	rat.set_physics_process(false)
	rat.global_position = at
	return rat


# (б) The target is the enemy with the most neighbours within 150 px, not the nearest one.
func test_target_is_enemy_with_most_neighbours() -> void:
	var caster: ManualCaster = _player().manual_caster
	var lone: Enemy = _rat(Vector2(100.0, 0.0))
	var centre: Enemy = _rat(Vector2(300.0, 0.0))
	for at: Vector2 in [Vector2(420.0, 0.0), Vector2(180.0, 0.0), Vector2(300.0, 120.0), Vector2(300.0, -120.0)]:
		_rat(at)
	assert_int(ManualCaster.count_neighbours(centre, _all_enemies(), 150.0)).is_equal(4)
	assert_object(caster.fireball_target(Vector2.ZERO)).is_same(centre)
	assert_object(caster.fireball_target(Vector2.ZERO)).is_not_same(lone)


# (б) Enemies farther than 500 px from the hero are never the target, however big the crowd.
func test_target_not_beyond_500_px() -> void:
	var caster: ManualCaster = _player().manual_caster
	for i: int in 6:
		_rat(Vector2(700.0, i * 20.0))
	assert_object(caster.fireball_target(Vector2.ZERO)).is_null()
	var near: Enemy = _rat(Vector2(0.0, 480.0))
	assert_object(caster.fireball_target(Vector2.ZERO)).is_same(near)
	var edge: Enemy = _rat(Vector2(-501.0, 0.0))
	_rat(Vector2(-560.0, 0.0))
	assert_object(caster.fireball_target(Vector2.ZERO)).is_same(near)
	assert_object(caster.fireball_target(Vector2(-10.0, 0.0))).is_same(edge)


# (б) No enemies in range: the cast does not happen, the circle 3 slot is not spent, the button blinks.
func test_no_target_spends_no_slot() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	var failed: Array[ManualCaster.Result] = []
	caster.cast_failed.connect(func(_b: int, r: ManualCaster.Result) -> void: failed.append(r))
	assert_int(player.spell_slots.current(3)).is_equal(1)
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.NO_TARGET)
	assert_bool(caster.is_rolling()).is_false()
	_rat(Vector2(800.0, 0.0))  # out of range
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.NO_TARGET)
	assert_int(player.spell_slots.current(3)).is_equal(1)
	assert_array(failed).is_equal([ManualCaster.Result.NO_TARGET, ManualCaster.Result.NO_TARGET])


# Full cast: d20 over the hero, then the mote flies ~0.25 s, then the blast hits the crowd.
func test_cast_rolls_flies_then_explodes() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	var rats: Array[Enemy] = [_rat(Vector2(300.0, 0.0)), _rat(Vector2(330.0, 20.0)), _rat(Vector2(280.0, -30.0))]
	var far: Enemy = _rat(Vector2(-300.0, 0.0))
	var faces: Array[int] = []
	var blasts: Array[Vector2] = []
	caster.roll_revealed.connect(func(f: int, _m: ManualCaster.DiceMode) -> void: faces.append(f))
	caster.exploded.connect(func(c: Vector2, _r: float, _n: bool) -> void: blasts.append(c))
	# All three have 2 neighbours: the tie goes to the one nearest to the hero.
	var aim: Enemy = caster.fireball_target(Vector2.ZERO)
	assert_object(aim).is_same(rats[2])
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.CAST)
	assert_int(player.spell_slots.current(3)).is_equal(0)
	assert_bool(caster.die().is_rolling()).is_true()
	caster.advance(caster.roll_seconds + FRAME)
	assert_int(faces.size()).is_equal(1)
	assert_int(caster.shots_in_flight()).is_equal(1)
	for rat: Enemy in rats:
		assert_float(rat.health).is_equal(1000.0)  # still flying
	caster.advance(0.2)
	assert_int(caster.shots_in_flight()).is_equal(1)
	caster.advance(0.06)
	assert_int(caster.shots_in_flight()).is_equal(0)
	assert_int(blasts.size()).is_equal(1)
	assert_bool(blasts[0].distance_to(aim.global_position) < 1.0).is_true()
	for rat: Enemy in rats:
		assert_float(rat.health).is_less(1000.0)
	assert_float(far.health).is_equal(1000.0)


# (в) Damage is rolled once for everyone; a DEX save (d20 + save_bonus ≥ DC) halves it, rounded down.
func test_one_roll_for_all_half_on_save() -> void:
	var player: Player = _player()  # DC 13, no Ruin: 8d6
	var caster: ManualCaster = player.manual_caster
	var saved_seen: bool = false
	var failed_seen: bool = false
	for seed_value: int in 40:
		var rats: Array[Enemy] = []
		for i: int in 5:
			rats.append(_rat(Vector2(i * 20.0, 0.0)))
		Dice.set_seed(seed_value)
		var rolled: int = Dice.roll(8, 6, 0)
		var saves: Array[int] = []
		for i: int in 5:
			saves.append(Dice.d20())
		Dice.set_seed(seed_value)
		var hits: Array[Dictionary] = caster.fireball(10, UP, Vector2.ZERO)
		assert_int(hits.size()).is_equal(5)
		for i: int in 5:
			var saved: bool = saves[i] >= 13
			assert_bool(hits[i]["saved"]).is_equal(saved)
			assert_int(hits[i]["amount"]).is_equal(floori(rolled / 2.0) if saved else rolled)
			assert_float(rats[i].health).is_equal(1000.0 - hits[i]["amount"])
			saved_seen = saved_seen or saved
			failed_seen = failed_seen or not saved
		for rat: Enemy in rats:
			_retire(rat)
	assert_bool(saved_seen).is_true()
	assert_bool(failed_seen).is_true()


# (в) Radius 150 px: an enemy whose circle touches the blast circle is hit, one beyond is not.
func test_radius_150() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	assert_float(player.spell_caster.radius_for("fireball")).is_equal(150.0)
	var inside: Enemy = _rat(Vector2(140.0, 0.0))
	var edge: Enemy = _rat(Vector2(0.0, 150.0 + 12.0 - 1.0))  # circle of radius 12 touches
	var outside: Enemy = _rat(Vector2(-(150.0 + 12.0 + 2.0), 0.0))
	var hits: Array[Dictionary] = caster.fireball(10, UP, Vector2.ZERO)
	var hit_enemies: Array = hits.map(func(h: Dictionary) -> Enemy: return h["enemy"])
	assert_array(hit_enemies).contains_exactly_in_any_order([inside, edge])
	assert_float(outside.health).is_equal(1000.0)


# Natural 20 doubles the dice: 16d6 — at least 16, and the blast is announced as a natural 20.
func test_natural_20_doubles_dice() -> void:
	var caster: ManualCaster = _player().manual_caster
	var natural: Array[bool] = []
	caster.exploded.connect(func(_c: Vector2, _r: float, n: bool) -> void: natural.append(n))
	for seed_value: int in 20:
		var rat: Enemy = _rat(Vector2.ZERO, 100000.0)
		rat.save_bonus = -100  # never saves
		Dice.set_seed(seed_value)
		var expected: int = Dice.roll(16, 6, 0)
		Dice.set_seed(seed_value)
		var hits: Array[Dictionary] = caster.fireball(20, UP, Vector2.ZERO)
		assert_int(hits[0]["amount"]).is_equal(expected)
		assert_int(hits[0]["amount"]).is_greater_equal(16)
		_retire(rat)
	assert_bool(natural.all(func(n: bool) -> bool: return n)).is_true()


# (а) Thunderwave reads the enemy's save_bonus field: +100 always saves, −100 never does.
func test_thunderwave_uses_enemy_save_bonus(_do_skip := true, _skip_reason := "D-041") -> void:
	var caster: ManualCaster = _player().manual_caster
	var sure: Enemy = _rat(Vector2(40.0, 0.0))
	var never: Enemy = _rat(Vector2(-40.0, 0.0))
	sure.save_bonus = 100
	never.save_bonus = -100
	for seed_value: int in 10:
		Dice.set_seed(seed_value)
		for hit: Dictionary in caster.thunderwave(10, UP, Vector2.ZERO):
			assert_bool(hit["saved"]).is_equal(hit["enemy"] == sure)
			sure.global_position = Vector2(40.0, 0.0)
			never.global_position = Vector2(-40.0, 0.0)


# (е) Synergy: Thunderwave on a Burning enemy always adds 2d6 fire (rolled once per cast,
# right after the 2d8), shown as a separate SYNERGY hit; a not Burning enemy gets nothing.
func test_synergy_only_on_burning_always_2d6(_do_skip := true, _skip_reason := "D-041") -> void:
	var caster: ManualCaster = _player().manual_caster
	for seed_value: int in 50:
		var burning: Enemy = _rat(Vector2(40.0, 0.0))
		var plain: Enemy = _rat(Vector2(-40.0, 0.0))
		burning.apply_burning(1, 3.0)
		var styles: Array[Enemy.HitStyle] = []
		var synergy_amounts: Array[int] = []
		for enemy: Enemy in [burning, plain]:
			enemy.damaged.connect(func(_e: Enemy, a: int, _c: bool, s: Enemy.HitStyle) -> void:
				styles.append(s)
				if s == Enemy.HitStyle.SYNERGY:
					synergy_amounts.append(a))
		Dice.set_seed(seed_value)
		Dice.roll(2, 8, 0)
		var expected: int = Dice.roll(2, 6, 0)
		Dice.set_seed(seed_value)
		var hits: Array[Dictionary] = caster.thunderwave(10, UP, Vector2.ZERO)
		for hit: Dictionary in hits:
			if hit["enemy"] == burning:
				assert_int(hit["synergy"]).is_equal(expected)
				assert_int(hit["synergy"]).is_between(2, 12)
			else:
				assert_int(hit["synergy"]).is_equal(0)
		assert_array(synergy_amounts).is_equal([expected])
		assert_int(styles.count(Enemy.HitStyle.SYNERGY)).is_equal(1)
		assert_float(burning.health).is_equal(1000.0 - hits.filter(func(h: Dictionary) -> bool:
			return h["enemy"] == burning)[0]["amount"] - expected)
		_retire(burning)
		_retire(plain)


# (е) Without any Burning enemy no synergy dice are rolled and no SYNERGY hit appears.
func test_no_synergy_without_burning(_do_skip := true, _skip_reason := "D-041") -> void:
	var caster: ManualCaster = _player().manual_caster
	var rat: Enemy = _rat(Vector2(40.0, 0.0))
	var styles: Array[Enemy.HitStyle] = []
	rat.damaged.connect(func(_e: Enemy, _a: int, _c: bool, s: Enemy.HitStyle) -> void: styles.append(s))
	var hits: Array[Dictionary] = caster.thunderwave(10, UP, Vector2.ZERO)
	assert_int(hits[0]["synergy"]).is_equal(0)
	assert_array(styles).is_equal([Enemy.HitStyle.NORMAL])


# T-008 (а): with Ruin (level 3) the synergy is 2d6+2 — the fire bonus of the hero.
func test_synergy_gets_ruin_bonus(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = _player(3)
	player.choose_subclass("ruin")  # T-013: chosen on level 3, not automatic
	var caster: ManualCaster = player.manual_caster
	assert_int(caster.spell_caster.type_bonus("fire")).is_equal(2)
	assert_str(caster.synergy_dice("2d6").to_text()).is_equal("2d6+2")
	for seed_value: int in 30:
		var burning: Enemy = _rat(Vector2(40.0, 0.0))
		burning.apply_burning(1, 3.0)
		Dice.set_seed(seed_value)
		Dice.roll(2, 8, 0)  # Thunderwave 2d8 (thunder: no Ruin bonus)
		var expected: int = Dice.roll(2, 6, 2)
		Dice.set_seed(seed_value)
		var hits: Array[Dictionary] = caster.thunderwave(10, UP, Vector2.ZERO)
		assert_int(hits[0]["synergy"]).is_equal(expected)
		assert_int(hits[0]["synergy"]).is_between(4, 14)
		_retire(burning)


# T-008 (а): a natural 20 of the cast doubles the synergy dice too (4d6+2 with Ruin); the +2 is
# not doubled. Without Ruin (level 1) it is 4d6.
func test_synergy_doubles_dice_on_natural_20(_do_skip := true, _skip_reason := "D-041") -> void:
	for level: int in [1, 3]:
		var player: Player = _player(level)
		if level >= 3:
			player.choose_subclass("ruin")  # T-013
		var caster: ManualCaster = player.manual_caster
		var bonus: int = 2 if level >= 3 else 0
		var seen_above_plain_max: bool = false
		for seed_value: int in 40:
			var burning: Enemy = _rat(Vector2(40.0, 0.0))
			burning.apply_burning(1, 3.0)
			Dice.set_seed(seed_value)
			Dice.roll(4, 8, 0)  # Thunderwave 2d8 doubled on a natural 20
			var expected: int = Dice.roll(4, 6, bonus)
			Dice.set_seed(seed_value)
			var hits: Array[Dictionary] = caster.thunderwave(20, UP, Vector2.ZERO)
			assert_int(hits[0]["synergy"]).is_equal(expected)
			assert_int(hits[0]["synergy"]).is_between(4 + bonus, 24 + bonus)
			if hits[0]["synergy"] > 12 + bonus:
				seen_above_plain_max = true
			_retire(burning)
		assert_bool(seen_above_plain_max).is_true()
		caster.hero.queue_free()


## Takes a rat out of play without freeing it (auto_free frees it after the test).
func _retire(rat: Enemy) -> void:
	rat.remove_from_group(Enemy.GROUP)
	rat.global_position = Vector2(100000.0, 100000.0)


func _all_enemies() -> Array[Enemy]:
	var result: Array[Enemy] = []
	for node: Node in get_tree().get_nodes_in_group(Enemy.GROUP):
		result.append(node as Enemy)
	return result
