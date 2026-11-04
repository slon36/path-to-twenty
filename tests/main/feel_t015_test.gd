extends GdUnitTestSuite
## Feel pass before the friends' test (T-015): the state changes before its effect (а); one big
## effect at a time, the more important level wins (б); the shake obeys F6 (в); damage numbers
## are capped and keep off the hero (г); a natural 20 blocks other big effects for its slow
## motion (д); a hit on the hero shakes the camera only from 3 damage up (е).
## Also: the shake limiter, the natural 20 shake is the strongest, then Fireball; the Fireball
## circle stays whole for 0.3 s; the dying enemy sinks; crystal sparkle and level ring; enemy
## warnings above the hero's effects; the hero's effects are more transparent.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(9000.0, -9000.0)


func before_test() -> void:
	FeelDirector.shake_enabled = true
	TranslationServer.set_locale("en")


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	FeelDirector.shake_enabled = true


func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	(main.get_node("Spawner") as Spawner).stop()
	var player: Player = main.get_node("Player") as Player
	player.max_health = 1000
	player.reset_health()
	return main


func _camera(main: Node2D) -> ShakeCamera:
	return main.get_node("Player/Camera") as ShakeCamera


## Moves the effect clock and the camera together.
func _tick(main: Node2D, seconds: float) -> void:
	(main.feel as FeelDirector).advance(seconds)
	_camera(main).advance(seconds)


func _rat(main: Node2D, at: Vector2, health: float = 100.0) -> Enemy:
	var rat: Enemy = (main.get_node("Spawner") as Spawner).spawn("giant_rat", true)
	rat.max_health = health
	rat.health = health
	rat.global_position = at
	rat.active = false
	return rat


# (а) The state changes first, the effect after: the enemy has lost its health when «damaged»
# (number, flash) fires; the hero has lost health when «hurt» (red edges, shake) fires; Fireball
# enemies are hit before «exploded» (shake, sound).
func test_damage_applied_before_effect() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var rat: Enemy = _rat(main, O)
	var seen: Array[float] = []
	rat.damaged.connect(func(enemy: Enemy, _a: int, _c: bool, _s: Enemy.HitStyle) -> void: seen.append(enemy.health))
	rat.take_damage(7)
	assert_array(seen).is_equal([93.0])
	var hero_seen: Array[int] = []
	player.hurt.connect(func(_amount: int) -> void: hero_seen.append(player.health))
	player.take_damage(5)
	assert_array(hero_seen).is_equal([995])
	var target: Enemy = _rat(main, O + Vector2(0.0, 400.0), 1000.0)
	var at_blast: Array[float] = []
	player.manual_caster.exploded.connect(func(_c: Vector2, _r: float, _n: bool) -> void: at_blast.append(target.health))
	player.manual_caster.fireball(10, ManualCaster.DiceMode.UP_ONLY, target.global_position)
	assert_int(at_blast.size()).is_equal(1)
	assert_float(at_blast[0]).is_less(1000.0)


# (б) One big effect at a time: a running Fireball shake (level 3) is not cut by a hurt shake
# (level 1); after it ends the hurt shake starts, and a level 3 shake replaces it.
func test_one_big_effect_more_important_wins() -> void:
	var main: Node2D = _main()
	var feel: FeelDirector = main.feel
	assert_bool(feel.request_shake(FeelDirector.Level.MAJOR, 30.0, 0.5)).is_true()
	assert_int(feel.big_effect_level()).is_equal(FeelDirector.Level.MAJOR)
	assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 40.0, 0.5)).is_false()
	assert_int(feel.big_effect_level()).is_equal(FeelDirector.Level.MAJOR)
	_tick(main, 0.6)
	assert_bool(feel.is_big_effect_running()).is_false()
	assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 4.0, 0.15)).is_true()
	assert_int(feel.big_effect_level()).is_equal(FeelDirector.Level.MINOR)
	assert_bool(feel.request_shake(FeelDirector.Level.MAJOR, 30.0, 0.5)).is_true()
	assert_int(feel.big_effect_level()).is_equal(FeelDirector.Level.MAJOR)
	assert_float(_camera(main).current_power()).is_equal_approx(30.0, 0.01)


# (в) F6 switches the shake off and on; off — no shake at all, the notice says so. The system's
# «reduce motion» switches it off too.
func test_shake_obeys_f6() -> void:
	var events: Array[InputEvent] = InputMap.action_get_events(&"toggle_shake")
	assert_int(events.size()).is_equal(1)
	assert_int((events[0] as InputEventKey).physical_keycode).is_equal(KEY_F6)
	var main: Node2D = _main()
	var feel: FeelDirector = main.feel
	var hud: Hud = main.get_node("Hud") as Hud
	assert_bool(feel.request_shake(FeelDirector.Level.MAJOR, 30.0, 0.5)).is_true()
	assert_bool(main.toggle_shake()).is_false()
	assert_bool(_camera(main).is_shaking()).is_false()  # a running shake stops too
	assert_bool(hud.is_dice_mode_shown()).is_true()
	assert_str(hud.notice_text()).is_equal("Screen shake: off")
	main.get_node("Player").manual_caster.exploded.emit(O, 150.0, false)
	main.end_slow_motion()
	(main.get_node("Player") as Player).take_damage(5)
	assert_bool(_camera(main).is_shaking()).is_false()
	assert_bool(main.toggle_shake()).is_true()
	assert_str(hud.notice_text()).is_equal("Screen shake: on")
	feel.reduce_motion = true
	assert_bool(feel.request_shake(FeelDirector.Level.MAJOR, 30.0, 0.5)).is_false()
	feel.reduce_motion = false
	assert_bool(feel.request_shake(FeelDirector.Level.MAJOR, 30.0, 0.5)).is_true()


# (г) At most max_damage_numbers (30) numbers count at once: older ones hurry out; a number never
# sits on the hero; numbers at one point spread a little.
func test_damage_numbers_capped_and_off_the_hero() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var numbers: Array[DamageNumber] = []
	for i: int in 50:
		numbers.append(main.show_damage_number(O, i + 1, false))
	assert_int(main.damage_numbers_shown()).is_less_equal(30)
	assert_bool(numbers[0].is_hurried()).is_true()
	assert_bool(numbers[49].is_hurried()).is_false()
	numbers[0].advance(0.11)
	assert_bool(numbers[0].is_queued_for_deletion()).is_true()
	var spots: Dictionary[Vector2, bool] = {}
	for number: DamageNumber in numbers.slice(20):
		spots[number.position] = true
	assert_int(spots.size()).is_greater(20)  # not all on one spot
	for i: int in 10:
		var on_hero: DamageNumber = main.show_damage_number(player.global_position + Vector2(0.0, 20.0), 3, false)
		assert_float(on_hero.position.distance_to(player.global_position)) \
			.is_greater_equal(player.radius + main.damage_number_hero_gap - 0.01)


# (д) A natural 20 blocks every other big effect for its slow motion; its own shake comes after
# and is the strongest of all, then Fireball, then the hurt shake.
func test_natural_20_blocks_big_effects() -> void:
	var main: Node2D = _main()
	var feel: FeelDirector = main.feel
	var player: Player = main.get_node("Player") as Player
	assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 4.0, 0.5)).is_true()
	player.manual_caster.natural_20.emit()
	assert_bool(main.is_slow_motion()).is_true()
	assert_bool(_camera(main).is_shaking()).is_false()  # the running shake stops
	assert_int(feel.big_effect_level()).is_equal(FeelDirector.Level.MAJOR)
	player.manual_caster.exploded.emit(O, 150.0, false)
	player.take_damage(5)
	assert_bool(feel.request_shake(FeelDirector.Level.MAJOR, 99.0, 0.5)).is_false()
	assert_bool(_camera(main).is_shaking()).is_false()
	main.end_slow_motion()
	assert_bool(_camera(main).is_shaking()).is_true()
	assert_float(_camera(main).current_power()).is_equal_approx(main.natural_20_shake_strength, 0.01)
	assert_float(main.natural_20_shake_strength).is_greater(main.fireball_shake_strength)
	assert_float(main.fireball_shake_strength).is_greater(main.hurt_shake_strength)


# (е) A hit on the hero shakes the camera only from hurt_shake_min_damage (3) up; red edges always.
func test_hurt_shake_only_from_3_damage() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var hud: Hud = main.get_node("Hud") as Hud
	player.take_damage(2)
	assert_bool(hud.is_hurt_edges_shown()).is_true()
	assert_bool(player.is_hurt_flashing()).is_true()
	assert_bool(_camera(main).is_shaking()).is_false()
	player.take_damage(3)
	assert_bool(_camera(main).is_shaking()).is_true()
	assert_float(_camera(main).current_power()).is_equal_approx(4.0, 0.01)


# Step 4: more than 3 shakes asked within 1 s — only one at least as strong as the strongest starts.
func test_shake_limiter() -> void:
	var main: Node2D = _main()
	var feel: FeelDirector = main.feel
	for i: int in 3:
		assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 4.0 + i, 0.1)).is_true()
		_tick(main, 0.15)
	assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 4.0, 0.1)).is_false()
	assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 6.0, 0.1)).is_true()
	_tick(main, 1.1)
	assert_bool(feel.request_shake(FeelDirector.Level.MINOR, 4.0, 0.1)).is_true()


# Step 1и: the whole Fireball circle is visible (full size, full opacity) for 0.3 s.
func test_fireball_circle_whole_for_0_3_s() -> void:
	var main: Node2D = _main()
	var caster: ManualCaster = (main.get_node("Player") as Player).manual_caster
	var effects: Node2D = main.get_node("Effects") as Node2D
	caster.fireball(10, ManualCaster.DiceMode.UP_ONLY, O)
	var rings: Array[Node] = effects.get_children().filter(func(n: Node) -> bool: return n is FadeRing and (n as FadeRing).filled)
	assert_int(rings.size()).is_equal(1)
	var ring: FadeRing = rings[0] as FadeRing
	ring.advance(caster.blast_grow_seconds + 0.001)
	assert_bool(ring.is_whole()).is_true()
	ring.advance(caster.blast_whole_seconds - 0.01)
	assert_bool(ring.is_whole()).is_true()
	ring.advance(0.05)
	assert_bool(ring.is_whole()).is_false()


# Step 1в: a dead enemy sinks (scale 1 → 0.6, fading) and its particles live at most 0.3 s.
func test_enemy_sinks_on_death() -> void:
	var main: Node2D = _main()
	var rat: Enemy = _rat(main, O, 1.0)
	var sink: EnemySink = main.spawn_enemy_sink(rat)
	var burst: DeathBurst = main.spawn_death_burst(O, rat.burst_color(), rat.radius)
	assert_float(burst.lifetime).is_less_equal(0.3)
	assert_float(sink.radius).is_equal(rat.radius)
	sink.advance(sink.duration * 0.5)
	assert_float(sink.scale.x).is_between(0.6, 1.0)
	assert_float(sink.modulate.a).is_less(1.0)
	sink.advance(sink.duration)
	assert_float(sink.scale.x).is_equal_approx(0.6, 0.001)
	assert_bool(sink.is_queued_for_deletion()).is_true()
	await get_tree().process_frame
	auto_free(burst)


# Step 1д, 1к: a crystal sparkles when picked up; a new level shows a ring that plays on pause.
func test_crystal_sparkle_and_level_ring() -> void:
	var main: Node2D = _main()
	var player: Player = main.get_node("Player") as Player
	var effects: Node2D = main.get_node("Effects") as Node2D
	var gem: XpGem = main.drop_xp_gem(player.global_position, 1)
	for i: int in 10:  # the crystal lies on the hero: it is picked up on its first physics frame
		await get_tree().physics_frame
		if not is_instance_valid(gem):
			break
	assert_bool(is_instance_valid(gem)).is_false()
	await get_tree().process_frame
	var sparkles: Array[Node] = effects.get_children().filter(func(n: Node) -> bool:
		return n is FadeRing and (n as FadeRing).color == main.gem_sparkle_color)
	assert_int(sparkles.size()).is_equal(1)
	player.add_xp(10)  # level 2: cards, the game paused
	await get_tree().process_frame
	var rings: Array[Node] = effects.get_children().filter(func(n: Node) -> bool:
		return n is FadeRing and (n as FadeRing).color == main.level_ring_color)
	assert_int(rings.size()).is_equal(1)
	assert_int(rings[0].process_mode).is_equal(Node.PROCESS_MODE_ALWAYS)


# Step 1л, 2: enemy warnings have a fill, a red edge and a dark contour, and draw above the hero's
# spell effects; the hero's rings are more transparent than the warning edge.
func test_warnings_above_hero_effects() -> void:
	var main: Node2D = _main()
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var player: Player = main.get_node("Player") as Player
	var ogre: Ogre = spawner.spawn("ogre", true) as Ogre
	ogre.global_position = player.global_position + Vector2(400.0, 0.0)
	ogre.start_warning()
	var lane: ThreatWarning = ogre.warning()
	assert_bool(lane.visible).is_true()
	assert_int(lane.kind).is_equal(ThreatWarning.Kind.LANE)
	assert_float(lane.half_width).is_equal(ogre.radius)
	assert_float(lane.fill_color.a).is_between(0.1, 0.5)
	assert_float(lane.contour_color.v).is_less(0.2)
	ogre.start_charge()
	assert_bool(lane.visible).is_false()
	var boss: BoneWarden = spawner.spawn("bone_warden", true) as BoneWarden
	boss.start_slam_warning()
	assert_bool(boss.warning().visible).is_true()
	assert_float(boss.warning().radius).is_equal(boss.slam_radius)
	boss.slam()
	assert_bool(boss.warning().visible).is_false()
	assert_int(ThreatWarning.Z).is_greater(6)  # FadeRing, LightningArc 5; FireballShot 6
	var caster: ManualCaster = player.manual_caster
	caster.fireball(10, ManualCaster.DiceMode.UP_ONLY, O)  # T-019: Thunderwave is off (D-041)
	var waves: Array[Node] = (main.get_node("Effects") as Node2D).get_children().filter(func(n: Node) -> bool: return n is FadeRing)
	assert_int(waves.size()).is_greater(0)
	assert_float((waves[0] as FadeRing).color.a).is_less(lane.edge_color.a)


# The ogre lane ends with a half-circle that bulges forward (along the charge), not inward.
func test_lane_end_bulges_forward() -> void:
	for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2(1.0, 1.0).normalized()]:
		var side: Vector2 = direction.orthogonal() * 10.0
		var points: PackedVector2Array = ThreatWarning.lane_outline(Vector2.ZERO, direction * 100.0, side)
		var tip: Vector2 = points[1 + 5]  # middle of the end half-circle
		assert_float(tip.dot(direction)).is_equal_approx(110.0, 0.01)


# The cap list survives numbers that were freed (they fade out by themselves): no script errors.
func test_damage_number_list_skips_freed_numbers() -> void:
	var main: Node2D = _main()
	var first: DamageNumber = main.show_damage_number(O, 1, false)
	main.show_damage_number(O, 2, false)
	first.advance(1.0)
	await get_tree().process_frame
	assert_bool(is_instance_valid(first)).is_false()
	assert_int(main.damage_numbers_shown()).is_equal(1)
	main.show_damage_number(O, 3, false)
	assert_int(main.damage_numbers_shown()).is_equal(2)
