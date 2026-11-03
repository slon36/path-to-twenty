extends GdUnitTestSuite
## Boss Bone Warden (T-010, prototype.md §6): it comes exactly once at 5:30 and the streams stop (а);
## while a totem stands the boss takes 0 damage (б); all 3 broken → 15 s window → the totems rise
## again with 40 health (в); the circle slam hits only inside 160 px and only after the 1 s warning,
## for 8–12 (г); 6 rats every 12 s (д); totems give no experience (ж). Victory (е) — main/victory_test.

const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const BOSS_SCENE: PackedScene = preload("res://game/enemies/bone_warden.tscn")
const SPAWNER_SCRIPT: GDScript = preload("res://game/enemies/spawner.gd")
const FRAME: float = 1.0 / 60.0
## Slam tests stand away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(5000.0, 5000.0)


## Hero at a point that stands still and casts nothing; health 100 so a slam does not kill it.
func _player(at: Vector2 = Vector2.ZERO) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.global_position = at
	player.max_health = 100
	player.reset_health()
	return player


## Spawner driven by the test (no physics frames), hero at the origin.
func _spawner(ids: PackedStringArray, player: Player = null) -> Spawner:
	if player == null:
		player = _player()
	var spawner: Spawner = auto_free(SPAWNER_SCRIPT.new()) as Spawner
	add_child(spawner)
	spawner.set_physics_process(false)
	spawner.target = player
	spawner.spawn_ids = ids
	return spawner


## Boss spawned through a spawner (totems raised and adopted), time driven by the test.
func _boss(spawner: Spawner) -> BoneWarden:
	var boss: BoneWarden = spawner.spawn("bone_warden", true) as BoneWarden
	boss.set_physics_process(false)
	for totem: BoneTotem in boss.totems():
		totem.set_physics_process(false)
	return boss


## Boss alone (no spawner, no totems) at a point, chasing target; time driven by the test.
func _lone_boss(at: Vector2, target: Player) -> BoneWarden:
	var boss: BoneWarden = auto_free(BOSS_SCENE.instantiate()) as BoneWarden
	assert_bool(boss.setup("bone_warden", 5.5)).is_true()
	boss.target = target
	add_child(boss)
	boss.set_physics_process(false)
	boss.global_position = at
	return boss


func _break_totems(boss: BoneWarden) -> void:
	for totem: BoneTotem in boss.totems():
		totem.take_damage(1000)


func test_boss_row_and_look() -> void:
	var boss: BoneWarden = _lone_boss(Vector2(500.0, 0.0), _player())
	assert_float(boss.max_health).is_equal(950.0)
	assert_float(boss.speed).is_equal(60.0)
	assert_float(boss.radius).is_equal(40.0)
	assert_str(boss.role).is_equal("boss")
	assert_int(boss.xp).is_equal(0)
	# Contact damage 8; the 8–12 range is the slam's.
	assert_int(boss.roll_contact_damage()).is_equal(8)
	assert_str(Spawner.spawn_kind("bone_warden")).is_equal(Spawner.SPAWN_ONCE)


# (а) Exactly once at 5:30; from then on no stream enemy comes, the clock goes on.
func test_boss_comes_once_at_5_30_and_streams_stop() -> void:
	var spawner: Spawner = _spawner(["giant_rat", "wolf", "bone_warden"])
	var boss_times: Array[float] = []
	var stream_after_boss: Array[String] = []
	var totems_with_boss: Array[int] = [0]
	spawner.enemy_spawned.connect(func(enemy: Enemy) -> void:
		if enemy is BoneWarden:
			boss_times.append(spawner.run_time)
		elif enemy is BoneTotem:
			totems_with_boss[0] += 1
		elif not boss_times.is_empty():
			stream_after_boss.append(enemy.enemy_id))
	for i: int in 60 * 60 * 8:
		spawner.advance(FRAME)
		# The test kills what comes, so the cap of 150 never hides the streams.
		if spawner.alive_count() > 100 and boss_times.is_empty():
			for child: Node in spawner.get_children():
				(child as Enemy).take_damage(100000)
	assert_int(boss_times.size()).is_equal(1)
	assert_float(boss_times[0]).is_equal_approx(330.0, FRAME + 0.0001)
	assert_bool(spawner.has_spawned_once("bone_warden")).is_true()
	assert_bool(spawner.streams_stopped).is_true()
	assert_array(stream_after_boss).is_empty()
	assert_int(totems_with_boss[0]).is_equal(3)
	assert_bool(spawner.running).is_true()
	assert_float(spawner.run_time).is_equal_approx(480.0, 0.01)


func test_alive_enemies_stay_when_boss_comes() -> void:
	var spawner: Spawner = _spawner(["giant_rat", "bone_warden"])
	var rat: Enemy = spawner.spawn("giant_rat")
	spawner.run_time = 329.0
	spawner.advance(1.0)
	assert_bool(spawner.has_spawned_once("bone_warden")).is_true()
	assert_bool(is_instance_valid(rat) and not rat.is_dead()).is_true()
	assert_bool(rat.active).is_true()


func test_totems_stand_350_px_around_the_boss() -> void:
	var spawner: Spawner = _spawner(["bone_warden"])
	var boss: BoneWarden = _boss(spawner)
	var totems: Array[BoneTotem] = boss.totems()
	assert_int(totems.size()).is_equal(3)
	var angles: Array[float] = []
	for totem: BoneTotem in totems:
		assert_float(totem.global_position.distance_to(boss.global_position)).is_equal_approx(350.0, 0.01)
		assert_float(totem.max_health).is_equal(40.0)
		assert_bool(totem.is_in_group(Enemy.GROUP)).is_true()
		angles.append((totem.global_position - boss.global_position).angle())
	# Evenly: 120° apart.
	for i: int in 3:
		var gap: float = absf(angle_difference(angles[i], angles[(i + 1) % 3]))
		assert_float(gap).is_equal_approx(TAU / 3.0, 0.001)


func test_totems_do_not_move_and_are_targets() -> void:
	var player: Player = _player()
	var spawner: Spawner = _spawner(["bone_warden"], player)
	var boss: BoneWarden = _boss(spawner)
	var totem: BoneTotem = boss.totems()[0]
	var at: Vector2 = totem.global_position
	totem.move(1.0)
	assert_vector(totem.global_position).is_equal(at)
	assert_bool(totem.immovable).is_true()
	assert_object(player.manual_caster.knock_back(totem, at + Vector2(10.0, 0.0), 150.0)).is_null()
	# Spells find it like any enemy: area hits and the auto attack aim.
	assert_bool(Enemy.in_radius(get_tree(), at, 10.0).has(totem)).is_true()
	assert_object(SpellCaster.nearest_enemy(get_tree(), at + Vector2(0.0, 60.0))).is_same(totem)


# (б) While a totem stands the boss takes no damage and shows a blocked «0».
func test_no_damage_while_a_totem_stands() -> void:
	var spawner: Spawner = _spawner(["bone_warden"])
	var boss: BoneWarden = _boss(spawner)
	var hits: Array = []
	boss.damaged.connect(func(_enemy: Enemy, amount: int, _crit: bool, style: Enemy.HitStyle) -> void:
		hits.append([amount, style]))
	assert_bool(boss.is_shielded()).is_true()
	boss.take_damage(50)
	assert_float(boss.health).is_equal(950.0)
	assert_array(hits).is_equal([[0, Enemy.HitStyle.BLOCKED]])
	# Two of three broken — still shielded.
	var totems: Array[BoneTotem] = boss.totems()
	totems[0].take_damage(40)
	totems[1].take_damage(100)
	assert_int(boss.totems_standing()).is_equal(1)
	boss.take_damage(50)
	boss.apply_burning(1, 3.0)
	boss.tick_status(1.0)
	assert_float(boss.health).is_equal(950.0)
	assert_bool(boss.is_vulnerable()).is_false()


# (в) All three broken → 15 s window → the totems rise again with 40 health, same places
# relative to the boss, and the shield is back.
func test_window_of_15_s_then_totems_rise_again() -> void:
	var spawner: Spawner = _spawner(["bone_warden"])
	var boss: BoneWarden = _boss(spawner)
	var offsets: Array[Vector2] = []
	for totem: BoneTotem in boss.totems():
		offsets.append(totem.global_position - boss.global_position)
	_break_totems(boss)
	assert_bool(boss.is_shielded()).is_false()
	assert_bool(boss.is_vulnerable()).is_true()
	assert_float(boss.window_left()).is_equal(15.0)
	assert_int(boss.windows_opened).is_equal(1)
	boss.take_damage(50)
	assert_float(boss.health).is_equal(900.0)
	# The boss walks during the window; the totems rise around its new place.
	boss.global_position += Vector2(123.0, -45.0)
	for i: int in roundi(14.9 * 60.0):
		boss.advance_window(FRAME)
	assert_bool(boss.is_vulnerable()).is_true()
	for i: int in 6:
		boss.advance_window(FRAME)
	assert_bool(boss.is_vulnerable()).is_false()
	assert_bool(boss.is_shielded()).is_true()
	var risen: Array[BoneTotem] = boss.totems()
	assert_int(risen.size()).is_equal(3)
	for i: int in 3:
		assert_float(risen[i].health).is_equal(40.0)
		assert_bool(risen[i].is_inside_tree()).is_true()
		assert_vector(risen[i].global_position - boss.global_position).is_equal_approx(offsets[i], Vector2(0.01, 0.01))
	boss.take_damage(50)
	assert_float(boss.health).is_equal(900.0)
	# The second window counts as the second one.
	_break_totems(boss)
	assert_int(boss.windows_opened).is_equal(2)


# (г) Slam: red circle for 1 s first, then 8–12 only inside 160 px.
func test_slam_hits_inside_after_the_warning() -> void:
	var player: Player = _player(O + Vector2(150.0, 0.0))
	var boss: BoneWarden = _lone_boss(O, player)
	boss.speed = 0.0  # stays put: the test checks the circle, not the walk
	for i: int in roundi(4.0 * 60.0) - 1:
		boss.move(FRAME)
	assert_bool(boss.is_slam_warning()).is_false()
	boss.move(FRAME)
	assert_bool(boss.is_slam_warning()).is_true()
	# The whole warning second: no damage yet.
	for i: int in 59:
		boss.move(FRAME)
		assert_int(player.health).is_equal(100)
	assert_bool(boss.is_slam_warning()).is_true()
	boss.move(FRAME)
	assert_bool(boss.is_slam_warning()).is_false()
	assert_int(boss.slams_done).is_equal(1)
	assert_int(100 - player.health).is_between(8, 12)


func test_slam_misses_outside_160_px() -> void:
	var player: Player = _player(O + Vector2(170.0, 0.0))
	var boss: BoneWarden = _lone_boss(O, player)
	boss.speed = 0.0
	for i: int in 5 * 60:
		boss.move(FRAME)
	assert_int(boss.slams_done).is_equal(1)
	assert_int(player.health).is_equal(100)
	# Stepping out during the warning saves the hero too.
	player.global_position = O + Vector2(100.0, 0.0)
	for i: int in 4 * 60 + 30:
		boss.move(FRAME)
	assert_bool(boss.is_slam_warning()).is_true()
	player.global_position = O + Vector2(0.0, 161.0)
	for i: int in 30:
		boss.move(FRAME)
	assert_int(boss.slams_done).is_equal(2)
	assert_int(player.health).is_equal(100)
	assert_bool(boss.in_slam_area(O + Vector2(160.0, 0.0))).is_true()
	assert_bool(boss.in_slam_area(O + Vector2(160.5, 0.0))).is_false()


func test_slam_damage_is_8_to_12() -> void:
	var boss: BoneWarden = _lone_boss(O, _player())
	Dice.set_seed(10)
	var seen: Dictionary = {}
	for i: int in 500:
		var amount: int = boss.roll_slam_damage()
		assert_int(amount).is_between(8, 12)
		seen[amount] = true
	assert_int(seen.size()).is_equal(5)


func test_slam_every_5_s() -> void:
	var player: Player = _player(O + Vector2(1000.0, 0.0))
	var boss: BoneWarden = _lone_boss(O, player)
	boss.speed = 0.0
	for i: int in 20 * 60:
		boss.move(FRAME)
	assert_int(boss.slams_done).is_equal(4)


# (д) 6 rats around the boss every 12 s.
func test_six_rats_every_12_s() -> void:
	var spawner: Spawner = _spawner(["bone_warden"])
	var boss: BoneWarden = _boss(spawner)
	var rats: Array[Enemy] = []
	spawner.enemy_spawned.connect(func(enemy: Enemy) -> void:
		if enemy.enemy_id == "giant_rat":
			rats.append(enemy))
	for i: int in roundi(12.0 * 60.0) - 1:
		boss.advance_summon(FRAME)
	assert_int(rats.size()).is_equal(0)
	boss.advance_summon(FRAME)
	assert_int(rats.size()).is_equal(6)
	for rat: Enemy in rats:
		assert_bool(rat.is_inside_tree()).is_true()
		assert_float(rat.global_position.distance_to(boss.global_position)).is_equal_approx(boss.summon_distance, 0.01)
		assert_object(rat.target).is_same(spawner.target)
	for i: int in 24 * 60:
		boss.advance_summon(FRAME)
	assert_int(rats.size()).is_equal(18)
	assert_int(boss.summons_done).is_equal(3)


# (ж) Totems give no experience.
func test_totems_give_no_experience() -> void:
	var spawner: Spawner = _spawner(["bone_warden"])
	var boss: BoneWarden = _boss(spawner)
	for totem: BoneTotem in boss.totems():
		assert_int(totem.xp).is_equal(0)
		assert_str(totem.role).is_equal(BoneTotem.TOTEM_ROLE)
