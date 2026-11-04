extends GdUnitTestSuite
## Scorching Ray and Shocking Grasp (T-007): 3 rays at different nearest enemies, Burning on hit,
## cooldown 4 s (г); Shocking Grasp hits everyone in 110 px (T-009: 60 → 90, T-012: → 110) and nobody
## beyond, «radius +20%» gives 132 px, Ruin +2 lightning and the cantrip growth on level 5 (д).

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const FRAME: float = 1.0 / 60.0

var _world: Node2D = null


func before_test() -> void:
	_world = auto_free(Node2D.new()) as Node2D
	add_child(_world)


func _caster(spells: PackedStringArray) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)  # the test drives time through advance()
	caster.world = _world
	caster.global_position = Vector2.ZERO
	return caster


## A giant rat (radius 12) that stands still at a point.
func _rat(at: Vector2, health: float = 1000.0) -> Enemy:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	assert_bool(rat.setup("giant_rat", 0.0)).is_true()
	rat.max_health = health
	rat.health = health
	add_child(rat)
	rat.set_physics_process(false)
	rat.global_position = at
	return rat


func _projectiles() -> Array[Projectile]:
	var result: Array[Projectile] = []
	for node: Node in _world.get_children():
		if node is Projectile and not node.is_queued_for_deletion():
			result.append(node as Projectile)
	return result


# (г) Three rays, each at a different nearest enemy when there are enough.
func test_scorching_ray_three_rays_at_different_targets() -> void:
	var caster: SpellCaster = _caster(["scorching_ray"])
	var a: Enemy = _rat(Vector2(100.0, 0.0))
	var b: Enemy = _rat(Vector2(0.0, 150.0))
	var c: Enemy = _rat(Vector2(-200.0, 0.0))
	_rat(Vector2(600.0, 0.0))  # farthest: no ray
	caster.advance(FRAME)
	var rays: Array[Projectile] = _projectiles()
	assert_int(rays.size()).is_equal(3)
	var targets: Array = rays.map(func(p: Projectile) -> Enemy: return p.target)
	assert_array(targets).contains_exactly_in_any_order([a, b, c])
	for ray: Projectile in rays:
		assert_bool(ray.homing).is_true()
		assert_bool(ray.can_crit).is_true()
		assert_int(ray.damage.count).is_equal(3)
		assert_str(ray.damage.to_text()).is_equal("3x2d6")


# (г) Fewer enemies than rays: the rays share the targets; one enemy takes all three.
func test_scorching_ray_one_enemy_takes_all_rays() -> void:
	var caster: SpellCaster = _caster(["scorching_ray"])
	var only: Enemy = _rat(Vector2(100.0, 0.0))
	var rays: Array[Projectile] = caster.cast("scorching_ray", only)
	assert_int(rays.size()).is_equal(3)
	for ray: Projectile in rays:
		assert_object(ray.target).is_same(only)


# (г) Every ray reaches its target, deals 2d6 and sets it Burning for 3 s.
func test_scorching_ray_hits_and_sets_burning() -> void:
	var caster: SpellCaster = _caster(["scorching_ray"])
	var a: Enemy = _rat(Vector2(100.0, 0.0))
	var b: Enemy = _rat(Vector2(0.0, -120.0))
	var c: Enemy = _rat(Vector2(-90.0, 30.0))
	var rays: Array[Projectile] = caster.cast("scorching_ray", a)
	for i: int in 60:
		for ray: Projectile in rays:
			ray.advance(FRAME)
	for rat: Enemy in [a, b, c]:
		assert_bool(rat.is_burning()).is_true()
		assert_float(rat.burning_time_left()).is_equal_approx(3.0, 0.0001)
		assert_float(rat.health).is_between(1000.0 - 24.0, 1000.0 - 2.0)  # 2d6, crit 4d6


# (г) Scorching Ray waits 4 s between volleys.
func test_scorching_ray_cooldown_4_s() -> void:
	var caster: SpellCaster = _caster(["scorching_ray"])
	_rat(Vector2(300.0, 0.0))
	var casts: Array[String] = []
	caster.spell_cast.connect(func(id: String) -> void: casts.append(id))
	assert_float(caster.cooldown_for("scorching_ray")).is_equal(4.0)
	for i: int in 4 * 60 * 3:  # 12 s: casts at 0, 4, 8
		caster.advance(FRAME)
	assert_int(casts.size()).is_equal(3)


# (д) Shocking Grasp hits every enemy whose circle is within 110 px and nobody beyond
# (T-009 step 1а: 60 → 90 px; T-012 step 3: → 110 px).
func test_shocking_grasp_hits_all_in_110_px_only() -> void:
	var caster: SpellCaster = _caster(["shocking_grasp"])
	assert_float(caster.radius_for("shocking_grasp")).is_equal(110.0)
	var near: Array[Enemy] = [
		_rat(Vector2(30.0, 0.0)), _rat(Vector2(0.0, -100.0)), _rat(Vector2(-110.0 - 12.0 + 1.0, 0.0)),
	]
	var far: Enemy = _rat(Vector2(0.0, 110.0 + 12.0 + 2.0))
	var hits: Array[Dictionary] = caster.pulse("shocking_grasp")
	var hit_enemies: Array = hits.map(func(h: Dictionary) -> Enemy: return h["enemy"])
	assert_array(hit_enemies).contains_exactly_in_any_order(near)
	for rat: Enemy in near:
		assert_float(rat.health).is_less(1000.0)
	assert_float(far.health).is_equal(1000.0)
	for hit: Dictionary in hits:
		assert_int(hit["amount"]).is_between(1, 16)  # 1d8, crit 2d8


# (д) «Radius +20%» makes it 132 px: the enemy at 135 px is now reached.
func test_shocking_grasp_radius_upgrade_132_px() -> void:
	var caster: SpellCaster = _caster(["shocking_grasp"])
	var rat: Enemy = _rat(Vector2(135.0, 0.0))  # reach 110 + 12 = 122 < 135
	assert_array(caster.pulse("shocking_grasp")).is_empty()
	assert_bool(caster.upgrade("shocking_grasp", SpellCaster.UPGRADE_RADIUS)).is_true()
	assert_float(caster.radius_for("shocking_grasp")).is_equal_approx(132.0, 0.0001)
	assert_int(caster.pulse("shocking_grasp").size()).is_equal(1)  # reach 132 + 12 = 144
	assert_float(rat.health).is_less(1000.0)


# (д) Every 1.2 s (T-012: was 2 s) while enemies are near; with nobody near it waits ready and
# strikes at once.
func test_shocking_grasp_every_1_2_s_and_waits_ready() -> void:
	var caster: SpellCaster = _caster(["shocking_grasp"])
	var casts: Array[String] = []
	caster.spell_cast.connect(func(id: String) -> void: casts.append(id))
	var rat: Enemy = _rat(Vector2(500.0, 0.0))
	for i: int in 120:
		caster.advance(FRAME)
	assert_array(casts).is_empty()
	rat.global_position = Vector2(40.0, 0.0)
	caster.advance(FRAME)
	assert_int(casts.size()).is_equal(1)
	for i: int in 354:  # 5.9 s more: at 1.2, 2.4, 3.6, 4.8
		caster.advance(FRAME)
	assert_int(casts.size()).is_equal(5)


# (д) The cantrip rolls 2d8 from hero level 5. T-013 (D-034): the aura gets no Ruin bonus.
func test_shocking_grasp_ruin_and_cantrip_growth() -> void:
	var caster: SpellCaster = _caster(["shocking_grasp"])
	caster.add_type_bonus("lightning", 2)
	assert_str(caster.damage_for("shocking_grasp").to_text()).is_equal("1d8")
	caster.hero_level = 5
	assert_str(caster.damage_for("shocking_grasp").to_text()).is_equal("2d8")
	_rat(Vector2(30.0, 0.0))
	for i: int in 30:
		for hit: Dictionary in caster.pulse("shocking_grasp"):
			# 2d8 without +2: 2–16; a natural 20 of the auto attack doubles the dice: 4–32.
			var top: int = 32 if hit["is_crit"] else 16
			assert_int(hit["amount"]).is_between(2, top)


# T-012: lightning arcs, one per enemy hit, instead of the flash circle.
func test_shocking_grasp_shows_lightning_arcs() -> void:
	var caster: SpellCaster = _caster(["shocking_grasp"])
	_rat(Vector2(30.0, 0.0))
	_rat(Vector2(-40.0, 20.0))
	caster.pulse("shocking_grasp")
	var arcs: Array[Node] = caster.get_children().filter(func(n: Node) -> bool: return n is LightningArc)
	assert_int(arcs.size()).is_equal(1)
	assert_int((arcs[0] as LightningArc).arc_count()).is_equal(2)
	var rings: int = caster.get_children().filter(func(n: Node) -> bool: return n is FadeRing).size()
	assert_int(rings).is_equal(0)
