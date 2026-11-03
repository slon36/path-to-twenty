extends GdUnitTestSuite
## All enemy roles (T-008): column spawn — the ogre comes exactly once at 3:00 (б); roles come
## from their minute, one every 4 s (в); the archer keeps 300 ± 40 px and its arrow hits only the
## hero (г); the ogre charges after a 1 s warning along the warning line (д); wolf and zombie
## speed and damage come from the data (е); looks of the roles.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const ARCHER_SCENE: PackedScene = preload("res://game/enemies/goblin_archer.tscn")
const OGRE_SCENE: PackedScene = preload("res://game/enemies/ogre.tscn")
const ARROW_SCENE: PackedScene = preload("res://game/enemies/enemy_arrow.tscn")
const SPAWNER_SCRIPT: GDScript = preload("res://game/enemies/spawner.gd")
const FRAME: float = 1.0 / 60.0


## Hero at a point that stands still and casts nothing.
func _player(at: Vector2 = Vector2.ZERO) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.global_position = at
	return player


func _spawner(ids: PackedStringArray) -> Spawner:
	var player: Player = _player()
	var spawner: Spawner = auto_free(SPAWNER_SCRIPT.new()) as Spawner
	add_child(spawner)
	spawner.set_physics_process(false)
	spawner.target = player
	spawner.spawn_ids = ids
	return spawner


## Enemy of a scene set up from its row, in the tree, time driven by the test.
func _enemy(scene: PackedScene, id: String, at: Vector2, target: Player) -> Enemy:
	var enemy: Enemy = auto_free(scene.instantiate()) as Enemy
	assert_bool(enemy.setup(id, 0.0)).is_true()
	enemy.target = target
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


## Seconds of run time at which each id spawned, while the clock runs to `seconds` frame by frame.
func _spawn_times(spawner: Spawner, seconds: float) -> Dictionary:
	var times: Dictionary = {}
	spawner.enemy_spawned.connect(func(enemy: Enemy) -> void:
		if not times.has(enemy.enemy_id):
			times[enemy.enemy_id] = []
		(times[enemy.enemy_id] as Array).append(spawner.run_time))
	for i: int in roundi(seconds * 60.0):
		spawner.advance(FRAME)
	return times


# --- (б) spawn once ---------------------------------------------------------------------------

func test_spawn_column() -> void:
	for id: String in ["giant_rat", "wolf", "goblin_archer", "zombie"]:
		assert_str(Spawner.spawn_kind(id)).is_equal("stream")
	assert_str(Spawner.spawn_kind("ogre")).is_equal("once")
	assert_str(Spawner.spawn_kind("bone_warden")).is_equal("once")


func test_ogre_comes_exactly_once_at_3_minutes() -> void:
	var spawner: Spawner = _spawner(["ogre"])
	var times: Dictionary = _spawn_times(spawner, 179.9)
	assert_bool(times.has("ogre")).is_false()
	times = _spawn_times(spawner, 0.2)
	assert_array(times.get("ogre", [])).has_size(1)
	assert_float(float(times["ogre"][0])).is_equal_approx(180.0, FRAME)
	times = _spawn_times(spawner, 180.0)  # up to 6:00: no second ogre
	assert_bool(times.has("ogre")).is_false()
	assert_int(spawner.alive_count()).is_equal(1)
	assert_bool(spawner.has_spawned_once("ogre")).is_true()


func test_ogre_is_an_elite_ogre_with_200_health() -> void:
	var spawner: Spawner = _spawner(["ogre"])
	spawner.advance(180.0)
	var ogre: Ogre = spawner.get_child(0) as Ogre
	assert_object(ogre).is_not_null()
	assert_str(ogre.role).is_equal("elite")
	assert_float(ogre.max_health).is_equal(200.0)  # no growth: hp_growth_per_min 0
	assert_int(ogre.damage_min).is_equal(6)
	assert_int(ogre.xp).is_equal(25)


func test_ogre_comes_even_at_the_cap() -> void:
	var spawner: Spawner = _spawner(["ogre"])
	spawner.max_alive = 0
	spawner.advance(180.0)
	assert_int(spawner.alive_count()).is_equal(1)
	assert_object(spawner.spawn("giant_rat")).is_null()


# --- (в) roles from their minute --------------------------------------------------------------

func test_roles_come_from_their_minute_every_4_s() -> void:
	var spawner: Spawner = _spawner(["wolf", "goblin_archer", "zombie"])
	var times: Dictionary = _spawn_times(spawner, 160.0)
	assert_float(float(times["wolf"][0])).is_equal_approx(60.0, FRAME)
	assert_float(float(times["wolf"][1])).is_equal_approx(64.0, FRAME)
	assert_float(float(times["goblin_archer"][0])).is_equal_approx(120.0, FRAME)
	assert_float(float(times["goblin_archer"][1])).is_equal_approx(124.0, FRAME)
	assert_float(float(times["zombie"][0])).is_equal_approx(150.0, FRAME)
	assert_float(float(times["zombie"][1])).is_equal_approx(154.0, FRAME)
	# 60, 64 … 160 → 26 wolves; 120 … 160 → 11 archers; 150 … 158 → 3 zombies.
	assert_array(times["wolf"]).has_size(26)
	assert_array(times["goblin_archer"]).has_size(11)
	assert_array(times["zombie"]).has_size(3)


func test_no_role_before_its_minute() -> void:
	var spawner: Spawner = _spawner(["wolf", "goblin_archer", "zombie", "ogre"])
	var times: Dictionary = _spawn_times(spawner, 59.9)
	assert_bool(times.is_empty()).is_true()


func test_each_role_gets_its_scene() -> void:
	var spawner: Spawner = _spawner(["giant_rat"])
	var parent: Node2D = auto_free(Node2D.new()) as Node2D
	add_child(parent)
	spawner.attacks_parent = parent
	var archer: GoblinArcher = spawner.spawn("goblin_archer") as GoblinArcher
	assert_object(archer).is_not_null()
	assert_object(archer.attacks_parent).is_same(parent)
	assert_object(spawner.spawn("ogre") as Ogre).is_not_null()
	var wolf: Enemy = spawner.spawn("wolf")
	assert_bool(wolf is GoblinArcher or wolf is Ogre).is_false()


# --- (г) archer -------------------------------------------------------------------------------

func test_archer_keeps_300_px() -> void:
	var player: Player = _player()
	var far: GoblinArcher = _enemy(ARCHER_SCENE, "goblin_archer", Vector2(700.0, 0.0), player) as GoblinArcher
	var near: GoblinArcher = _enemy(ARCHER_SCENE, "goblin_archer", Vector2(-60.0, 80.0), player) as GoblinArcher
	for archer: GoblinArcher in [far, near]:
		archer.shoot_range = 0.0  # this test is about distance only
	for i: int in 600:  # 10 s; at 100 px/s the far one needs 4 s, the near one 2 s
		far._physics_process(FRAME)
		near._physics_process(FRAME)
	for archer: GoblinArcher in [far, near]:
		assert_float(archer.global_position.distance_to(player.global_position)).is_between(260.0, 340.0)
	# Following a moving hero: still 300 ± 40 a few seconds later.
	player.global_position = Vector2(-400.0, 300.0)
	for i: int in 600:
		far._physics_process(FRAME)
		near._physics_process(FRAME)
	for archer: GoblinArcher in [far, near]:
		assert_float(archer.global_position.distance_to(player.global_position)).is_between(260.0, 340.0)


func test_archer_draws_bow_then_shoots_every_2_5_s() -> void:
	var player: Player = _player()
	var archer: GoblinArcher = _enemy(ARCHER_SCENE, "goblin_archer", Vector2(300.0, 0.0), player) as GoblinArcher
	var parent: Node2D = auto_free(Node2D.new()) as Node2D
	add_child(parent)
	archer.attacks_parent = parent
	var shots: Array[float] = []
	var draw_frames: int = 0
	var clock: Array[float] = [0.0]  # boxed: a lambda captures locals by value
	archer.arrow_fired.connect(func(_arrow: EnemyArrow) -> void: shots.append(clock[0]))
	for i: int in 600:  # 10 s
		clock[0] += FRAME
		archer._physics_process(FRAME)
		if archer.is_drawing_bow():
			draw_frames += 1
	assert_array(shots).has_size(4)
	for k: int in shots.size():
		assert_float(shots[k]).is_equal_approx(2.5 * (k + 1), 2.0 * FRAME)
	# 0.3 s of drawing before each shot (18 frames, the shot frame itself not counted).
	assert_int(draw_frames).is_between(4 * 17, 4 * 18)
	var arrow: EnemyArrow = parent.get_child(0) as EnemyArrow
	assert_float(arrow.speed).is_equal(350.0)
	assert_int(arrow.damage).is_equal(2)
	assert_float(arrow.direction.dot(Vector2.LEFT)).is_greater(0.99)


func test_archer_does_not_move_while_drawing() -> void:
	var player: Player = _player()
	var archer: GoblinArcher = _enemy(ARCHER_SCENE, "goblin_archer", Vector2(400.0, 0.0), player) as GoblinArcher
	while not archer.is_drawing_bow():
		archer._physics_process(FRAME)
	var at: Vector2 = archer.global_position
	archer._physics_process(FRAME)
	assert_bool(archer.global_position.is_equal_approx(at)).is_true()


func test_arrow_layers_hit_only_the_hero() -> void:
	var arrow: EnemyArrow = auto_free(ARROW_SCENE.instantiate()) as EnemyArrow
	assert_int(arrow.collision_layer).is_equal(1 << 3)  # layer 4 enemy_attacks
	assert_int(arrow.collision_mask).is_equal(1)  # mask: layer 1 player only


func test_arrow_flies_through_enemies_and_hits_the_hero() -> void:
	var player: Player = _player()
	var rat: Enemy = _enemy(ENEMY_SCENE, "giant_rat", Vector2(-120.0, 0.0), player)
	var arrow: EnemyArrow = ARROW_SCENE.instantiate() as EnemyArrow
	arrow.direction = Vector2.RIGHT
	arrow.position = Vector2(-220.0, 0.0)
	add_child(arrow)
	var hits: Array[int] = []
	arrow.hit.connect(func(_p: Player, amount: int) -> void: hits.append(amount))
	for i: int in 90:  # 1.5 s: 220 px at 350 px/s takes ~0.6 s
		await get_tree().physics_frame
		if not is_instance_valid(arrow):
			break
	assert_array(hits).is_equal([2])
	assert_int(player.health).is_equal(player.max_health - 2)
	assert_float(rat.health).is_equal(rat.max_health)
	assert_bool(is_instance_valid(arrow)).is_false()


func test_arrow_can_be_dodged() -> void:
	var player: Player = _player()
	var arrow: EnemyArrow = ARROW_SCENE.instantiate() as EnemyArrow
	arrow.direction = Vector2.RIGHT
	arrow.position = Vector2(-220.0, 0.0)
	add_child(arrow)
	player.global_position = Vector2(0.0, 120.0)  # stepped aside after the shot
	for i: int in 60:
		await get_tree().physics_frame
	assert_int(player.health).is_equal(player.max_health)
	arrow.queue_free()


# --- (д) ogre charge --------------------------------------------------------------------------

func test_ogre_charges_after_1_s_warning_along_the_line() -> void:
	var player: Player = _player()
	var ogre: Ogre = _enemy(OGRE_SCENE, "ogre", Vector2(800.0, 0.0), player) as Ogre
	# Walks first, then warns: about 4.5 s of walking (one charge per 6 s, warning and rush included).
	var walk_frames: int = 0
	while not ogre.is_warning() and walk_frames < 600:
		ogre._physics_process(FRAME)
		walk_frames += 1
	assert_int(walk_frames).is_between(269, 271)
	var start: Vector2 = ogre.global_position
	var line: Vector2 = ogre.charge_direction
	assert_float(line.dot(Vector2.LEFT)).is_greater(0.999)
	# The hero steps aside: the line does not follow.
	player.global_position = Vector2(0.0, 400.0)
	var warning_frames: int = 1  # the frame the warning started on
	while ogre.is_warning():
		assert_bool(ogre.global_position.is_equal_approx(start)).is_true()
		ogre._physics_process(FRAME)
		if ogre.is_warning():
			warning_frames += 1
	assert_int(warning_frames).is_between(59, 61)  # 1 s
	assert_bool(ogre.is_charging()).is_true()
	assert_bool(ogre.charge_direction.is_equal_approx(line)).is_true()
	var charge_frames: int = 0
	while ogre.is_charging():
		ogre._physics_process(FRAME)
		charge_frames += 1
	assert_int(charge_frames).is_between(29, 31)  # 0.5 s
	var moved: Vector2 = ogre.global_position - start
	assert_float(moved.length()).is_equal_approx(300.0, 12.0)  # 600 px/s × 0.5 s
	assert_float(absf(moved.normalized().cross(line))).is_less(0.01)  # along the line
	assert_int(player.health).is_equal(player.max_health)


func test_ogre_charge_hits_for_6_once() -> void:
	var player: Player = _player()
	player.max_health = 50
	player.reset_health()
	var ogre: Ogre = _enemy(OGRE_SCENE, "ogre", Vector2(250.0, 0.0), player) as Ogre
	ogre.start_warning()
	for i: int in 60:
		ogre._physics_process(FRAME)
	assert_bool(ogre.is_charging()).is_true()
	assert_int(player.health).is_equal(50)  # no hit during the warning
	while ogre.is_charging():
		ogre._physics_process(FRAME)
	assert_int(player.health).is_equal(44)


func test_ogre_charge_passes_through_enemies() -> void:
	var player: Player = _player()
	var ogre: Ogre = _enemy(OGRE_SCENE, "ogre", Vector2(800.0, 0.0), player) as Ogre
	var mask: int = ogre.collision_mask
	ogre.start_warning()
	for i: int in 60:
		ogre._physics_process(FRAME)
	assert_int(ogre.collision_mask).is_equal(1)
	while ogre.is_charging():
		ogre._physics_process(FRAME)
	assert_int(ogre.collision_mask).is_equal(mask)


# --- (е) wolf and zombie from the data --------------------------------------------------------

func test_wolf_and_zombie_speed_and_damage_from_data() -> void:
	var expected: Dictionary = {"wolf": [260.0, 2], "zombie": [70.0, 3]}
	for id: String in expected:
		var player: Player = _player()
		var enemy: Enemy = _enemy(ENEMY_SCENE, id, Vector2(500.0, 0.0), player)
		assert_float(enemy.speed).is_equal(float(Data.enemies[id]["speed"]))
		assert_float(enemy.speed).is_equal(expected[id][0])
		assert_int(enemy.damage_min).is_equal(expected[id][1])
		# One frame of running at the hero: speed / 60 px.
		enemy._physics_process(FRAME)
		assert_float(500.0 - enemy.global_position.x).is_equal_approx(expected[id][0] / 60.0, 0.05)
		# One contact hit takes the damage from the data.
		enemy.update_contact(FRAME, true)
		assert_int(player.health).is_equal(player.max_health - expected[id][1])


# --- Looks ------------------------------------------------------------------------------------

func test_role_looks_radius_and_collision() -> void:
	var expected: Dictionary = {"giant_rat": 12.0, "wolf": 14.0, "goblin_archer": 12.0, "zombie": 16.0, "ogre": 32.0}
	var colors: Array[Color] = []
	for id: String in expected:
		var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
		assert_bool(enemy.setup(id, 0.0)).is_true()
		assert_float(enemy.radius).is_equal(expected[id])
		var circle: CircleShape2D = (enemy.get_node("CollisionShape") as CollisionShape2D).shape as CircleShape2D
		assert_float(circle.radius).is_equal(expected[id])
		assert_bool(colors.has(enemy.body_color)).is_false()
		colors.append(enemy.body_color)
	var wolf: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	wolf.setup("wolf", 0.0)
	assert_int(wolf.shape).is_equal(Enemy.Shape.OVAL)
	# The shape resource is not shared: a rat keeps radius 12 next to an ogre.
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	rat.setup("giant_rat", 0.0)
	assert_float(((rat.get_node("CollisionShape") as CollisionShape2D).shape as CircleShape2D).radius).is_equal(12.0)
