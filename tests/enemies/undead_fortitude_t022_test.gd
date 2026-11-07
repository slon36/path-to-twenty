extends GdUnitTestSuite
## Undead Fortitude (T-022, D-040, SRD 5.2.1 Zombie, prototype.md §4b): a hit that brings a zombie to 0 HP —
## CON save (+3) against DC 5 + the damage; success — it stays at 1 HP (green flash, «rises» in the main
## scene). No save against a crit (natural 20, Fate 16–20, a hit on a Paralyzed enemy) or Radiant damage;
## every lethal hit rolls again. Texts in both languages.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const ENEMY_SCENE: PackedScene = preload("res://game/enemies/enemy.tscn")
## Away from the origin: bodies of earlier tests may sit there until freed.
const O: Vector2 = Vector2(-17000.0, 11000.0)


func after_test() -> void:
	get_tree().paused = false
	TranslationServer.set_locale("en")


## A zombie (or another enemy) that stands still; save_bonus +100 always saves, −100 always fails.
func _enemy(save_bonus: int, health: float = 10.0, id: String = "zombie", at: Vector2 = O) -> Enemy:
	var enemy: Enemy = auto_free(ENEMY_SCENE.instantiate()) as Enemy
	enemy.setup(id, 0.0)
	enemy.max_health = health
	enemy.health = health
	enemy.save_bonus = save_bonus
	add_child(enemy)
	enemy.set_physics_process(false)
	enemy.global_position = at
	return enemy


func _checks(enemy: Enemy) -> Array:
	var seen: Array = []
	enemy.fortitude_checked.connect(
		func(_e: Enemy, amount: int, rolled: bool, saved: bool) -> void: seen.append([amount, rolled, saved]))
	return seen


# --- Rule ---------------------------------------------------------------------------------------

func test_dc_is_5_plus_damage_and_con_plus_3() -> void:
	assert_int(Enemy.fortitude_dc(8)).is_equal(13)
	assert_int(Enemy.fortitude_dc(1)).is_equal(6)
	assert_str(Enemy.FORTITUDE_ABILITY).is_equal("CON")
	assert_int(int(Data.enemies["zombie"]["save_bonus"])).is_equal(3)  # SRD Zombie CON +3
	var zombie: Enemy = _enemy(3)
	assert_bool(zombie.has_fortitude()).is_true()
	assert_bool(_enemy(3, 10.0, "giant_rat").has_fortitude()).is_false()
	assert_bool(_enemy(3, 10.0, "bone_warden").has_fortitude()).is_false()


# The save is d20 + 3 against 5 + the damage of this hit: the same Dice roll decides.
func test_save_uses_the_run_dice() -> void:
	for amount: int in [2, 8, 12, 20]:
		for run_seed: int in [1, 2, 3, 4, 5, 6, 7, 8]:
			var zombie: Enemy = _enemy(3, float(amount))  # this hit is lethal
			Dice.set_seed(run_seed)
			var face: int = Dice.d20()
			Dice.set_seed(run_seed)
			zombie.take_damage(amount)
			var saved: bool = face + 3 >= 5 + amount
			assert_bool(zombie.is_dead()).override_failure_message("dmg %d face %d" % [amount, face]).is_equal(not saved)
			if saved:
				assert_float(zombie.health).is_equal(1.0)


func test_success_leaves_1_hp_and_flashes_green() -> void:
	var zombie: Enemy = _enemy(100)
	var seen: Array = _checks(zombie)
	var dealt: Array[int] = []
	zombie.damage_dealt.connect(func(_e: Enemy, amount: int, _s: String) -> void: dealt.append(amount))
	var died: Array[Enemy] = []
	zombie.died.connect(func(e: Enemy) -> void: died.append(e))
	zombie.take_damage(25, false, Enemy.HitStyle.NORMAL, "fire_bolt")
	assert_float(zombie.health).is_equal(1.0)
	assert_bool(zombie.is_dead()).is_false()
	assert_bool(zombie.is_in_group(Enemy.GROUP)).is_true()
	assert_array(died).is_empty()
	assert_array(dealt).is_equal([9])  # the health it really took
	assert_array(seen).is_equal([[25, true, true]])
	assert_bool(zombie.is_rise_flashing()).is_true()
	assert_object(zombie.current_fill()).is_equal(zombie.rise_flash_color)
	zombie.tick_hit_flash(1.0)
	assert_bool(zombie.is_rise_flashing()).is_false()
	# Every lethal hit rolls again (SRD): the next one at 1 HP too.
	zombie.take_damage(3)
	assert_float(zombie.health).is_equal(1.0)
	assert_int(seen.size()).is_equal(2)


func test_failure_kills() -> void:
	var zombie: Enemy = _enemy(-100)
	var seen: Array = _checks(zombie)
	zombie.take_damage(10)
	assert_bool(zombie.is_dead()).is_true()
	assert_array(seen).is_equal([[10, true, false]])


func test_non_lethal_hit_rolls_nothing() -> void:
	var zombie: Enemy = _enemy(-100)
	var seen: Array = _checks(zombie)
	zombie.take_damage(9)
	assert_float(zombie.health).is_equal(1.0)
	assert_array(seen).is_empty()


func test_crit_has_no_save() -> void:
	var zombie: Enemy = _enemy(100)
	var seen: Array = _checks(zombie)
	zombie.take_damage(10, true, Enemy.HitStyle.NORMAL, "fireball")
	assert_bool(zombie.is_dead()).is_true()
	assert_array(seen).is_equal([[10, false, false]])


func test_radiant_has_no_save() -> void:
	assert_bool(Enemy.fortitude_applies(false, "", "radiant")).is_false()
	assert_bool(Enemy.fortitude_applies(false, "fire_bolt")).is_true()
	assert_bool(Enemy.fortitude_applies(true, "fire_bolt")).is_false()
	var zombie: Enemy = _enemy(100)
	var seen: Array = _checks(zombie)
	zombie.take_damage(10, false, Enemy.HitStyle.NORMAL, "", "radiant")
	assert_bool(zombie.is_dead()).is_true()
	assert_array(seen).is_equal([[10, false, false]])


# Fate crits on 16–20: a manual cast with face 16 is a crit, so the zombie does not rise.
func test_fate_crit_cast_has_no_save() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.global_position = O + Vector2(0.0, 4000.0)
	player.experience.add(player.experience.thresholds[1])  # level 3
	player.choose_subclass("fate")
	assert_bool(player.manual_caster.doubles_dice(16)).is_true()
	var zombie: Enemy = _enemy(100)
	zombie.take_damage(10, player.manual_caster.doubles_dice(16))
	assert_bool(zombie.is_dead()).is_true()


# A hit on a Paralyzed enemy (Shocking Grasp aura) is a crit: no save.
func test_hit_on_paralyzed_zombie_is_a_crit_without_save() -> void:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_caster.active = false
	player.global_position = O + Vector2(0.0, 8000.0)
	assert_bool(player.spell_caster.learn("shocking_grasp")).is_true()
	var zombie: Enemy = _enemy(100, 1.0, "zombie", player.global_position + Vector2(40.0, 0.0))
	zombie.apply_paralyzed(6.0, 100, 2.0)
	var seen: Array = _checks(zombie)
	var hits: Array[Dictionary] = player.spell_caster.pulse("shocking_grasp")
	assert_int(hits.size()).is_equal(1)
	assert_bool(hits[0]["is_crit"]).is_true()
	assert_bool(zombie.is_dead()).is_true()
	assert_array(seen).is_equal([[hits[0]["amount"], false, false]])


# --- Main scene: «rises» ------------------------------------------------------------------------

func test_main_shows_rises_over_a_saved_zombie() -> void:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	spawner.stop()
	var zombie: Enemy = spawner.spawn("zombie", true)
	zombie.save_bonus = 100
	zombie.take_damage(roundi(zombie.health) + 5)
	assert_float(zombie.health).is_equal(1.0)
	var words: Array[Node] = (main.get_node("Effects") as Node).get_children().filter(
		func(node: Node) -> bool: return node is StatusWord and (node as StatusWord).key == "UI_STATUS_RISES")
	assert_int(words.size()).is_equal(1)
	assert_str((words[0] as StatusWord).shown_text()).is_equal("rises")
	TranslationServer.set_locale("ru")
	assert_str((words[0] as StatusWord).shown_text()).is_equal("встаёт")
