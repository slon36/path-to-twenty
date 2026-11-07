extends GdUnitTestSuite
## Spellbook part 2 (T-019, D-041, prototype.md §4b): three options of button 1 (Chromatic Orb,
## Ice Knife, Grease) and four of button 3 (Fireball, Lightning Bolt, Ice Storm, Vitriolic Sphere).
## The orb leaps on a double of its 3d8 (34.4%), once, never to the same target; the Ice Knife burst
## is 56 px; Grease makes enemies Prone (speed ×0.5) and does not burn; each button 3 option — its
## damage and area; the second hit of the Sphere only on a failed save; «?» before the choice; the
## element icons; bot flags and thresholds; both languages.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
const MAIN_SCRIPT: GDScript = preload("res://game/main/main.gd")
const UP: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(-11000.0, 9000.0)
const RAT_RADIUS: float = 12.0


func after_test() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	TranslationServer.set_locale("en")
	ManualCaster.dice_mode = ManualCaster.DiceMode.UP_ONLY


## The main scene as the game starts it: the start choice stays open.
func _main() -> Node2D:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Spawner") as Spawner).stop()
	return main


## A hero outside the main scene on `level` that stands still and casts nothing by itself.
func _player(level: int = 1, subclass: String = "") -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	player.items.set_physics_process(false)
	player.global_position = O
	if level > 1:
		player.experience.add(player.experience.thresholds[level - 2])
	assert_int(player.level).is_equal(level)
	if not subclass.is_empty():
		player.choose_subclass(subclass)
	return player


## A rat (radius 12) that stands still; save_bonus −100 always fails, +100 always saves.
func _enemy(at: Vector2, save_bonus: int = -100, health: float = 100000.0) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	enemy.setup("giant_rat", 0.0)
	enemy.max_health = health
	enemy.health = health
	enemy.save_bonus = save_bonus
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


func _lost(enemy: Enemy) -> float:
	return enemy.max_health - enemy.health


## A Dice seed whose next three d8 have (or have not) a double.
func _seed_with_double(want: bool) -> int:
	for value: int in 10000:
		Dice.set_seed(value)
		var faces: PackedInt32Array = [Dice.roll(1, 8), Dice.roll(1, 8), Dice.roll(1, 8)]
		if ManualCaster.has_double(faces) == want:
			return value
	return -1


func _press(action: StringName) -> InputEventAction:
	var press: InputEventAction = InputEventAction.new()
	press.action = action
	press.pressed = true
	return press


# --- Options and the choice screens -----------------------------------------------------------

func test_options_of_buttons_1_and_3() -> void:
	assert_array(Array(ManualCaster.options(0))).is_equal(["chromatic_orb", "ice_knife", "grease"])
	assert_array(Array(ManualCaster.options(1))).is_equal(["misty_step", "web", "hold_person"])  # T-021
	assert_array(Array(ManualCaster.options(2))).is_equal(
		["fireball", "lightning_bolt", "ice_storm", "vitriolic_sphere"])
	for id: String in ["thunderwave", "burning_hands"]:
		assert_bool(ManualCaster.options(0).has(id)).is_false()
		assert_str(Data.spells[id]["status"]).is_equal("выключено (D-041)")
	for id: String in ["chromatic_orb", "ice_knife", "grease"]:
		assert_str(Data.spells[id]["circle"]).is_equal("1")
	for id: String in ["ice_storm", "vitriolic_sphere"]:
		assert_str(Data.spells[id]["circle"]).is_equal("3")


# Level 1: three cards, key 3 takes Grease; level 5: four cards, key 4 takes Vitriolic Sphere.
func test_three_cards_on_level_1_four_on_level_5() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var player: Player = main.get_node("Player") as Player
	assert_int(hud.spell_choice_panel.card_count()).is_equal(3)
	hud.spell_choice_panel._unhandled_input(_press(&"cast_3"))
	assert_str(player.manual_caster.spell_of(0)).is_equal("grease")
	player.add_xp(player.experience.thresholds[3])  # levels 2, 3, 4, 5
	hud.level_up_panel.choose(0)
	hud.subclass_panel.choose(0)
	assert_int(hud.spell_choice_panel.card_count()).is_equal(3)  # T-021: button 2 on level 3
	hud.spell_choice_panel.choose(0)
	hud.level_up_panel.choose(0)
	hud.level_up_panel.choose(0)
	assert_bool(hud.spell_choice_panel.is_open()).is_true()
	assert_int(hud.spell_choice_panel.card_count()).is_equal(4)
	hud.spell_choice_panel._unhandled_input(_press(&"use_item"))  # key 4
	assert_str(player.manual_caster.spell_of(2)).is_equal("vitriolic_sphere")
	assert_bool(player.spell_caster.knows_manual("vitriolic_sphere")).is_true()
	assert_bool(player.spell_caster.knows_manual("fireball")).is_false()
	hud.level_up_panel.choose(0)


# Buttons 1 and 3 show «?» until their choice; T-021: button 2 too (a choice on level 3).
func test_question_mark_before_choice() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	var bar: CastBar = hud.cast_bar
	bar.refresh()
	assert_str(bar.name_shown(0)).is_equal("1 · ?")
	assert_str(bar.name_shown(1)).is_equal("2 · ?")
	assert_str(bar.name_shown(2)).is_equal("3 · ?")
	TranslationServer.set_locale("ru")
	bar.refresh()
	assert_str(bar.name_shown(0)).is_equal("1 · ?")
	hud.spell_choice_panel.choose(1)
	bar.refresh()
	assert_str(bar.name_shown(0)).is_equal("1 · Ледяной кинжал")
	assert_str(bar.name_shown(2)).is_equal("3 · ?")


# The Chromatic Orb card has 4 element icons, fire by default; ← / → and a click change it,
# the chosen element goes to the hero's orb.
func test_orb_card_element_icons() -> void:
	var main: Node2D = _main()
	var panel: SpellChoicePanel = (main.get_node("Hud") as Hud).spell_choice_panel
	var player: Player = main.get_node("Player") as Player
	assert_array(Array(panel.element_icons())).is_equal(["fire", "cold", "lightning", "acid"])
	assert_str(panel.element()).is_equal("fire")
	panel._unhandled_input(_press(&"move_right"))
	assert_str(panel.element()).is_equal("cold")
	panel._unhandled_input(_press(&"move_left"))
	panel._unhandled_input(_press(&"move_left"))
	assert_str(panel.element()).is_equal("acid")
	assert_bool(panel.set_element("poison")).is_false()
	assert_bool(panel.set_element("lightning")).is_true()
	assert_bool(panel.is_open()).is_true()  # picking an element does not choose the card
	panel.choose(0)
	assert_str(player.manual_caster.spell_of(0)).is_equal("chromatic_orb")
	assert_str(player.manual_caster.orb_element).is_equal("lightning")


# --- Chromatic Orb ----------------------------------------------------------------------------

func test_orb_data_from_srd() -> void:
	var row: Dictionary = Data.spells["chromatic_orb"]
	assert_str(row["damage_dice"]).is_equal("3d8")
	assert_int(int(row["params"]["leap_px"])).is_equal(225)
	assert_float(float(row["params"]["dice_show_s"])).is_equal(0.6)
	assert_array(Array(ManualCaster.ORB_ELEMENTS)).is_equal(["fire", "cold", "lightning", "acid"])


# A double on 3d8: 1 − 8·7·6 / 8³ = 34.4% (tools/key_choice.py); rolled faces agree.
func test_orb_leap_chance_is_double_on_3d8() -> void:
	assert_float(ManualCaster.double_chance(3, 8)).is_equal_approx(0.34375, 0.00001)
	assert_bool(ManualCaster.has_double(PackedInt32Array([3, 5, 3]))).is_true()
	assert_bool(ManualCaster.has_double(PackedInt32Array([1, 2, 8]))).is_false()
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var target: Enemy = _enemy(O + Vector2(100.0, 0.0))
	Dice.set_seed(19)
	var doubles: int = 0
	var runs: int = 3000
	for i: int in runs:
		var hit: Dictionary = caster.orb_hit(10, UP, target, true)
		var faces: PackedInt32Array = hit["faces"]
		assert_int(faces.size()).is_equal(3)
		var total: int = 0
		for face: int in faces:
			total += face
		assert_int(hit["amount"]).is_equal(total)  # 3d8, no save, face 10 — ×1
		if ManualCaster.has_double(faces):
			doubles += 1
	assert_float(float(doubles) / runs).is_between(0.31, 0.38)


# A double: the orb leaps to the nearest other enemy within 225 px, once, with a new roll.
func test_orb_leaps_once_not_to_the_same_target() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var first: Enemy = _enemy(O + Vector2(100.0, 0.0))
	var second: Enemy = _enemy(O + Vector2(250.0, 0.0))
	var far: Enemy = _enemy(O + Vector2(100.0, 400.0))
	var leaps: Array[Enemy] = []
	caster.orb_leaped.connect(func(_from: Vector2, to: Enemy) -> void: leaps.append(to))
	Dice.set_seed(_seed_with_double(true))
	var hit: Dictionary = caster.orb_hit(10, UP, first)
	assert_bool(ManualCaster.has_double(hit["faces"])).is_true()
	assert_object(hit["leap_target"]).is_same(second)
	assert_array(leaps).is_equal([second])
	assert_int(caster.motes_in_flight()).is_equal(1)
	var first_lost: float = _lost(first)
	# The leaped orb lands on the second enemy; even with another double it does not leap again.
	Dice.set_seed(_seed_with_double(true))
	caster.advance(0.5)
	assert_float(_lost(second)).is_greater(0.0)
	assert_float(_lost(first)).is_equal(first_lost)
	assert_float(_lost(far)).is_equal(0.0)
	assert_int(caster.motes_in_flight()).is_equal(0)
	assert_array(leaps).is_equal([second])
	# No double — no leap.
	Dice.set_seed(_seed_with_double(false))
	assert_object(caster.orb_hit(10, UP, first)["leap_target"]).is_null()
	# Nobody else within 225 px by edge — no leap, never back to the target itself.
	assert_object(caster.orb_leap_target(first, first.global_position)).is_same(second)
	second.global_position = O + Vector2(100.0 + 225.0 + RAT_RADIUS + 1.0, 0.0)
	assert_object(caster.orb_leap_target(first, first.global_position)).is_null()


# The cast: die, then the mote flies to the nearest enemy and hits it; the dice show over it.
func test_orb_cast_flies_and_shows_dice() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var effects: Node2D = auto_free(Node2D.new()) as Node2D
	add_child(effects)
	caster.effects = effects
	var target: Enemy = _enemy(O + Vector2(200.0, 0.0))
	assert_int(caster.try_cast(0)).is_equal(ManualCaster.Result.CAST)
	caster._pending["face"] = 10
	caster.finish_roll()
	assert_int(caster.motes_in_flight()).is_equal(1)
	assert_float(_lost(target)).is_equal(0.0)
	for i: int in 30:
		caster.advance(1.0 / 60.0)
	assert_float(_lost(target)).is_between(3.0, 24.0)
	var dice: Array[Node] = effects.get_children().filter(func(n: Node) -> bool: return n is OrbDice)
	assert_int(dice.size()).is_equal(1)
	assert_int((dice[0] as OrbDice).faces.size()).is_equal(3)
	assert_float((dice[0] as OrbDice).duration).is_equal(0.6)
	caster.effects = null


# No enemy: no cast, no slot spent (all button 1 options need an enemy).
func test_button_1_needs_an_enemy() -> void:
	for id: String in ManualCaster.options(0):
		var player: Player = _player()
		player.manual_caster.choose_spell(0, id)
		assert_int(player.manual_caster.try_cast(0)).override_failure_message(id).is_equal(ManualCaster.Result.NO_TARGET)
		assert_int(player.spell_slots.current(1)).is_equal(2)


# Ruin +2 only when the orb is fire or lightning; a crit doubles its dice (6 d8).
func test_orb_element_ruin_and_crit() -> void:
	var player: Player = _player(3, "ruin")
	var caster: ManualCaster = player.manual_caster
	for pair: Array in [["fire", 2], ["lightning", 2], ["cold", 0], ["acid", 0]]:
		assert_bool(caster.set_orb_element(pair[0])).is_true()
		assert_int(caster.orb_damage().flat).override_failure_message(pair[0]).is_equal(pair[1])
	assert_bool(caster.set_orb_element("thunder")).is_false()
	var target: Enemy = _enemy(O + Vector2(100.0, 0.0))
	var crit: Dictionary = caster.orb_hit(20, UP, target, true)
	assert_int((crit["faces"] as PackedInt32Array).size()).is_equal(6)


# --- Ice Knife --------------------------------------------------------------------------------

func test_ice_knife_data() -> void:
	var row: Dictionary = Data.spells["ice_knife"]
	assert_str(row["damage_dice"]).is_equal("1d10")
	assert_float(float(row["radius_px"])).is_equal(56.0)  # 7.5 ft (D-041)
	assert_str(row["params"]["burst_dice"]).is_equal("2d6")
	assert_str(row["params"]["burst_type"]).is_equal("cold")
	assert_str(row["save"]).is_equal("DEX")


# 1d10 on the target, then 2d6 cold within 56 px — the target and its neighbours, not beyond.
func test_ice_knife_burst_56_px() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var center: Vector2 = O + Vector2(200.0, 0.0)
	var target: Enemy = _enemy(center)
	var near: Enemy = _enemy(center + Vector2(56.0 + RAT_RADIUS - 1.0, 0.0))
	var far: Enemy = _enemy(center + Vector2(0.0, 56.0 + RAT_RADIUS + 1.0))
	var saver: Enemy = _enemy(center + Vector2(-30.0, 0.0), 100)
	var result: Dictionary = caster.ice_knife(10, UP, target)
	assert_int(result["hit"]).is_between(1, 10)
	var burst: Array = result["burst"]
	var hit_enemies: Array = burst.map(func(hit: Dictionary) -> Enemy: return hit["enemy"])
	assert_array(hit_enemies).contains_exactly_in_any_order([target, near, saver])
	var full: int = burst[hit_enemies.find(near)]["amount"]
	assert_int(full).is_between(2, 12)
	assert_int(burst[hit_enemies.find(saver)]["amount"]).is_equal(floori(full / 2.0))
	assert_float(_lost(target)).is_equal(float(result["hit"] + full))
	assert_float(_lost(far)).is_equal(0.0)


# --- Grease -----------------------------------------------------------------------------------

func test_grease_data() -> void:
	var row: Dictionary = Data.spells["grease"]
	assert_float(ManualCaster.grease_size()).is_equal(150.0)
	assert_str(row["save"]).is_equal("DEX")
	assert_float(float(row["params"]["duration_s"])).is_equal(10.0)
	assert_float(float(row["params"]["prone_s"])).is_equal(2.0)
	assert_float(float(row["params"]["prone_speed"])).is_equal(0.5)
	assert_int(int(row["params"]["crowd_size"])).is_equal(5)
	assert_str(row["damage_dice"]).is_empty()


# The puddle lies at the centre of the 5 nearest enemies; who fails falls Prone: speed ×0.5 for
# 2 s, drawn lying flat; a save every second while on it; who saves keeps walking.
func test_grease_prone_and_half_speed() -> void:
	var player: Player = _player()
	var caster: ManualCaster = player.manual_caster
	var faller: Enemy = _enemy(O + Vector2(300.0, 0.0))
	var saver: Enemy = _enemy(O + Vector2(320.0, 20.0), 100)
	var outside: Enemy = _enemy(O + Vector2(600.0, 0.0))
	# T-020: the crowd centre (406.667, 6.667) is too far — the puddle centre stops 100 px from the hero.
	assert_vector(caster.grease_center(O)).is_equal_approx(O + Vector2(406.667, 6.667).normalized() * 100.0, Vector2.ONE * 0.01)
	var pool: GreasePool = caster.grease(O + Vector2(310.0, 0.0))
	pool.set_physics_process(false)
	assert_bool(pool.is_inside_tree()).is_true()
	assert_bool(faller.is_prone()).is_true()  # saved on entering
	assert_bool(saver.is_prone()).is_false()
	assert_bool(outside.is_prone()).is_false()
	assert_float(faller.current_speed()).is_equal_approx(faller.speed * 0.5, 0.001)
	assert_float(saver.current_speed()).is_equal_approx(saver.speed, 0.001)
	assert_object(faller.current_fill()).is_not_equal(faller.body_color)  # lies flat, darker
	var saves: Array[Enemy] = []
	pool.save_made.connect(func(enemy: Enemy, _saved: bool) -> void: saves.append(enemy))
	for i: int in 180:  # 3 s on the puddle: a save at 1, 2 and 3 s each
		pool.advance(1.0 / 60.0)
	assert_int(saves.count(faller)).is_equal(3)
	assert_int(saves.count(saver)).is_equal(3)
	# Off the puddle: Prone ends after 2 s, the speed comes back.
	faller.global_position = O + Vector2(1000.0, 0.0)
	pool.advance(1.0 / 60.0)
	faller.tick_status(2.1)
	assert_bool(faller.is_prone()).is_false()
	assert_float(faller.current_speed()).is_equal_approx(faller.speed, 0.001)
	# Ten seconds and the puddle is gone.
	for i: int in 8 * 60:
		pool.advance(1.0 / 60.0)
	assert_float(pool.time_left()).is_equal(0.0)


# Grease does not burn (SRD): a Fireball over it deals only its own damage and the puddle stays.
func test_grease_does_not_burn() -> void:
	assert_bool(GreasePool.is_flammable()).is_false()
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	var center: Vector2 = O + Vector2(300.0, 0.0)
	var rat: Enemy = _enemy(center)
	var pool: GreasePool = caster.grease(center)
	pool.set_physics_process(false)
	var left: float = pool.time_left()
	var hits: Array[Dictionary] = caster.fireball(10, UP, center)
	assert_int(hits.size()).is_equal(1)
	assert_float(_lost(rat)).is_equal(float(hits[0]["amount"]))
	assert_float(_lost(rat)).is_between(8.0, 48.0)
	assert_float(pool.time_left()).is_equal(left)
	assert_bool(is_instance_valid(pool) and pool.is_inside_tree()).is_true()
	caster.burning_hands(10, UP, center - Vector2(60.0, 0.0), Vector2.RIGHT)  # fire again: still there
	assert_float(pool.time_left()).is_equal(left)


# --- Button 3 options -------------------------------------------------------------------------

func test_button_3_data() -> void:
	assert_vector(ManualCaster.bolt_size()).is_equal(Vector2(750.0, 114.0))  # T-021: 76 → 114
	var storm: Dictionary = Data.spells["ice_storm"]
	assert_str(storm["damage_dice"]).is_equal("2d10")
	assert_str(storm["params"]["cold_dice"]).is_equal("3d6")  # T-020: 4d6 → 3d6
	assert_float(float(storm["radius_px"])).is_equal(150.0)
	assert_float(float(storm["params"]["ground_s"])).is_equal(2.0)
	assert_float(float(storm["params"]["ground_slow"])).is_equal(0.5)
	var sphere: Dictionary = Data.spells["vitriolic_sphere"]
	assert_str(sphere["damage_dice"]).is_equal("10d4")  # T-020: back to SRD (was 8d4)
	assert_str(sphere["params"]["later_dice"]).is_equal("5d4")  # SRD
	assert_float(float(sphere["params"]["later_s"])).is_equal(1.0)
	assert_float(float(sphere["radius_px"])).is_equal(150.0)
	for id: String in ["fireball", "lightning_bolt", "ice_storm", "vitriolic_sphere"]:
		assert_str(Data.spells[id]["save"]).is_equal("DEX")


func test_fireball_damage_and_radius() -> void:
	var player: Player = _player(5)
	var center: Vector2 = O + Vector2(300.0, 0.0)
	var inside: Enemy = _enemy(center + Vector2(150.0 + RAT_RADIUS - 1.0, 0.0))
	var outside: Enemy = _enemy(center + Vector2(-150.0 - RAT_RADIUS - 1.0, 0.0))
	var hits: Array[Dictionary] = player.manual_caster.fireball(10, UP, center)
	assert_int(hits.size()).is_equal(1)
	assert_float(_lost(inside)).is_between(8.0, 48.0)
	assert_float(_lost(outside)).is_equal(0.0)


# T-021: the line is 114 px wide (was 76): a rat circle 68 px off the line touches it, 70 px off does not.
func test_lightning_bolt_line_114_px() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	caster.choose_spell(2, "lightning_bolt")
	var near: Enemy = _enemy(O + Vector2(100.0, 0.0))
	var touches: Enemy = _enemy(O + Vector2(500.0, 57.0 + RAT_RADIUS - 1.0))
	var misses: Enemy = _enemy(O + Vector2(500.0, -(57.0 + RAT_RADIUS + 1.0)))
	var hits: Array[Dictionary] = caster.lightning_bolt(10, UP, O, near.global_position)
	var hit_enemies: Array = hits.map(func(hit: Dictionary) -> Enemy: return hit["enemy"])
	assert_array(hit_enemies).contains_exactly_in_any_order([near, touches])
	assert_float(_lost(near)).is_between(8.0, 48.0)
	assert_float(_lost(misses)).is_equal(0.0)


# 2d10 + 3d6 (5–38, T-020) in r150, half on a save; the ground slows everyone on it by 50% for 2 s.
func test_ice_storm_damage_area_and_ground() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	var center: Vector2 = O + Vector2(300.0, 0.0)
	var inside: Enemy = _enemy(center + Vector2(150.0 + RAT_RADIUS - 1.0, 0.0))
	var saver: Enemy = _enemy(center + Vector2(0.0, 40.0), 100)
	var outside: Enemy = _enemy(center + Vector2(0.0, -150.0 - RAT_RADIUS - 1.0))
	var hits: Array[Dictionary] = caster.ice_storm(10, UP, center)
	assert_int(hits.size()).is_equal(2)
	var full: float = _lost(inside)
	assert_float(full).is_between(5.0, 38.0)
	assert_float(_lost(saver)).is_equal(float(floori(full / 2.0)))
	assert_float(_lost(outside)).is_equal(0.0)
	assert_int(caster.grounds_now()).is_equal(1)
	caster.advance(0.5)
	assert_bool(inside.is_slowed()).is_true()
	assert_float(inside.current_speed()).is_equal_approx(inside.speed * 0.5, 0.001)
	assert_bool(outside.is_slowed()).is_false()
	# Walks onto the ground later — slowed too; after 2 s the ground is gone.
	outside.global_position = center
	caster.advance(0.5)
	assert_float(outside.current_speed()).is_equal_approx(outside.speed * 0.5, 0.001)
	caster.advance(1.1)
	assert_int(caster.grounds_now()).is_equal(0)
	var late: Enemy = _enemy(center + Vector2(10.0, 10.0))
	caster.advance(0.1)
	assert_bool(late.is_slowed()).is_false()


# 10d4 acid r150, half on a save; who failed takes 5d4 one second later, who saved — not (T-020: SRD).
func test_vitriolic_sphere_second_hit_only_on_failed_save() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	var center: Vector2 = O + Vector2(300.0, 0.0)
	var failer: Enemy = _enemy(center + Vector2(150.0 + RAT_RADIUS - 1.0, 0.0))
	var saver: Enemy = _enemy(center + Vector2(0.0, 40.0), 100)
	var outside: Enemy = _enemy(center + Vector2(0.0, -150.0 - RAT_RADIUS - 1.0))
	var hits: Array[Dictionary] = caster.vitriolic_sphere(10, UP, center)
	assert_int(hits.size()).is_equal(2)
	var first: float = _lost(failer)
	assert_float(first).is_between(10.0, 40.0)
	assert_float(_lost(saver)).is_equal(float(floori(first / 2.0)))
	var saver_first: float = _lost(saver)
	assert_int(caster.later_hits_waiting()).is_equal(1)
	caster.advance(0.9)
	assert_float(_lost(failer)).is_equal(first)  # not yet
	caster.advance(0.11)
	assert_float(_lost(failer) - first).is_between(5.0, 20.0)
	assert_float(_lost(saver)).is_equal(saver_first)
	assert_float(_lost(outside)).is_equal(0.0)
	assert_int(caster.later_hits_waiting()).is_equal(0)
	# Nobody failed — nothing waits.
	failer.save_bonus = 100
	caster.vitriolic_sphere(10, UP, center)
	assert_int(caster.later_hits_waiting()).is_equal(0)


# Ice Storm and Vitriolic Sphere aim at the densest crowd within 500 px, like Fireball.
func test_area_options_aim_at_the_crowd() -> void:
	var player: Player = _player(5)
	var caster: ManualCaster = player.manual_caster
	_enemy(O + Vector2(100.0, 0.0))
	var crowd: Enemy = _enemy(O + Vector2(0.0, 300.0))
	_enemy(O + Vector2(20.0, 300.0))
	_enemy(O + Vector2(-20.0, 300.0))
	for id: String in ["fireball", "ice_storm", "vitriolic_sphere"]:
		assert_object(caster.area_target(id, O)).is_same(crowd)
	caster.choose_spell(2, "ice_storm")
	assert_int(caster.try_cast(2)).is_equal(ManualCaster.Result.CAST)
	assert_bool(caster.is_rolling()).is_true()


# Every new spell is a damage source of the bot stats; the cast die rolls for each damaging one.
func test_damage_sources_and_cast_die() -> void:
	for id: String in ["chromatic_orb", "ice_knife", "ice_storm", "vitriolic_sphere"]:
		assert_bool(DamageStats.SOURCES.has(id)).override_failure_message(id).is_true()
		assert_bool(ManualCaster.ROLLED_SPELLS.has(id)).is_true()
	assert_bool(ManualCaster.ROLLED_SPELLS.has("grease")).is_false()  # no damage, no die


# --- Bot --------------------------------------------------------------------------------------

func test_bot_flags() -> void:
	assert_str(MAIN_SCRIPT.spell_from_args(["--key1=grease"], 0)).is_equal("grease")
	assert_str(MAIN_SCRIPT.spell_from_args(["--key3=vitriolic_sphere"], 2)).is_equal("vitriolic_sphere")
	assert_str(MAIN_SCRIPT.spell_from_args(["--key3=ice_storm"], 2)).is_equal("ice_storm")
	assert_str(MAIN_SCRIPT.orb_element_from_args(["--bot"])).is_equal("fire")
	assert_str(MAIN_SCRIPT.orb_element_from_args(["--orb-element=acid"])).is_equal("acid")


# Thresholds: Lightning Bolt 3+ enemies on its line (T-020: the densest of 16 directions), Grease
# (T-020) 3+ enemies within 150 px of the hero; the orb — any target in 675 px.
func test_bot_thresholds() -> void:
	var main: Node2D = _main()
	var hud: Hud = main.get_node("Hud") as Hud
	hud.spell_choice_panel.choose(2)  # Grease
	var player: Player = main.get_node("Player") as Player
	var at: Vector2 = player.global_position
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var rats: Array[Enemy] = []
	for i: int in 4:
		var rat: Enemy = spawner.spawn("giant_rat", true)
		rat.set_physics_process(false)
		rat.global_position = at + Vector2(200.0 + i * 20.0, 0.0)
		rats.append(rat)
	assert_bool(main.bot_has_target("grease")).is_false()  # 4 enemies, none within 150 px
	assert_bool(main.bot_has_target("lightning_bolt")).is_true()  # 4 on the line
	assert_bool(main.bot_has_target("chromatic_orb")).is_true()
	var fifth: Enemy = spawner.spawn("giant_rat", true)
	fifth.set_physics_process(false)
	fifth.global_position = at + Vector2(230.0, 30.0)
	for i: int in 2:
		rats[i].global_position = at + Vector2(100.0, 40.0 * i)
	assert_bool(main.bot_has_target("grease")).is_false()  # 2 within 150 px
	rats[2].global_position = at + Vector2(-140.0, 0.0)  # edge 128 px away
	assert_bool(main.bot_has_target("grease")).is_true()  # 3 within 150 px
	# Spread in four directions, one each: no line has 3.
	rats[0].global_position = at + Vector2(0.0, 200.0)
	rats[1].global_position = at + Vector2(-400.0, 0.0)
	rats[2].global_position = at + Vector2(0.0, -400.0)
	rats[3].global_position = at + Vector2(400.0, 0.0)
	fifth.global_position = at + Vector2(-300.0, 300.0)
	assert_bool(main.bot_has_target("lightning_bolt")).is_false()  # 1 on any line
	for rat: Enemy in rats:
		rat.remove_from_group(Enemy.GROUP)
	fifth.remove_from_group(Enemy.GROUP)


# The bot prints «BOT hp lost» from the hero's count: with --immortal what it would have lost.
func test_hp_lost_counted_even_immortal() -> void:
	var player: Player = _player()
	player.take_damage(3)
	assert_int(player.hp_lost_total).is_equal(3)
	player.immortal = true
	player.take_damage(5)
	assert_int(player.hp_lost_total).is_equal(8)
	assert_int(player.health).is_equal(player.max_health - 3)


# --- Texts ------------------------------------------------------------------------------------

func test_texts_en_and_ru() -> void:
	var keys: PackedStringArray = ["UI_SPELL_CHOICE_ELEMENT_HINT"]
	for id: String in ["chromatic_orb", "ice_knife", "grease", "ice_storm", "vitriolic_sphere"]:
		for suffix: String in ["_NAME", "_ROLE", "_DESC"]:
			keys.append("SPELL_%s%s" % [id.to_upper(), suffix])
	for element: String in ManualCaster.ORB_ELEMENTS:
		keys.append("ELEMENT_%s_NAME" % element.to_upper())
	for key: String in keys:
		TranslationServer.set_locale("en")
		var text_en: String = tr(key)
		TranslationServer.set_locale("ru")
		var text_ru: String = tr(key)
		assert_str(text_en).override_failure_message("no en for %s" % key).is_not_equal(key)
		assert_str(text_ru).override_failure_message("no ru for %s" % key).is_not_equal(key)
		assert_str(text_ru).override_failure_message("ru = en for %s" % key).is_not_equal(text_en)
	TranslationServer.set_locale("en")
	assert_str(tr("UI_CAST_UNKNOWN")).is_equal("?")
	var main: Node2D = _main()
	var panel: SpellChoicePanel = (main.get_node("Hud") as Hud).spell_choice_panel
	var en: PackedStringArray = panel.texts()
	assert_array(Array(en)).contains(["Chromatic Orb", "Ice Knife", "Grease", "Fire", "Cold", "Lightning", "Acid"])
	assert_str(en[en.size() - 1]).contains("1–3")
	TranslationServer.set_locale("ru")
	await get_tree().process_frame
	var ru: PackedStringArray = panel.texts()
	assert_array(Array(ru)).contains(["Цветной шар", "Ледяной кинжал", "Скольжение", "Огонь", "Холод", "Молния", "Кислота"])
	assert_str(ru[ru.size() - 1]).contains("стихия")
	panel.open(5, 2, ManualCaster.options(2))
	var ru_3: PackedStringArray = panel.texts()
	assert_array(Array(ru_3)).contains(["Огненный шар", "Молния", "Ледяная буря", "Едкая сфера"])
	assert_str(ru_3[ru_3.size() - 1]).contains("1–4")
	assert_array(Array(panel.element_icons())).is_empty()
	panel.choose(0)
