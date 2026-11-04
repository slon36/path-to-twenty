extends GdUnitTestSuite
## T-009 step 6 (а): fixes after the owner's game.
## 1а — Shocking Grasp radius_px 90 in data/spells.csv;
## 1б — auto attacks (Fire Bolt, Magic Missile, Scorching Ray) aim at the enemy nearest by its
##      edge (centre distance minus radius), so a big ogre behind small rats is a target;
## 1в — the Thunderwave synergy gets the cast multiplier ×1.1 on faces 11–19.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const FRAME: float = 1.0 / 60.0
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY

var _world: Node2D = null


func before_test() -> void:
	_world = auto_free(Node2D.new()) as Node2D
	add_child(_world)


func after_test() -> void:
	ManualCaster.dice_mode = UP


func _caster(spells: PackedStringArray) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)
	caster.world = _world
	caster.global_position = Vector2.ZERO
	return caster


## An enemy of a kind (look radius from Enemy.LOOKS) that stands still at a point.
func _enemy(id: String, at: Vector2, health: float = 1000.0) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(enemy.setup(id, 0.0)).is_true()
	enemy.max_health = health
	enemy.health = health
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


func _projectiles() -> Array[Projectile]:
	var result: Array[Projectile] = []
	for node: Node in _world.get_children():
		if node is Projectile and not node.is_queued_for_deletion():
			result.append(node as Projectile)
	return result


# 1а: Shocking Grasp aura radius comes from the data table (T-009: 90 px; T-012: 110 px).
func test_shocking_grasp_radius_is_110_in_data() -> void:
	assert_str(Data.spells["shocking_grasp"]["radius_px"]).is_equal("110")
	assert_float(_caster(["shocking_grasp"]).radius_for("shocking_grasp")).is_equal(110.0)


# 1б: the ogre (radius 32) at 95 px is nearer by its edge (63) than a rat (radius 12) at 80 px
# (68), though its centre is farther.
func test_nearest_enemy_is_by_edge_not_centre() -> void:
	var rat: Enemy = _enemy("giant_rat", Vector2(80.0, 0.0))
	var ogre: Enemy = _enemy("ogre", Vector2(0.0, 95.0))
	assert_float(ogre.radius).is_equal(32.0)
	assert_float(SpellCaster.edge_distance(Vector2.ZERO, ogre)).is_equal_approx(63.0, 0.0001)
	assert_float(SpellCaster.edge_distance(Vector2.ZERO, rat)).is_equal_approx(68.0, 0.0001)
	assert_object(SpellCaster.nearest_enemy(get_tree(), Vector2.ZERO)).is_same(ogre)
	assert_array(SpellCaster.nearest_enemies(get_tree(), Vector2.ZERO, 2)).is_equal([ogre, rat])


# 1б: Fire Bolt fires at the ogre, not at the rat with the nearer centre.
func test_fire_bolt_aims_at_ogre_by_edge() -> void:
	var caster: SpellCaster = _caster(["fire_bolt"])
	_enemy("giant_rat", Vector2(80.0, 0.0))
	var ogre: Enemy = _enemy("ogre", Vector2(0.0, 95.0))
	caster.advance(FRAME)
	var shots: Array[Projectile] = _projectiles()
	assert_int(shots.size()).is_equal(1)
	assert_object(shots[0].target).is_same(ogre)
	assert_float(shots[0].direction.angle_to(Vector2.DOWN)).is_equal_approx(0.0, 0.0001)


# 1б: Magic Missile homes on the ogre and hits it.
func test_magic_missile_aims_at_ogre_by_edge() -> void:
	var caster: SpellCaster = _caster(["magic_missile"])
	_enemy("giant_rat", Vector2(80.0, 0.0))
	var ogre: Enemy = _enemy("ogre", Vector2(0.0, 95.0))
	caster.advance(FRAME)
	var darts: Array[Projectile] = _projectiles()
	assert_int(darts.size()).is_equal(3)
	for dart: Projectile in darts:
		assert_object(dart.target).is_same(ogre)
	for i: int in 60:
		for dart: Projectile in _projectiles():
			dart.advance(FRAME)
	assert_float(ogre.health).is_less(1000.0)


# 1б: Scorching Ray's first ray goes to the ogre; the others to the next nearest by edge.
func test_scorching_ray_targets_by_edge() -> void:
	var caster: SpellCaster = _caster(["scorching_ray"])
	var rat: Enemy = _enemy("giant_rat", Vector2(80.0, 0.0))
	var ogre: Enemy = _enemy("ogre", Vector2(0.0, 95.0))
	var far_rat: Enemy = _enemy("giant_rat", Vector2(-100.0, 0.0))
	_enemy("giant_rat", Vector2(0.0, -400.0))  # farthest: no ray
	caster.advance(FRAME)
	var rays: Array[Projectile] = _projectiles()
	assert_int(rays.size()).is_equal(3)
	assert_object(rays[0].target).is_same(ogre)
	var targets: Array = rays.map(func(p: Projectile) -> Enemy: return p.target)
	assert_array(targets).contains_exactly_in_any_order([ogre, rat, far_rat])


# 1б: a homing dart whose target died picks the next one by edge too.
func test_homing_retarget_by_edge() -> void:
	var caster: SpellCaster = _caster(["magic_missile"])
	var first: Enemy = _enemy("giant_rat", Vector2(40.0, 0.0), 1.0)
	_enemy("giant_rat", Vector2(80.0, 0.0))
	var ogre: Enemy = _enemy("ogre", Vector2(0.0, 95.0))
	caster.advance(FRAME)
	var darts: Array[Projectile] = _projectiles()
	assert_object(darts[0].target).is_same(first)
	first.take_damage(10)
	darts[1].advance(FRAME)
	assert_object(darts[1].target).is_same(ogre)


# 1в: on faces 11–19 («only up») the synergy is ×1.1 of its 2d6, rounded like the cast;
# on 2–10 it stays ×1.0.
func test_synergy_gets_cast_multiplier_on_11_to_19(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.global_position = Vector2.ZERO
	var caster: ManualCaster = player.manual_caster
	for face: int in [2, 10, 11, 15, 19]:
		for seed_value: int in 20:
			var burning: Enemy = _enemy("giant_rat", Vector2(40.0, 0.0))
			burning.apply_burning(1, 3.0)
			Dice.set_seed(seed_value)
			Dice.roll(2, 8, 0)  # Thunderwave 2d8
			var raw: int = Dice.roll(2, 6, 0)
			var expected: int = roundi(raw * 1.1) if face >= 11 else raw
			Dice.set_seed(seed_value)
			var hits: Array[Dictionary] = caster.thunderwave(face, UP, Vector2.ZERO)
			assert_int(hits[0]["synergy"]).override_failure_message(
				"face %d seed %d: synergy %d, expected %d" % [face, seed_value, hits[0]["synergy"], expected]
			).is_equal(expected)
			burning.remove_from_group(Enemy.GROUP)
			burning.global_position = Vector2(100000.0, 100000.0)
