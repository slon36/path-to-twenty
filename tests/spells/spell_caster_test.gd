extends GdUnitTestSuite
## SpellCaster and projectiles (T-004): cooldown, nearest target, Magic Missile, F4 order, layers.

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://game/spells/projectile.tscn")
const FRAME: float = 1.0 / 60.0

var _world: Node2D = null


func before_test() -> void:
	_world = auto_free(Node2D.new()) as Node2D
	add_child(_world)


func _caster(spells: PackedStringArray = ["fire_bolt"]) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)  # the test drives time through advance()
	caster.world = _world
	caster.global_position = Vector2.ZERO
	return caster


## A giant rat that stands still (no target) at a point; health can be raised for long tests.
func _rat(at: Vector2, health: float = 7.0) -> Enemy:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(rat.setup("giant_rat", 0.0)).is_true()
	rat.max_health = health
	rat.health = health
	add_child(rat)
	rat.global_position = at
	return rat


func _projectiles() -> Array[Projectile]:
	var result: Array[Projectile] = []
	for node: Node in _world.get_children():
		if node is Projectile and not node.is_queued_for_deletion():
			result.append(node as Projectile)
	return result


func test_hero_starts_with_fire_bolt_only() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	assert_object(player.spell_caster).is_not_null()
	assert_array(player.spell_caster.known_spells()).contains_exactly(["fire_bolt"])


# (в) 10 s of simulation: Fire Bolt (cooldown 1.0 s) fires 10 ± 1 times.
func test_fire_bolt_fires_10_times_in_10_seconds() -> void:
	var caster: SpellCaster = _caster()
	_rat(Vector2(300.0, 0.0), 100000.0)
	var casts: Array[String] = []
	caster.spell_cast.connect(func(id: String) -> void: casts.append(id))
	for i: int in 600:
		caster.advance(FRAME)
	assert_int(casts.size()).is_between(9, 11)


func test_no_enemies_no_shots_and_no_stored_shots() -> void:
	var caster: SpellCaster = _caster()
	var casts: Array[String] = []
	caster.spell_cast.connect(func(id: String) -> void: casts.append(id))
	for i: int in 300:
		caster.advance(FRAME)
	assert_int(casts.size()).is_equal(0)
	assert_int(_projectiles().size()).is_equal(0)
	# An enemy appears: one shot right away, not five saved up.
	_rat(Vector2(300.0, 0.0), 1000.0)
	caster.advance(FRAME)
	assert_int(casts.size()).is_equal(1)
	assert_float(caster.cooldown_left("fire_bolt")).is_greater(0.9)


func test_aims_at_nearest_living_enemy() -> void:
	var caster: SpellCaster = _caster()
	var far: Enemy = _rat(Vector2(0.0, 500.0))
	var near: Enemy = _rat(Vector2(-200.0, 0.0))
	assert_object(SpellCaster.nearest_enemy(get_tree(), Vector2.ZERO)).is_same(near)
	caster.advance(FRAME)
	var shots: Array[Projectile] = _projectiles()
	assert_int(shots.size()).is_equal(1)
	assert_object(shots[0].target).is_same(near)
	assert_vector(shots[0].direction).is_equal_approx(Vector2.LEFT, Vector2(0.001, 0.001))
	near.take_damage(100)
	assert_object(SpellCaster.nearest_enemy(get_tree(), Vector2.ZERO)).is_same(far)


func test_fire_bolt_projectile_from_data() -> void:
	var caster: SpellCaster = _caster()
	var shots: Array[Projectile] = caster.cast("fire_bolt", _rat(Vector2(100.0, 0.0)))
	assert_int(shots.size()).is_equal(1)
	var bolt: Projectile = shots[0]
	assert_float(bolt.speed).is_equal(750.0)
	assert_bool(bolt.homing).is_false()
	assert_bool(bolt.can_crit).is_true()
	assert_float(bolt.slow_fraction).is_equal(0.0)
	assert_object(bolt.color).is_equal(SpellCaster.DAMAGE_COLORS["fire"])
	assert_int(bolt.damage.sides).is_equal(10)


# Layer 3 player_attacks, mask = enemies only (conventions.md §6).
func test_projectile_touches_only_enemies() -> void:
	var bolt: Projectile = auto_free(PROJECTILE_SCENE.instantiate()) as Projectile
	assert_int(bolt.collision_layer).is_equal(1 << 2)
	assert_int(bolt.collision_mask).is_equal(1 << 1)


func test_fire_bolt_hits_first_enemy_through_physics() -> void:
	var caster: SpellCaster = _caster()
	var first: Enemy = _rat(Vector2(150.0, 0.0), 1000.0)
	var second: Enemy = _rat(Vector2(250.0, 0.0), 1000.0)
	var hits: Array[Enemy] = []
	first.damaged.connect(func(e: Enemy, _a: int, _c: bool, _s: Enemy.HitStyle) -> void: hits.append(e))
	second.damaged.connect(func(e: Enemy, _a: int, _c: bool, _s: Enemy.HitStyle) -> void: hits.append(e))
	caster.cast("fire_bolt", first)
	for i: int in 60:
		await get_tree().physics_frame
		if not hits.is_empty():
			break
	await get_tree().physics_frame
	assert_array(hits).contains_exactly([first])
	assert_float(first.health).is_less(1000.0)
	assert_float(second.health).is_equal(1000.0)


func test_ray_of_frost_slows_on_hit() -> void:
	var caster: SpellCaster = _caster(["ray_of_frost"])
	var rat: Enemy = _rat(Vector2(100.0, 0.0), 1000.0)
	var shots: Array[Projectile] = caster.cast("ray_of_frost", rat)
	assert_float(shots[0].speed).is_equal(900.0)
	assert_object(shots[0].color).is_equal(SpellCaster.DAMAGE_COLORS["cold"])
	shots[0].strike(rat)
	assert_bool(rat.is_slowed()).is_true()
	assert_float(rat.current_speed()).is_equal_approx(84.0, 0.001)
	assert_float(rat.slow_time_left()).is_equal_approx(2.0, 0.001)


# (г) Magic Missile: 3 darts, all 3 hit a running target, no crit.
func test_magic_missile_three_darts_all_hit_without_crit() -> void:
	var caster: SpellCaster = _caster(["magic_missile"])
	var rat: Enemy = _rat(Vector2(400.0, 0.0), 1000.0)
	var hits: Array[Dictionary] = []
	rat.damaged.connect(func(_e: Enemy, amount: int, is_crit: bool, _s: Enemy.HitStyle) -> void:
		hits.append({"amount": amount, "is_crit": is_crit}))
	var darts: Array[Projectile] = caster.cast("magic_missile", rat)
	assert_int(darts.size()).is_equal(3)
	for dart: Projectile in darts:
		assert_bool(dart.homing).is_true()
		assert_bool(dart.can_crit).is_false()
		assert_float(dart.speed).is_equal(550.0)
		dart.set_physics_process(false)
	# The rat runs away at its full speed, sideways and back; darts follow it.
	for i: int in 300:
		rat.global_position += Vector2(0.0, 1.0).rotated(i * 0.05) * rat.speed * FRAME
		for dart: Projectile in darts:
			if is_instance_valid(dart):
				dart.advance(FRAME)
	assert_int(hits.size()).is_equal(3)
	for hit: Dictionary in hits:
		assert_bool(hit["is_crit"]).is_false()
		assert_int(hit["amount"]).is_between(2, 5)


func test_magic_missile_never_crits_over_many_casts() -> void:
	Dice.set_seed(1)
	var caster: SpellCaster = _caster(["magic_missile"])
	var rat: Enemy = _rat(Vector2(50.0, 0.0), 100000.0)
	var flags: Array[bool] = []
	rat.damaged.connect(func(_e: Enemy, _a: int, is_crit: bool, _s: Enemy.HitStyle) -> void: flags.append(is_crit))
	for i: int in 200:
		for dart: Projectile in caster.cast("magic_missile", rat):
			dart.strike(rat)
	assert_int(flags.size()).is_equal(600)
	assert_bool(flags.has(true)).is_false()


func test_magic_missile_retargets_when_target_dies() -> void:
	var caster: SpellCaster = _caster(["magic_missile"])
	var weak: Enemy = _rat(Vector2(100.0, 0.0), 1.0)
	var other: Enemy = _rat(Vector2(-300.0, 0.0), 1000.0)
	var weak_hits: Array[int] = []
	var other_hits: Array[int] = []
	weak.damaged.connect(func(_e: Enemy, a: int, _c: bool, _s: Enemy.HitStyle) -> void: weak_hits.append(a))
	other.damaged.connect(func(_e: Enemy, a: int, _c: bool, _s: Enemy.HitStyle) -> void: other_hits.append(a))
	var darts: Array[Projectile] = caster.cast("magic_missile", weak)
	for dart: Projectile in darts:
		dart.set_physics_process(false)
	for i: int in 300:
		for dart: Projectile in darts:
			if is_instance_valid(dart):
				dart.advance(FRAME)
	assert_int(weak_hits.size()).is_equal(1)
	assert_int(other_hits.size()).is_equal(2)


# F4 (T-004): fire_bolt → ray_of_frost → magic_missile.
func test_debug_learn_order() -> void:
	var caster: SpellCaster = _caster()
	assert_str(caster.learn_next_debug()).is_equal("ray_of_frost")
	assert_str(caster.learn_next_debug()).is_equal("magic_missile")
	assert_str(caster.learn_next_debug()).is_equal("")
	assert_array(caster.known_spells()).contains_exactly(["fire_bolt", "ray_of_frost", "magic_missile"])


func test_each_spell_has_its_own_cooldown() -> void:
	var caster: SpellCaster = _caster(["fire_bolt", "ray_of_frost", "magic_missile"])
	_rat(Vector2(3000.0, 0.0), 100000.0)
	var casts: Dictionary = {}
	caster.spell_cast.connect(func(id: String) -> void: casts[id] = casts.get(id, 0) + 1)
	for i: int in 600:
		caster.advance(FRAME)
	assert_int(casts["fire_bolt"]).is_between(9, 11)  # 1.0 s
	assert_int(casts["ray_of_frost"]).is_between(6, 8)  # 1.5 s → 7
	assert_int(casts["magic_missile"]).is_between(5, 6)  # 2.0 s (T-012) → 5


func test_manual_spell_cannot_be_learned() -> void:
	var caster: SpellCaster = _caster()
	var result: Array = []
	await assert_error(func() -> void: result.append(caster.learn("fireball"))) \
		.is_push_error("SpellCaster: spell 'fireball' is not an auto attack")
	assert_bool(result[0]).is_false()


func test_inactive_caster_does_not_fire() -> void:
	var caster: SpellCaster = _caster()
	_rat(Vector2(100.0, 0.0))
	caster.active = false
	caster.advance(FRAME)
	assert_int(_projectiles().size()).is_equal(0)
