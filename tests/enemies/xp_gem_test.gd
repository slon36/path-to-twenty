extends GdUnitTestSuite
## Experience crystal (T-005, test б): collected inside the 80 px pickup radius, not outside;
## layer 5 pickups; enemies drop a crystal with the xp of their role.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const GEM_SCENE: PackedScene = preload("res://game/enemies/xp_gem.tscn")
const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const FRAME: float = 1.0 / 60.0


func after_test() -> void:
	get_tree().paused = false


func _player() -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	return player


func _gem(player: Player, at: Vector2, amount: int = 1) -> XpGem:
	var gem: XpGem = auto_free(GEM_SCENE.instantiate()) as XpGem
	gem.amount = amount
	gem.target = player
	add_child(gem)
	gem.set_physics_process(false)
	gem.global_position = at
	return gem


func test_gem_is_on_pickups_layer() -> void:
	var gem: XpGem = auto_free(GEM_SCENE.instantiate()) as XpGem
	assert_int(gem.collision_layer).is_equal(1 << 4)
	assert_int(gem.collision_mask).is_equal(0)


func test_pickup_radius_is_80() -> void:
	assert_float(_player().pickup_radius).is_equal(80.0)


# (б) Inside the radius: flies to the hero and counts once.
func test_gem_inside_radius_is_collected() -> void:
	var player: Player = _player()
	var gem: XpGem = _gem(player, Vector2(75.0, 0.0), 2)
	for i: int in 60:
		gem.advance(FRAME)
	assert_bool(gem.is_collected()).is_true()
	assert_int(player.experience.total).is_equal(2)
	gem.collect()
	assert_int(player.experience.total).is_equal(2)


# (б) Outside the radius: stays and does not count.
func test_gem_outside_radius_is_not_collected() -> void:
	var player: Player = _player()
	var gem: XpGem = _gem(player, Vector2(0.0, 85.0))
	for i: int in 300:
		gem.advance(FRAME)
	assert_bool(gem.is_attracted()).is_false()
	assert_bool(gem.is_collected()).is_false()
	assert_vector(gem.global_position).is_equal(Vector2(0.0, 85.0))
	assert_int(player.experience.total).is_equal(0)


func test_attracted_gem_follows_the_hero() -> void:
	var player: Player = _player()
	var gem: XpGem = _gem(player, Vector2(79.0, 0.0))
	gem.advance(FRAME)
	assert_bool(gem.is_attracted()).is_true()
	player.global_position = Vector2(-200.0, 0.0)  # the hero walks away: the crystal still comes
	for i: int in 60:
		gem.advance(FRAME)
	assert_bool(gem.is_collected()).is_true()
	assert_int(player.experience.total).is_equal(1)


func test_enemy_reads_xp_of_its_role() -> void:
	var expected: Dictionary = {"giant_rat": 1, "wolf": 2, "goblin_archer": 2, "zombie": 3, "ogre": 25}
	for id: String in expected:
		var enemy: Enemy = auto_free(preload("res://game/enemies/enemy.tscn").instantiate()) as Enemy
		assert_bool(enemy.setup(id, 0.0)).is_true()
		assert_int(enemy.xp).is_equal(expected[id])


func test_dead_rat_drops_a_crystal_in_main() -> void:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var pickups: Node2D = main.get_node("Pickups") as Node2D
	var rat: Enemy = spawner.spawn("giant_rat")
	rat.global_position = Vector2(500.0, 0.0)
	rat.take_damage(1000)
	await get_tree().process_frame
	var gems: Array[Node] = pickups.get_children()
	assert_int(gems.size()).is_equal(1)
	var gem: XpGem = gems[0] as XpGem
	assert_int(gem.amount).is_equal(1)
	assert_vector(gem.global_position).is_equal_approx(Vector2(500.0, 0.0), Vector2(0.01, 0.01))
