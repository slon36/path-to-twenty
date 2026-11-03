extends GdUnitTestSuite
## Spawner (T-003): interval curve, ring of 1100 px, cap of 150 alive, first_minute.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const SPAWNER_SCRIPT: GDScript = preload("res://game/enemies/spawner.gd")


func _spawner(target_position: Vector2 = Vector2.ZERO) -> Spawner:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.global_position = target_position
	var spawner: Spawner = auto_free(SPAWNER_SCRIPT.new()) as Spawner
	add_child(spawner)
	# The test drives time itself through advance().
	spawner.set_physics_process(false)
	spawner.target = player
	return spawner


func test_swarm_interval_curve() -> void:
	var spawner: Spawner = _spawner()
	assert_float(spawner.swarm_interval(0.0)).is_equal_approx(1.5, 0.0001)
	assert_float(spawner.swarm_interval(180.0)).is_equal_approx(1.0, 0.0001)
	assert_float(spawner.swarm_interval(360.0)).is_equal_approx(0.5, 0.0001)
	assert_float(spawner.swarm_interval(600.0)).is_equal_approx(0.5, 0.0001)
	assert_float(spawner.interval_for("giant_rat", 180.0)).is_equal_approx(1.0, 0.0001)


func test_spawn_point_is_1100_px_from_hero() -> void:
	var hero_position: Vector2 = Vector2(300.0, -150.0)
	var spawner: Spawner = _spawner(hero_position)
	Dice.set_seed(3)
	for i: int in 50:
		var enemy: Enemy = spawner.spawn("giant_rat")
		assert_object(enemy).is_not_null()
		assert_float(enemy.global_position.distance_to(hero_position)).is_equal_approx(1100.0, 0.01)
	assert_float(Spawner.ring_point(Vector2.ZERO, 1100.0, PI).distance_to(Vector2(-1100.0, 0.0))).is_less(0.01)


func test_first_rat_after_one_and_a_half_seconds() -> void:
	var spawner: Spawner = _spawner()
	spawner.advance(1.4)
	assert_int(spawner.alive_count()).is_equal(0)
	spawner.advance(0.1)
	assert_int(spawner.alive_count()).is_equal(1)


func test_no_more_than_150_alive() -> void:
	var spawner: Spawner = _spawner()
	spawner.spawn_ids = ["giant_rat", "wolf", "goblin_archer", "zombie"]  # stream roles only
	for i: int in 1200:
		spawner.advance(0.5)
	assert_int(spawner.alive_count()).is_equal(150)
	assert_int(spawner.get_child_count()).is_equal(150)
	assert_object(spawner.spawn("giant_rat")).is_null()


func test_dead_enemy_frees_a_place() -> void:
	var spawner: Spawner = _spawner()
	spawner.max_alive = 2
	var a: Enemy = spawner.spawn("giant_rat")
	spawner.spawn("giant_rat")
	assert_object(spawner.spawn("giant_rat")).is_null()
	a.take_damage(1000)
	assert_int(spawner.alive_count()).is_equal(1)
	assert_object(spawner.spawn("giant_rat")).is_not_null()


func test_enemies_come_in_by_first_minute() -> void:
	var spawner: Spawner = _spawner()
	spawner.spawn_ids = ["giant_rat", "wolf", "zombie"]
	assert_array(Array(spawner.available_ids(0.0))).contains_exactly(["giant_rat"])
	assert_array(Array(spawner.available_ids(1.0))).contains_exactly(["giant_rat", "wolf"])
	assert_array(Array(spawner.available_ids(2.5))).contains_exactly(["giant_rat", "wolf", "zombie"])


# T-008: by default all four roles and the ogre; T-010: and the boss bone_warden (from 5:30).
func test_all_roles_and_boss_by_default() -> void:
	var spawner: Spawner = _spawner()
	assert_array(Array(spawner.available_ids(5.0))).contains_exactly(["giant_rat", "wolf", "goblin_archer", "zombie", "ogre"])
	assert_array(Array(spawner.available_ids(10.0))).contains_exactly(["giant_rat", "wolf", "goblin_archer", "zombie", "ogre", "bone_warden"])


func test_stop_freezes_clock_and_enemies() -> void:
	var spawner: Spawner = _spawner()
	var enemy: Enemy = spawner.spawn("giant_rat")
	spawner.advance(2.0)
	spawner.stop()
	var time: float = spawner.run_time
	var count: int = spawner.alive_count()
	spawner.advance(10.0)
	assert_float(spawner.run_time).is_equal(time)
	assert_int(spawner.alive_count()).is_equal(count)
	assert_bool(enemy.active).is_false()
