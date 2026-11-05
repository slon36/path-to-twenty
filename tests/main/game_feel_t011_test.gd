extends GdUnitTestSuite
## Game feel (T-011): every key event has its sound and calls it (а); M mutes and unmutes the
## sound (б); a natural 20 sets the time scale to 0.2 and back to 1.0 after 0.4 s of real time (в);
## an ordinary roll leaves the time alone (г); the boss and the totems are not moved by
## Thunderwave (д); the dice mode notice does not touch the elite plaque (е).
## Also: voices are capped per sound, the pitch shift does not change the run's rolls, the white
## hit flash, the death burst and the red hurt flash.
## T-012: hits are silent (no hit / crit sounds), Misty Step has its sound, the bus starts at −10 dB.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const BOSS_SCENE: PackedScene = preload("res://game/enemies/bone_warden.tscn")
const TOTEM_SCENE: PackedScene = preload("res://game/enemies/bone_totem.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
## The sounds of T-011 step 1 without the hits (T-012: silent), with the Misty Step one (T-012).
const EVENTS: Array[StringName] = [
	&"enemy_death", &"hero_hurt", &"gem_pickup", &"level_up", &"cast_roll", &"teleport",
	&"natural_20", &"thunderwave", &"fireball", &"dm_roll", &"ogre_spawn", &"boss_spawn",
	&"victory", &"hero_death",
	&"lightning_bolt", &"item_crumble",  # T-016: the wand
	&"burning_hands",  # T-018
	&"chromatic_orb", &"ice_knife", &"grease", &"ice_storm", &"vitriolic_sphere",  # T-019
]
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(7000.0, 7000.0)


func before_test() -> void:
	Sound.reset_counts()
	Sound.set_muted(false)


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	Sound.set_muted(false)
	Sound.reset_counts()
	ManualCaster.dice_mode = ManualCaster.DiceMode.UP_ONLY


func _main(stop_spawner: bool = true) -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	if stop_spawner:
		(main.get_node("Spawner") as Spawner).stop()
	return main


func _real_seconds(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


# (а) Every event of step 1 has a loaded sound on the Sound bus.
func test_every_event_has_a_sound() -> void:
	assert_int(Sound.SOUNDS.size()).is_equal(EVENTS.size())
	for id: StringName in EVENTS:
		assert_bool(Sound.has_sound(id)).override_failure_message("no sound for %s" % id).is_true()
	assert_int(AudioServer.get_bus_index(Sound.BUS)).is_greater(0)
	assert_float(Sound.volume_db()).is_equal_approx(-10.0, 0.001)


# (а) Each event in the game calls its sound.
func test_every_event_calls_its_sound() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var caster: ManualCaster = player.manual_caster
	player.max_health = 1000
	player.reset_health()
	var rat: Enemy = spawner.spawn("giant_rat", true)
	rat.max_health = 100.0
	rat.health = 100.0
	rat.take_damage(1000)
	_expect(&"enemy_death")
	player.take_damage(1)
	_expect(&"hero_hurt")
	var gem: XpGem = main.drop_xp_gem(player.global_position, 1)
	gem.collect()
	_expect(&"gem_pickup")
	# T-019: button 1 (Chromatic Orb by default) needs an enemy to aim at.
	var target: Enemy = spawner.spawn("giant_rat", true)
	target.max_health = 100000.0
	target.health = 100000.0
	target.global_position = player.global_position + Vector2(80.0, 0.0)
	caster.try_cast(0)
	_expect(&"cast_roll")
	caster.misty_step()
	_expect(&"teleport")
	caster.thunderwave(10, ManualCaster.DiceMode.UP_ONLY, player.global_position)
	_expect(&"thunderwave")
	caster.fireball(10, ManualCaster.DiceMode.UP_ONLY, player.global_position + Vector2(300.0, 0.0))
	_expect(&"fireball")
	# T-019: the new spells of buttons 1 and 3.
	caster.orb_hit(10, ManualCaster.DiceMode.UP_ONLY, target, true)
	_expect(&"chromatic_orb")
	caster.ice_knife(10, ManualCaster.DiceMode.UP_ONLY, target)
	_expect(&"ice_knife")
	caster.grease(target.global_position)
	_expect(&"grease")
	caster.ice_storm(10, ManualCaster.DiceMode.UP_ONLY, target.global_position)
	_expect(&"ice_storm")
	caster.vitriolic_sphere(10, ManualCaster.DiceMode.UP_ONLY, target.global_position)
	_expect(&"vitriolic_sphere")
	caster.natural_20.emit()
	main.end_slow_motion()
	_expect(&"natural_20")
	(main.get_node("DmRoll") as DmRoll).roll()
	_expect(&"dm_roll")
	spawner.spawn("ogre", true)
	_expect(&"ogre_spawn")
	spawner.spawn("bone_warden", true)
	_expect(&"boss_spawn")
	player.add_xp(10000)
	_expect(&"level_up")
	main.win()
	_expect(&"victory")


func test_hero_death_calls_its_sound() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	player.take_damage(1000)
	_expect(&"hero_death")
	assert_int(Sound.request_count(&"hero_hurt")).is_equal(0)  # death has its own sound


func _expect(id: StringName) -> void:
	assert_int(Sound.request_count(id)).override_failure_message("%s was not played" % id).is_greater(0)


func test_fireball_plays_at_most_2_at_once() -> void:
	for i: int in 5:
		Sound.play(&"fireball")
	assert_int(Sound.request_count(&"fireball")).is_equal(5)
	assert_int(Sound.voices_playing(&"fireball")).is_equal(2)


func test_pitch_shift_does_not_change_rolls() -> void:
	Dice.set_seed(77)
	var plain: Array[int] = [Dice.d20(), Dice.d20(), Dice.d20()]
	Dice.set_seed(77)
	var with_sounds: Array[int] = []
	for i: int in 3:
		Sound.play(&"enemy_death")
		with_sounds.append(Dice.d20())
	assert_array(with_sounds).is_equal(plain)


# (б) M mutes the Sound bus and unmutes it again.
func test_m_toggles_sound() -> void:
	var events: Array[InputEvent] = InputMap.action_get_events(&"toggle_sound")
	assert_int(events.size()).is_equal(1)
	assert_int((events[0] as InputEventKey).physical_keycode).is_equal(KEY_M)
	var press: InputEventKey = InputEventKey.new()
	press.physical_keycode = KEY_M
	press.pressed = true
	assert_bool(Sound.is_bus_muted()).is_false()
	Sound._unhandled_input(press)
	assert_bool(Sound.is_bus_muted()).is_true()
	assert_bool(Sound.muted).is_true()
	Sound._unhandled_input(press)
	assert_bool(Sound.is_bus_muted()).is_false()


# (в) Natural 20: time ×0.2 and a grey world, back to 1.0 after 0.4 s of real time.
func test_natural_20_slows_time_for_0_4_real_seconds() -> void:
	var main: Node2D = _main(false)
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var player: Player = main.get_node("Player") as Player
	assert_float(Engine.time_scale).is_equal(1.0)
	var run_time_before: float = spawner.run_time
	player.manual_caster.natural_20.emit()
	assert_float(Engine.time_scale).is_equal_approx(0.2, 0.0001)
	assert_bool(main.is_world_grey()).is_true()
	await _real_seconds(0.3)
	assert_float(Engine.time_scale).is_equal_approx(0.2, 0.0001)
	assert_bool(main.is_world_grey()).is_true()
	# The run timer goes slowly too: 0.3 s of real time is ~0.06 s of the run.
	assert_float(spawner.run_time - run_time_before).is_less(0.15)
	await _real_seconds(0.2)
	assert_float(Engine.time_scale).is_equal(1.0)
	assert_bool(main.is_world_grey()).is_false()
	assert_bool(main.is_slow_motion()).is_false()
	assert_int(Sound.request_count(&"natural_20")).is_equal(1)


# (в) The cast die and the natural 20 effect are on the gold layer, over the grey world.
func test_die_and_natural_20_effect_on_gold_layer() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var gold: Node2D = main.get_node("GoldLayer/GoldEffects") as Node2D
	var grey_layer: CanvasLayer = main.get_node("GreyLayer") as CanvasLayer
	assert_int((main.get_node("GoldLayer") as CanvasLayer).layer).is_greater(grey_layer.layer)
	assert_object(player.manual_caster.die().get_parent()).is_same(gold)
	var before: int = gold.get_child_count()
	# T-019: Fireball instead of Thunderwave (D-041): fill, ring and the outer natural 20 ring.
	player.manual_caster.fireball(20, ManualCaster.DiceMode.UP_ONLY, player.global_position)
	assert_int(gold.get_child_count()).is_equal(before + 3)
	var ring: FadeRing = gold.get_child(before + 1) as FadeRing
	assert_object(ring).is_not_null()
	assert_object(ring.color).is_equal(player.manual_caster.natural_20_effect_color)
	# An ordinary cast draws in the normal effects.
	player.manual_caster.fireball(10, ManualCaster.DiceMode.UP_ONLY, player.global_position)
	assert_int(gold.get_child_count()).is_equal(before + 3)


# (г) An ordinary roll does not change the time scale.
func test_ordinary_roll_keeps_time() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var caster: ManualCaster = player.manual_caster
	var rat: Enemy = (main.get_node("Spawner") as Spawner).spawn("giant_rat", true)  # T-019: a target
	rat.max_health = 100000.0
	rat.health = 100000.0
	rat.set_physics_process(false)
	rat.global_position = player.global_position + Vector2(200.0, 0.0)  # T-020: within the orb's 675 px
	for face: int in [1, 7, 11, 19]:
		assert_int(caster.try_cast(0)).is_equal(ManualCaster.Result.CAST)
		caster._pending["face"] = face
		caster.finish_roll()
		assert_float(Engine.time_scale).is_equal(1.0)
		assert_bool(main.is_slow_motion()).is_false()
		assert_bool(main.is_world_grey()).is_false()
		player.spell_slots.refill_all()
	assert_int(Sound.request_count(&"natural_20")).is_equal(0)


# (д) Thunderwave does not move the boss and the totems; a rat is pushed.
func test_boss_and_totems_not_knocked_back(_do_skip := true, _skip_reason := "D-041") -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.global_position = O
	var boss: BoneWarden = auto_free(BOSS_SCENE.instantiate()) as BoneWarden
	boss.setup("bone_warden", 0.0)
	add_child(boss)
	boss.set_physics_process(false)
	boss.global_position = O + Vector2(60.0, 0.0)
	var totem: BoneTotem = auto_free(TOTEM_SCENE.instantiate()) as BoneTotem
	totem.setup_totem(1000.0)
	add_child(totem)
	totem.global_position = O + Vector2(-60.0, 0.0)
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	rat.setup("giant_rat", 0.0)
	rat.max_health = 1000.0
	rat.health = 1000.0
	add_child(rat)
	rat.set_physics_process(false)
	rat.global_position = O + Vector2(0.0, 50.0)
	assert_bool(boss.immovable).is_true()
	assert_bool(totem.immovable).is_true()
	var hits: Array[Dictionary] = player.manual_caster.thunderwave(10, ManualCaster.DiceMode.UP_ONLY, O)
	assert_int(hits.size()).is_equal(3)
	await _real_seconds(0.3)
	assert_vector(boss.global_position).is_equal(O + Vector2(60.0, 0.0))
	assert_vector(totem.global_position).is_equal(O + Vector2(-60.0, 0.0))
	assert_float(rat.global_position.y).is_greater(O.y + 50.0)


# (е) The dice mode notice has its own label; the elite plaque text stays as it was.
func test_dice_mode_notice_leaves_elite_plaque() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var before: String = hud.elite_text()
	main.toggle_dice_mode()
	assert_bool(hud.is_dice_mode_shown()).is_true()
	assert_bool(hud.is_elite_incoming_shown()).is_false()
	assert_str(hud.elite_text()).is_equal(before)
	assert_str(hud.dice_mode_text()).is_equal(tr("UI_DICE_MODE_CHANGED") % tr("UI_DICE_MODE_BOTH"))


func test_hit_makes_enemy_white_for_0_05_s() -> void:
	var rat: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	rat.setup("giant_rat", 0.0)
	rat.max_health = 100.0
	rat.health = 100.0
	assert_bool(rat.is_hit_flashing()).is_false()
	rat.take_damage(1)
	assert_bool(rat.is_hit_flashing()).is_true()
	assert_object(rat.current_fill()).is_equal(Color.WHITE)
	rat.tick_hit_flash(0.04)
	assert_bool(rat.is_hit_flashing()).is_true()
	rat.tick_hit_flash(0.02)
	assert_bool(rat.is_hit_flashing()).is_false()
	assert_object(rat.current_fill()).is_equal(rat.body_color)


func test_death_makes_a_burst_in_enemy_colour() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var effects: Node2D = main.get_node("Effects") as Node2D
	var ogre: Enemy = spawner.spawn("ogre", true)
	ogre.take_damage(100000)
	await get_tree().process_frame
	var bursts: Array[Node] = effects.get_children().filter(func(n: Node) -> bool: return n is DeathBurst)
	assert_int(bursts.size()).is_equal(1)
	var burst: DeathBurst = bursts[0] as DeathBurst
	assert_bool(burst.one_shot).is_true()
	var ramp: GradientTexture1D = (burst.process_material as ParticleProcessMaterial).color_ramp as GradientTexture1D
	assert_object(Color(ramp.gradient.get_color(0), 1.0)).is_equal(Color(Enemy.OGRE_COLOR, 1.0))


func test_hurt_hero_red_for_0_1_s_and_red_edges() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.max_health = 100
	player.reset_health()
	player.take_damage(1)
	assert_bool(player.is_hurt_flashing()).is_true()
	assert_bool(hud.is_hurt_edges_shown()).is_true()
	assert_float(hud.hurt_edges_intensity()).is_greater(0.0)
	player.tick_hurt_flash(0.11)
	assert_bool(player.is_hurt_flashing()).is_false()
	hud.advance(1.0)
	assert_bool(hud.is_hurt_edges_shown()).is_false()
