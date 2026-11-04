extends GdUnitTestSuite
## Feel pass 2 (T-012): auto attack hits make no sound (а); quiet sounds start at most 4 times in
## 0.25 s, the crystal chain rises in pitch (б); a natural 20 plays only its own sound — no crit
## sounds per enemy and no spell sound (в); − and = change the volume by 3 dB within −40..0, M
## mutes (г); Shocked: 0.6 s without contact damage, the enemy stands, the boss keeps walking (д);
## the new numbers of Shocking Grasp, Magic Missile, Fire Bolt and the hero come from the data (е).
## Also: the tiers of every sound (step 1) and the lightning arcs of Shocking Grasp.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const OGRE_SCENE: PackedScene = preload("res://game/enemies/ogre.tscn")
const BOSS_SCENE: PackedScene = preload("res://game/enemies/bone_warden.tscn")
const FRAME: float = 1.0 / 60.0
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(9000.0, -9000.0)
## T-012 step 1: which sound has which importance.
const QUIET: Array[StringName] = [&"enemy_death", &"gem_pickup", &"hero_hurt"]
## T-016: the wand's Lightning Bolt is medium («средний уровень»), so is its crumbling.
const MEDIUM: Array[StringName] = [
	&"cast_roll", &"thunderwave", &"teleport", &"level_up", &"dm_roll", &"lightning_bolt", &"item_crumble", &"burning_hands",
	&"chromatic_orb", &"ice_knife", &"grease",  # T-019: button 1 — medium
]
const LOUD: Array[StringName] = [
	&"natural_20", &"fireball", &"ogre_spawn", &"boss_spawn", &"victory", &"hero_death",
	&"ice_storm", &"vitriolic_sphere",  # T-019: button 3 — loud like Fireball
]

var _volume_before: float = 0.0


func before_test() -> void:
	_volume_before = Sound.volume_db()
	Sound.reset_counts()
	Sound.set_muted(false)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sound.set_volume_db(_volume_before)
	Sound.set_muted(false)
	Sound.reset_counts()
	ManualCaster.dice_mode = ManualCaster.DiceMode.UP_ONLY


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	(main.get_node("Spawner") as Spawner).stop()
	return main


## Waits until at least `seconds` of the real clock Sound uses (Time.get_ticks_msec) went by:
## without a window a timer of N s can end a little earlier on that clock.
func _real_seconds(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + ceili(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame


## Hero at a point that stands still and casts nothing.
func _player(at: Vector2) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.max_health = 1000
	player.reset_health()
	player.global_position = at
	return player


## Enemy of a scene from its row, in the tree, time driven by the test.
func _enemy(scene: PackedScene, id: String, at: Vector2, target: Player) -> Enemy:
	var enemy: Enemy = auto_free(scene.instantiate()) as Enemy
	assert_bool(enemy.setup(id, 0.0)).is_true()
	enemy.target = target
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


func _key(code: Key) -> InputEventKey:
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = code
	press.pressed = true
	return press


# Step 1: quiet −18 dB, medium −8 dB, loud 0 dB; hits are not sounds at all.
func test_sound_tiers() -> void:
	assert_float(Sound.TIER_DB[Sound.Tier.QUIET]).is_equal(-18.0)
	assert_float(Sound.TIER_DB[Sound.Tier.MEDIUM]).is_equal(-8.0)
	assert_float(Sound.TIER_DB[Sound.Tier.LOUD]).is_equal(0.0)
	for id: StringName in QUIET:
		assert_int(Sound.tier_of(id)).override_failure_message("%s not quiet" % id).is_equal(Sound.Tier.QUIET)
	for id: StringName in MEDIUM:
		assert_int(Sound.tier_of(id)).override_failure_message("%s not medium" % id).is_equal(Sound.Tier.MEDIUM)
	for id: StringName in LOUD:
		assert_int(Sound.tier_of(id)).override_failure_message("%s not loud" % id).is_equal(Sound.Tier.LOUD)
	assert_int(Sound.SOUNDS.size()).is_equal(QUIET.size() + MEDIUM.size() + LOUD.size())
	assert_bool(Sound.SOUNDS.has(&"hit")).is_false()
	assert_bool(Sound.SOUNDS.has(&"crit")).is_false()
	for id: StringName in Sound.SOUNDS:
		assert_bool(Sound.has_sound(id)).override_failure_message("no stream for %s" % id).is_true()


# (а) Auto attack hits, plain and crit, ask for no sound; a fire bolt that hits too.
func test_auto_attack_hits_are_silent() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var rat: Enemy = spawner.spawn("giant_rat", true)
	rat.max_health = 1000.0
	rat.health = 1000.0
	rat.set_physics_process(false)
	rat.global_position = player.global_position + Vector2(80.0, 0.0)
	var hits: Array[bool] = []
	rat.damaged.connect(func(_e: Enemy, _a: int, is_crit: bool, _s: Enemy.HitStyle) -> void: hits.append(is_crit))
	Sound.reset_counts()
	rat.take_damage(1)
	rat.take_damage(1, true)
	# A fire bolt that reaches the rat (a non-homing bolt hits through physics: strike directly).
	var bolt: Projectile = player.spell_caster.cast("fire_bolt", rat)[0]
	bolt.strike(rat)
	assert_int(hits.size()).is_equal(3)
	assert_bool(hits.has(true)).is_true()
	assert_int(Sound.total_requests()).is_equal(0)


# (б) A quiet sound starts at most 4 times in 0.25 s; after the window it starts again.
func test_quiet_sounds_at_most_4_in_quarter_second() -> void:
	for i: int in 10:
		Sound.play(&"enemy_death")
	assert_int(Sound.request_count(&"enemy_death")).is_equal(10)
	assert_int(Sound.start_count(&"enemy_death")).is_equal(4)
	# Each quiet sound has its own limit.
	for i: int in 6:
		Sound.play(&"hero_hurt")
	assert_int(Sound.start_count(&"hero_hurt")).is_less_equal(4)
	await _real_seconds(0.27)
	for i: int in 10:
		Sound.play(&"enemy_death")
	assert_int(Sound.start_count(&"enemy_death")).is_equal(8)


# (б) A medium or loud sound has no such limit (only its voices).
func test_medium_sounds_have_no_quiet_limit() -> void:
	assert_int(Sound.QUIET_LIMIT).is_equal(4)
	assert_int(Sound.QUIET_WINDOW_MS).is_equal(250)
	Sound.play(&"cast_roll")
	Sound.play(&"cast_roll")
	assert_int(Sound.start_count(&"cast_roll")).is_equal(2)


# (б) Crystals picked up in a row ring higher and higher; after a pause the chain starts again.
func test_crystal_chain_rises_in_pitch() -> void:
	var pitches: Array[float] = []
	for i: int in 3:
		assert_bool(Sound.play(&"gem_pickup")).is_true()
		pitches.append(Sound.last_pitch(&"gem_pickup"))
	assert_float(pitches[0]).is_equal_approx(1.0, 0.0001)
	assert_float(pitches[1]).is_greater(pitches[0])
	assert_float(pitches[2]).is_greater(pitches[1])
	await _real_seconds(Sound.CHAIN_GAP_MS / 1000.0 + 0.1)
	Sound.play(&"gem_pickup")
	assert_float(Sound.last_pitch(&"gem_pickup")).is_equal_approx(1.0, 0.0001)


# (в) Natural 20 on button 1 and Fireball: crits, but only the natural 20 sound.
# T-019: button 1 is Chromatic Orb (D-041): it crits its one target when it lands.
func test_natural_20_plays_only_its_own_sound() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var caster: ManualCaster = player.manual_caster
	var crits: Array[Enemy] = []
	for offset: Vector2 in [Vector2(40.0, 0.0), Vector2(-40.0, 0.0), Vector2(0.0, 50.0)]:
		var rat: Enemy = spawner.spawn("giant_rat", true)
		rat.max_health = 1000.0
		rat.health = 1000.0
		rat.set_physics_process(false)
		rat.global_position = player.global_position + offset
		rat.damaged.connect(func(e: Enemy, _a: int, is_crit: bool, _s: Enemy.HitStyle) -> void:
			if is_crit:
				crits.append(e))
	Sound.reset_counts()
	assert_int(caster.try_cast(0)).is_equal(ManualCaster.Result.CAST)
	caster._pending["face"] = 20
	caster.finish_roll()
	caster.advance(0.2)  # the orb lands
	assert_int(crits.size()).is_greater_equal(1)
	caster.fireball(20, ManualCaster.DiceMode.UP_ONLY, player.global_position)
	assert_int(crits.size()).is_greater_equal(4)
	main.end_slow_motion()
	assert_int(Sound.request_count(&"natural_20")).is_equal(1)
	assert_int(Sound.request_count(&"chromatic_orb")).is_equal(0)
	assert_int(Sound.request_count(&"fireball")).is_equal(0)
	# Everything asked for: the die rolling, then the natural 20 itself.
	assert_int(Sound.total_requests()).is_equal(Sound.request_count(&"cast_roll") + 1)


# (в) Without a natural 20 the spells keep their sounds.
func test_ordinary_casts_keep_spell_sounds() -> void:
	var main: Node2D = _main()
	var caster: ManualCaster = (main.get_node("Player") as Player).manual_caster
	caster.thunderwave(10, ManualCaster.DiceMode.UP_ONLY, Vector2.ZERO)
	caster.fireball(10, ManualCaster.DiceMode.UP_ONLY, Vector2(300.0, 0.0))
	assert_int(Sound.request_count(&"thunderwave")).is_equal(1)
	assert_int(Sound.request_count(&"fireball")).is_equal(1)


# (г) − and = (physical keys) change the volume by 3 dB, never above 0 or below −40.
func test_minus_and_equal_change_volume_by_3_db() -> void:
	var down: Array[InputEvent] = InputMap.action_get_events(&"volume_down")
	var up: Array[InputEvent] = InputMap.action_get_events(&"volume_up")
	assert_int((down[0] as InputEventKey).physical_keycode).is_equal(KEY_MINUS)
	assert_int((up[0] as InputEventKey).physical_keycode).is_equal(KEY_EQUAL)
	assert_float(Sound.DEFAULT_VOLUME_DB).is_equal(-10.0)
	assert_float(float(ProjectSettings.get_setting(Sound.VOLUME_SETTING))).is_equal(-10.0)
	Sound.set_volume_db(-10.0)
	Sound._unhandled_input(_key(KEY_EQUAL))
	assert_float(Sound.volume_db()).is_equal_approx(-7.0, 0.001)
	Sound._unhandled_input(_key(KEY_MINUS))
	Sound._unhandled_input(_key(KEY_MINUS))
	assert_float(Sound.volume_db()).is_equal_approx(-13.0, 0.001)
	for i: int in 10:
		Sound._unhandled_input(_key(KEY_EQUAL))
	assert_float(Sound.volume_db()).is_equal_approx(0.0, 0.001)
	for i: int in 20:
		Sound._unhandled_input(_key(KEY_MINUS))
	assert_float(Sound.volume_db()).is_equal_approx(-40.0, 0.001)
	Sound._unhandled_input(_key(KEY_EQUAL))
	assert_float(Sound.volume_db()).is_equal_approx(-37.0, 0.001)
	# M still mutes, the volume stays.
	Sound._unhandled_input(_key(KEY_M))
	assert_bool(Sound.is_bus_muted()).is_true()
	assert_float(Sound.volume_db()).is_equal_approx(-37.0, 0.001)


# (д) A Shocked rat that touches the hero stands still and does not bite for 0.6 s, then bites.
func test_shocked_rat_stands_and_does_not_bite() -> void:
	var player: Player = _player(O)
	var rat: Enemy = _enemy(ENEMY_SCENE, "giant_rat", O + Vector2(20.0, 0.0), player)
	assert_bool(rat.is_touching(player)).is_true()
	rat.apply_shocked(0.6)
	var start: Vector2 = rat.global_position
	for i: int in 34:  # 0.567 s
		rat._physics_process(FRAME)
		assert_vector(rat.global_position).is_equal(start)
	assert_int(player.health).is_equal(1000)
	assert_bool(rat.is_shocked()).is_true()
	for i: int in 4:  # past 0.6 s
		rat._physics_process(FRAME)
	assert_bool(rat.is_shocked()).is_false()
	assert_int(player.health).is_less(1000)


# (д) A Shocked ogre stands still too (its charge clock waits).
func test_shocked_ogre_stands() -> void:
	var player: Player = _player(O)
	var ogre: Enemy = _enemy(OGRE_SCENE, "ogre", O + Vector2(300.0, 0.0), player)
	ogre.apply_shocked(0.6)
	var start: Vector2 = ogre.global_position
	for i: int in 30:
		ogre._physics_process(FRAME)
	assert_vector(ogre.global_position).is_equal(start)
	for i: int in 30:
		ogre._physics_process(FRAME)
	assert_float(ogre.global_position.x).is_less(start.x)


# (д) A Shocked boss keeps walking but deals no contact damage.
func test_shocked_boss_walks_without_contact_damage() -> void:
	var player: Player = _player(O)
	var boss: BoneWarden = auto_free(BOSS_SCENE.instantiate()) as BoneWarden
	boss.setup("bone_warden", 0.0)
	boss.target = player
	add_child(boss)
	boss.set_physics_process(false)
	boss.global_position = O + Vector2(200.0, 0.0)
	assert_bool(boss.moves_while_shocked).is_true()
	boss.apply_shocked(0.6)
	var start: Vector2 = boss.global_position
	for i: int in 30:
		boss._physics_process(FRAME)
	assert_float(boss.global_position.x).is_less(start.x)
	boss.global_position = O + Vector2(30.0, 0.0)  # now touching
	assert_bool(boss.is_touching(player)).is_true()
	for i: int in 4:
		boss._physics_process(FRAME)
	assert_int(player.health).is_equal(1000)
	boss.global_position = O + Vector2(30.0, 0.0)
	for i: int in 6:  # Shocked is over
		boss._physics_process(FRAME)
	assert_int(player.health).is_less(1000)


# (д) Shocking Grasp makes every enemy it hits Shocked for 0.6 s and draws an arc to each.
func test_shocking_grasp_shocks_and_draws_arcs() -> void:
	var player: Player = _player(O)
	var caster: SpellCaster = player.spell_caster
	assert_bool(caster.learn("shocking_grasp")).is_true()
	var near: Enemy = _enemy(ENEMY_SCENE, "giant_rat", O + Vector2(60.0, 0.0), player)
	var edge: Enemy = _enemy(ENEMY_SCENE, "giant_rat", O + Vector2(0.0, 115.0), player)
	var far: Enemy = _enemy(ENEMY_SCENE, "giant_rat", O + Vector2(-200.0, 0.0), player)
	for rat: Enemy in [near, edge, far]:
		rat.max_health = 1000.0
		rat.health = 1000.0
	var hits: Array[Dictionary] = caster.pulse("shocking_grasp")
	assert_int(hits.size()).is_equal(2)
	for rat: Enemy in [near, edge]:
		assert_bool(rat.is_shocked()).is_true()
		assert_float(rat.shock_time_left()).is_equal_approx(0.6, 0.0001)
	assert_bool(far.is_shocked()).is_false()
	var arcs: Array[Node] = caster.get_children().filter(func(n: Node) -> bool: return n is LightningArc)
	assert_int(arcs.size()).is_equal(1)
	assert_int((arcs[0] as LightningArc).arc_count()).is_equal(2)


# (е) The new numbers come from data/spells.csv and the hero scene.
func test_new_numbers_from_data() -> void:
	var shock: Dictionary = Data.spells["shocking_grasp"]
	assert_str(shock["cooldown_s"]).is_equal("1.2")
	assert_str(shock["radius_px"]).is_equal("110")
	assert_float(float(shock["params"]["shocked_s"])).is_equal_approx(0.6, 0.0001)
	var missile: Dictionary = Data.spells["magic_missile"]
	assert_str(missile["cooldown_s"]).is_equal("2.0")
	assert_int(int(missile["params"]["projectile_speed"])).is_equal(550)
	assert_int(int(Data.spells["fire_bolt"]["params"]["projectile_speed"])).is_equal(750)
	var player: Player = _player(O)
	var caster: SpellCaster = player.spell_caster
	caster.world = auto_free(Node2D.new()) as Node2D
	add_child(caster.world)
	assert_float(caster.cooldown_for("shocking_grasp")).is_equal_approx(1.2, 0.0001)
	assert_float(caster.radius_for("shocking_grasp")).is_equal(110.0)
	assert_float(caster.cooldown_for("magic_missile")).is_equal_approx(2.0, 0.0001)
	assert_float(player.move_speed).is_equal(240.0)
	var rat: Enemy = _enemy(ENEMY_SCENE, "giant_rat", O + Vector2(300.0, 0.0), player)
	var bolt: Projectile = caster.cast("fire_bolt", rat)[0]
	assert_float(bolt.speed).is_equal(750.0)
	var darts: Array[Projectile] = caster.cast("magic_missile", rat)
	for dart: Projectile in darts:
		assert_float(dart.speed).is_equal(550.0)
