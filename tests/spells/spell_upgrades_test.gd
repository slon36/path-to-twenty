extends GdUnitTestSuite
## Spell numbers after level rewards (T-005): (д) +1 die and −15% cooldown change the numbers,
## (е) Ruin +2 only to fire and lightning, (ж) cantrips roll two dice from level 5.
## T-004 cleanup: Magic Missile takes its 3 darts from "3x1d4+1".

const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const FRAME: float = 1.0 / 60.0

var _world: Node2D = null


func before_test() -> void:
	_world = auto_free(Node2D.new()) as Node2D
	add_child(_world)


func _caster(spells: PackedStringArray = ["fire_bolt"]) -> SpellCaster:
	var caster: SpellCaster = auto_free(SpellCaster.new()) as SpellCaster
	caster.start_spells = spells
	add_child(caster)
	caster.set_physics_process(false)
	caster.world = _world
	return caster


func _rat(at: Vector2, health: float = 100000.0) -> Enemy:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	rat.setup("giant_rat", 0.0)
	rat.max_health = health
	rat.health = health
	add_child(rat)
	rat.global_position = at
	return rat


# (д) T-014 bigger die: Fire Bolt 1d10 → 1d12, range 1–10 → 1–12, and the projectile rolls it.
func test_die_size_upgrade_changes_damage() -> void:
	var caster: SpellCaster = _caster()
	var before: DamageDice = caster.damage_for("fire_bolt")
	assert_str(before.to_text()).is_equal("1d10")
	assert_str(caster.damage_for("fire_bolt", 0, 1).to_text()).is_equal("1d12")  # preview
	assert_bool(caster.upgrade("fire_bolt", SpellCaster.UPGRADE_DIE_SIZE)).is_true()
	var after: DamageDice = caster.damage_for("fire_bolt")
	assert_str(after.to_text()).is_equal("1d12")
	assert_int(after.minimum()).is_equal(1)
	assert_int(after.maximum()).is_equal(12)
	assert_float(after.average()).is_equal(6.5)
	var shots: Array[Projectile] = caster.cast("fire_bolt", _rat(Vector2(100.0, 0.0)))
	assert_str(shots[0].damage.to_text()).is_equal("1d12")


func test_die_size_upgrade_of_magic_missile_keeps_three_darts() -> void:
	var caster: SpellCaster = _caster(["magic_missile"])
	caster.upgrade("magic_missile", SpellCaster.UPGRADE_DIE_SIZE)
	assert_str(caster.damage_for("magic_missile").to_text()).is_equal("3x1d6+1")
	assert_int(caster.cast("magic_missile", _rat(Vector2(100.0, 0.0))).size()).is_equal(3)


# (д) −15% cooldown: 1.0 → 0.85 → 0.7225 s, and the spell fires more often.
func test_cooldown_upgrade_changes_cooldown() -> void:
	var caster: SpellCaster = _caster()
	assert_float(caster.cooldown_for("fire_bolt")).is_equal_approx(1.0, 0.0001)
	assert_bool(caster.upgrade("fire_bolt", SpellCaster.UPGRADE_COOLDOWN)).is_true()
	assert_float(caster.cooldown_for("fire_bolt")).is_equal_approx(0.85, 0.0001)
	caster.upgrade("fire_bolt", SpellCaster.UPGRADE_COOLDOWN)
	assert_float(caster.cooldown_for("fire_bolt")).is_equal_approx(0.7225, 0.0001)
	_rat(Vector2(3000.0, 0.0))
	var casts: Array[String] = []
	caster.spell_cast.connect(func(id: String) -> void: casts.append(id))
	for i: int in 600:
		caster.advance(FRAME)
	assert_int(casts.size()).is_between(13, 15)  # 10 s / 0.7225 s ≈ 13.8


func test_radius_upgrade_only_for_radius_spells() -> void:
	var caster: SpellCaster = _caster()
	assert_float(caster.radius_for("shocking_grasp")).is_equal(110.0)
	assert_float(caster.radius_for("shocking_grasp", 1)).is_equal_approx(132.0, 0.0001)
	assert_float(caster.radius_for("fire_bolt")).is_equal(0.0)
	assert_bool(caster.upgrade("fire_bolt", SpellCaster.UPGRADE_RADIUS)).is_false()


# (е) Ruin (level 3): +2 to fire and lightning, nothing to cold or force.
func test_ruin_bonus_only_fire_and_lightning() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	var caster: SpellCaster = player.spell_caster
	player.apply_level(2)
	assert_int(caster.damage_for("fire_bolt").flat).is_equal(0)
	player.apply_level(3)
	assert_str(player.subclass).is_equal("")  # T-013: chosen, not automatic
	assert_int(caster.damage_for("fire_bolt").flat).is_equal(0)
	player.choose_subclass("ruin")
	assert_str(player.subclass).is_equal("ruin")
	assert_int(caster.damage_for("fire_bolt").flat).is_equal(2)  # fire
	assert_int(caster.damage_for("scorching_ray").flat).is_equal(2)  # fire
	assert_int(caster.damage_for("fireball").flat).is_equal(2)  # fire
	assert_int(caster.damage_for("shocking_grasp").flat).is_equal(0)  # lightning aura: no bonus (D-034)
	assert_int(caster.type_bonus("lightning")).is_equal(2)
	assert_int(caster.damage_for("ray_of_frost").flat).is_equal(0)  # cold
	assert_int(caster.damage_for("magic_missile").flat).is_equal(1)  # force: own +1 only
	assert_int(caster.damage_for("thunderwave").flat).is_equal(0)  # thunder
	assert_int(caster.damage_for("fire_bolt").minimum()).is_equal(3)
	assert_int(caster.damage_for("fire_bolt").maximum()).is_equal(12)


# (ж) From level 5 cantrips roll two dice: Fire Bolt 2d10, Ray of Frost 2d8; Magic Missile stays.
func test_cantrips_roll_two_dice_from_level_5() -> void:
	var caster: SpellCaster = _caster(["fire_bolt", "ray_of_frost", "magic_missile"])
	caster.hero_level = 4
	assert_str(caster.damage_for("fire_bolt").to_text()).is_equal("1d10")
	assert_str(caster.damage_for("ray_of_frost").to_text()).is_equal("1d8")
	caster.hero_level = 5
	assert_str(caster.damage_for("fire_bolt").to_text()).is_equal("2d10")
	assert_str(caster.damage_for("ray_of_frost").to_text()).is_equal("2d8")
	assert_str(caster.damage_for("shocking_grasp").to_text()).is_equal("2d8")
	assert_str(caster.damage_for("magic_missile").to_text()).is_equal("3x1d4+1")
	# T-014: the bigger die keeps the level 5 die: 2d10 → 2d12.
	caster.upgrade("fire_bolt", SpellCaster.UPGRADE_DIE_SIZE)
	assert_str(caster.damage_for("fire_bolt").to_text()).is_equal("2d12")


func test_player_level_5_scales_cantrips() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.experience.add(85)  # level 5
	player.choose_subclass("ruin")  # T-013
	assert_int(player.level).is_equal(5)
	assert_int(player.spell_caster.hero_level).is_equal(5)
	# 2d10 plus Ruin +2 (level 3).
	assert_str(player.spell_caster.damage_for("fire_bolt").to_text()).is_equal("2d10+2")


# T-004 cleanup: no darts param, the count comes from damage_dice.
func test_magic_missile_darts_from_damage_dice() -> void:
	assert_bool((Data.spells["magic_missile"]["params"] as Dictionary).has("darts")).is_false()
	var caster: SpellCaster = _caster(["magic_missile"])
	assert_int(caster.damage_for("magic_missile").count).is_equal(3)
	assert_int(caster.cast("magic_missile", _rat(Vector2(100.0, 0.0))).size()).is_equal(3)
