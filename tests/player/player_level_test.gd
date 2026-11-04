extends GdUnitTestSuite
## Hero growth (T-005): (з) +6 health per level, current and maximum (prototype.md §3);
## special rewards on levels 3, 4, 5 (prototype.md §2).

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")


func _player() -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	return player


# (з) prototype.md §3: 8 on level 1, 20 on 3, 32 on 5, 56 on 9.
func test_health_plus_6_per_level() -> void:
	var player: Player = _player()
	assert_int(player.max_health).is_equal(8)
	player.experience.add(10)
	assert_int(player.level).is_equal(2)
	assert_int(player.max_health).is_equal(14)
	assert_int(player.health).is_equal(14)
	player.experience.add(15)
	assert_int(player.max_health).is_equal(20)
	player.experience.add(60)
	assert_int(player.max_health).is_equal(32)
	player.experience.add(1000)
	assert_int(player.level).is_equal(9)
	assert_int(player.max_health).is_equal(56)


func test_level_adds_6_to_current_health_when_hurt() -> void:
	var player: Player = _player()
	player.take_damage(5)
	var seen: Array[Vector2i] = []
	player.health_changed.connect(func(c: int, m: int) -> void: seen.append(Vector2i(c, m)))
	player.experience.add(10)
	assert_int(player.health).is_equal(9)  # 3 + 6
	assert_int(player.max_health).is_equal(14)
	assert_array(seen).contains([Vector2i(9, 14)])


func test_spell_save_dc_by_level() -> void:
	var player: Player = _player()
	assert_int(player.spell_save_dc()).is_equal(13)  # level 1: 8 + 2 + 3
	player.experience.add(85)  # level 5
	assert_int(player.intelligence).is_equal(18)
	assert_int(player.spell_save_dc()).is_equal(15)  # prototype.md §3
	player.experience.add(1000)  # level 9
	assert_int(player.spell_save_dc()).is_equal(16)


func test_special_rewards_on_levels_3_4_5() -> void:
	var player: Player = _player()
	var rewards_by_level: Dictionary = {}
	player.leveled_up.connect(func(level: int, rewards: Array[Dictionary]) -> void:
		rewards_by_level[level] = rewards)
	player.experience.add(140)  # levels 2…6
	assert_array(rewards_by_level.keys()).contains_exactly([2, 3, 4, 5, 6])
	assert_array(rewards_by_level[2]).is_empty()
	assert_array(rewards_by_level[6]).is_empty()
	# T-013: the subclass is chosen on level 3 (main scene), its reward line comes from the choice.
	assert_array(rewards_by_level[3]).is_empty()
	assert_bool(player.needs_subclass()).is_true()
	assert_str(player.choose_subclass("ruin")["key"]).is_equal("UI_REWARD_RUIN")
	assert_bool(player.needs_subclass()).is_false()
	assert_str(rewards_by_level[4][0]["key"]).is_equal("UI_REWARD_ASI")
	assert_array(rewards_by_level[4][0]["args"]).is_equal([2, 14])  # «Интеллект +2, Сл 14»
	assert_str(rewards_by_level[5][0]["key"]).is_equal("UI_REWARD_CANTRIPS")
	# T-018: the spell of button 3 is chosen on level 5 (main scene) — no automatic Fireball line.
	assert_int(rewards_by_level[5].size()).is_equal(1)
	assert_bool(player.fireball_learned).is_true()


func test_dead_hero_gets_no_experience() -> void:
	var player: Player = _player()
	player.take_damage(100)
	player.add_xp(50)
	assert_int(player.experience.total).is_equal(0)
	assert_int(player.level).is_equal(1)
