extends GdUnitTestSuite
## DM Roll (T-009 step 6): (б) rolls at 0:30, 1:30, 2:30; (в) every face 1–20 gives its event
## from the table; (г) every timed effect turns on and turns off after 15 s; (д) Inspiration
## fills every slot; (е) Golden Hour doubles the crystal's experience; (ж) the event texts
## exist in en and ru. Plus: the plaque spins ~0.5 s, then shows the event and its time bar.

const MAIN_SCENE: PackedScene = preload("res://game/main/main.tscn")
const PLAYER_SCENE: PackedScene = preload("res://game/player/player.tscn")
const SPAWNER_SCRIPT: GDScript = preload("res://game/enemies/spawner.gd")
const FRAME: float = 1.0 / 60.0
## Faces → event, prototype.md §7.
const EXPECTED: Dictionary[int, String] = {
	1: "ambush",
	2: "restless_dead", 3: "restless_dead", 4: "restless_dead", 5: "restless_dead",
	6: "restless_dead", 7: "restless_dead",
	8: "dm_silent", 9: "dm_silent", 10: "dm_silent", 11: "dm_silent", 12: "dm_silent", 13: "dm_silent",
	14: "golden_hour", 15: "golden_hour", 16: "golden_hour", 17: "golden_hour", 18: "golden_hour",
	19: "golden_hour",
	20: "inspiration",
}


func _player(level: int = 1) -> Player:
	var player: Player = auto_free(PLAYER_SCENE.instantiate()) as Player
	add_child(player)
	player.set_physics_process(false)
	player.spell_caster.set_physics_process(false)
	player.spell_slots.set_physics_process(false)
	player.manual_caster.set_physics_process(false)
	if level > 1:
		var thresholds: PackedInt32Array = player.experience.thresholds
		player.experience.add(thresholds[level - 2] - player.experience.total)
	return player


func _spawner(player: Player) -> Spawner:
	var spawner: Spawner = auto_free(SPAWNER_SCRIPT.new()) as Spawner
	add_child(spawner)
	spawner.set_physics_process(false)
	spawner.target = player
	return spawner


## A DmRoll whose time the test drives through update(); with a spawner and the hero's slots.
func _dm_roll(player: Player = null) -> DmRoll:
	var hero: Player = player if player != null else _player()
	var roll: DmRoll = auto_free(DmRoll.new()) as DmRoll
	add_child(roll)
	roll.set_physics_process(false)
	roll.spawner = _spawner(hero)
	roll.slots = hero.spell_slots
	return roll


## Steps the clock frame by frame from `from` to `to` seconds.
func _run(roll: DmRoll, from: float, to: float) -> float:
	var t: float = from
	while t < to - FRAME / 2.0:
		t += FRAME
		roll.update(t)
	return t


# (б) Rolls come at 0:30, 1:30, 2:30 — and nothing before 0:30.
func test_schedule_0_30_1_30_2_30() -> void:
	var roll: DmRoll = _dm_roll()
	var t: float = _run(roll, 0.0, 29.9)
	assert_array(roll.history).is_empty()
	t = _run(roll, t, 170.0)
	assert_int(roll.history.size()).is_equal(3)
	var expected_at: Array[float] = [30.0, 90.0, 150.0]
	for i: int in 3:
		assert_float(roll.history[i]["at"]).is_equal_approx(expected_at[i], FRAME)
	assert_float(roll.next_roll_at()).is_equal_approx(210.0, 0.0001)


# (б) The schedule follows the run clock: a long frame still gives every due roll once.
func test_schedule_catches_up_once_per_due_roll() -> void:
	var roll: DmRoll = _dm_roll()
	roll.update(100.0)
	assert_int(roll.history.size()).is_equal(2)
	roll.update(100.0)
	assert_int(roll.history.size()).is_equal(2)


# (в) Every face 1–20 gives the event of the table (and the table covers every face once).
func test_every_face_gives_its_event() -> void:
	for face: int in range(1, 21):
		assert_str(DmRoll.event_for_face(face)).override_failure_message("face %d" % face).is_equal(EXPECTED[face])
	assert_str(DmRoll.event_for_face(0)).is_empty()
	assert_str(DmRoll.event_for_face(21)).is_empty()


# (в) roll() uses Dice.d20(): the same seed gives the same face and its event.
func test_roll_uses_dice_d20() -> void:
	var roll: DmRoll = _dm_roll()
	for seed_value: int in 30:
		Dice.set_seed(seed_value)
		var face: int = Dice.d20()
		Dice.set_seed(seed_value)
		assert_int(roll.roll()).is_equal(face)
		assert_int(roll.last_face).is_equal(face)
		assert_str(roll.last_event).is_equal(EXPECTED[face])


# (в) The table has the 5 events of prototype.md §7 with their durations and tones.
func test_table_rows() -> void:
	assert_array(Data.dm_rolls.keys()).contains_exactly_in_any_order(
		["ambush", "restless_dead", "dm_silent", "golden_hour", "inspiration"])
	for id: String in ["ambush", "restless_dead", "golden_hour"]:
		assert_float(DmRoll.duration_of(id)).is_equal(15.0)
	assert_float(DmRoll.duration_of("dm_silent")).is_equal(0.0)
	assert_float(DmRoll.duration_of("inspiration")).is_equal(0.0)
	assert_str(DmRoll.tone_of("ambush")).is_equal("bad")
	assert_str(DmRoll.tone_of("restless_dead")).is_equal("bad")
	assert_str(DmRoll.tone_of("dm_silent")).is_equal("neutral")
	assert_str(DmRoll.tone_of("golden_hour")).is_equal("good")
	assert_str(DmRoll.tone_of("inspiration")).is_equal("good")


## Starts an event at 30 s of the run (as the schedule would), the clock at 30.
func _start_at_30(roll: DmRoll, id: String) -> void:
	roll.update(29.0)
	roll._next_roll_at = 1000.0  # no scheduled roll in the way of this test
	roll.update(30.0)
	roll.start_event(id, 0)


# (г) Ambush: enemies come 1.5 times more often for 15 s, then as before.
func test_ambush_on_and_off_after_15_s() -> void:
	var roll: DmRoll = _dm_roll()
	var spawner: Spawner = roll.spawner
	var plain: float = spawner.interval_for("giant_rat", 30.0)
	var plain_other: float = spawner.interval_for("wolf", 30.0)
	_start_at_30(roll, "ambush")
	assert_str(roll.current_event).is_equal("ambush")
	assert_float(spawner.interval_for("giant_rat", 30.0)).is_equal_approx(plain / 1.5, 0.0001)
	assert_float(spawner.interval_for("wolf", 30.0)).is_equal_approx(plain_other / 1.5, 0.0001)
	var t: float = _run(roll, 30.0, 44.9)
	assert_str(roll.current_event).is_equal("ambush")
	_run(roll, t, 45.0 + FRAME)
	assert_str(roll.current_event).is_empty()
	assert_float(spawner.interval_for("giant_rat", 30.0)).is_equal_approx(plain, 0.0001)


# (г) Ambush in the spawner: 15 s of rats at 0:00 give ~1.5 times more rats.
func test_ambush_spawns_more_rats() -> void:
	var player: Player = _player()
	var normal: Spawner = _spawner(player)
	normal.spawn_ids = ["giant_rat"]
	var ambush: Spawner = _spawner(player)
	ambush.spawn_ids = ["giant_rat"]
	ambush.spawn_rate_multiplier = 1.5
	for i: int in 15 * 60:
		normal.advance(FRAME)
		ambush.advance(FRAME)
	assert_int(normal.alive_count()).is_equal(10)  # 15 s / 1.5 s
	assert_int(ambush.alive_count()).is_equal(15)  # 15 s / 1.0 s


# (г) Restless Dead: alive and new enemies +20% speed for 15 s, then back.
func test_restless_dead_on_and_off_after_15_s() -> void:
	var roll: DmRoll = _dm_roll()
	var spawner: Spawner = roll.spawner
	var old_rat: Enemy = spawner.spawn("giant_rat")
	old_rat.set_physics_process(false)
	assert_float(old_rat.current_speed()).is_equal_approx(120.0, 0.0001)
	_start_at_30(roll, "restless_dead")
	assert_float(old_rat.current_speed()).is_equal_approx(144.0, 0.0001)
	var new_rat: Enemy = spawner.spawn("giant_rat")
	new_rat.set_physics_process(false)
	assert_float(new_rat.current_speed()).is_equal_approx(144.0, 0.0001)
	new_rat.apply_slow(0.3, 2.0)  # Slowed still works on top
	assert_float(new_rat.current_speed()).is_equal_approx(144.0 * 0.7, 0.0001)
	var t: float = _run(roll, 30.0, 44.9)
	assert_str(roll.current_event).is_equal("restless_dead")
	_run(roll, t, 45.0 + FRAME)
	assert_str(roll.current_event).is_empty()
	assert_float(old_rat.current_speed()).is_equal_approx(120.0, 0.0001)
	var later_rat: Enemy = spawner.spawn("giant_rat")
	later_rat.set_physics_process(false)
	assert_float(later_rat.current_speed()).is_equal_approx(120.0, 0.0001)


# (г) Golden Hour: experience ×2 for 15 s, then ×1.
func test_golden_hour_on_and_off_after_15_s() -> void:
	var roll: DmRoll = _dm_roll()
	_start_at_30(roll, "golden_hour")
	assert_float(roll.xp_multiplier).is_equal(2.0)
	var t: float = _run(roll, 30.0, 44.9)
	assert_float(roll.xp_multiplier).is_equal(2.0)
	assert_float(roll.time_left()).is_greater(0.0)
	_run(roll, t, 45.0 + FRAME)
	assert_float(roll.xp_multiplier).is_equal(1.0)
	assert_str(roll.current_event).is_empty()


# (г) The DM Is Silent: nothing changes and no event runs.
func test_dm_silent_changes_nothing() -> void:
	var roll: DmRoll = _dm_roll()
	var spawner: Spawner = roll.spawner
	var ended: Array[String] = []
	roll.event_ended.connect(func(id: String) -> void: ended.append(id))
	_start_at_30(roll, "dm_silent")
	assert_str(roll.last_event).is_equal("dm_silent")
	assert_bool(roll.is_event_active()).is_false()
	assert_float(roll.xp_multiplier).is_equal(1.0)
	assert_float(spawner.spawn_rate_multiplier).is_equal(1.0)
	assert_float(spawner.enemy_speed_multiplier).is_equal(1.0)
	_run(roll, 30.0, 50.0)
	assert_array(ended).is_empty()


# (г) A new event ends the old one first: effects never stack.
func test_new_event_ends_previous() -> void:
	var roll: DmRoll = _dm_roll()
	var ended: Array[String] = []
	roll.event_ended.connect(func(id: String) -> void: ended.append(id))
	roll.start_event("golden_hour")
	roll.start_event("restless_dead")
	assert_array(ended).is_equal(["golden_hour"])
	assert_float(roll.xp_multiplier).is_equal(1.0)
	assert_float(roll.spawner.enemy_speed_multiplier).is_equal_approx(1.2, 0.0001)


# (г) The event of a scheduled roll ends 15 s after it, long before the next roll (60 s).
func test_scheduled_events_do_not_overlap() -> void:
	var roll: DmRoll = _dm_roll()
	var ended_at: Array[float] = []
	roll.event_ended.connect(func(_id: String) -> void: ended_at.append(roll._last_time))
	var t: float = 0.0
	for i: int in 10:
		Dice.set_seed(i)  # different faces through the run
		var start: float = 30.0 + 60.0 * i
		t = _run(roll, t, start + 59.0)
		var last: Dictionary = roll.history[-1]
		assert_float(last["at"]).is_equal_approx(start, FRAME)
		if DmRoll.duration_of(last["id"]) > 0.0:
			assert_float(ended_at[-1]).is_equal_approx(start + 15.0, FRAME * 1.5)
		assert_bool(roll.is_event_active()).is_false()
	assert_int(roll.history.size()).is_equal(10)


# (д) Inspiration fills every open slot at once.
func test_inspiration_fills_all_slots() -> void:
	var player: Player = _player(5)
	var slots: SpellSlots = player.spell_slots
	for circle: int in range(1, 4):
		assert_bool(slots.is_unlocked(circle)).is_true()
		while slots.current(circle) > 0:
			slots.spend(circle)
	slots.advance(5.0)  # recharges in progress
	var roll: DmRoll = _dm_roll(player)
	roll.start_event("inspiration")
	for circle: int in range(1, 4):
		assert_int(slots.current(circle)).is_equal(slots.maximum(circle))
		assert_float(slots.recharge_progress(circle)).is_equal(1.0)
	assert_bool(roll.is_event_active()).is_false()


# (д) Inspiration on face 20 through roll().
func test_face_20_is_inspiration() -> void:
	var player: Player = _player(3)
	player.spell_slots.spend(1)
	player.spell_slots.spend(2)
	var roll: DmRoll = _dm_roll(player)
	var seed_value: int = 0
	while true:
		Dice.set_seed(seed_value)
		if Dice.d20() == 20:
			break
		seed_value += 1
	Dice.set_seed(seed_value)
	assert_int(roll.roll()).is_equal(20)
	assert_int(player.spell_slots.current(1)).is_equal(2)
	assert_int(player.spell_slots.current(2)).is_equal(1)


# (е) Golden Hour doubles the experience of a dropped crystal; after it — as before.
func test_golden_hour_doubles_crystal_xp() -> void:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	var roll: DmRoll = main.get_node("DmRoll") as DmRoll
	assert_int(main.drop_xp_gem(Vector2.ZERO, 3).amount).is_equal(3)
	roll.start_event("golden_hour")
	assert_int(main.drop_xp_gem(Vector2.ZERO, 3).amount).is_equal(6)
	assert_int(main.drop_xp_gem(Vector2.ZERO, 25).amount).is_equal(50)
	roll.end_event()
	assert_int(main.drop_xp_gem(Vector2.ZERO, 3).amount).is_equal(3)


# (е) A collected Golden Hour crystal gives the hero double experience.
func test_golden_hour_crystal_gives_double_xp() -> void:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	var player: Player = main.get_node("Player") as Player
	(main.get_node("DmRoll") as DmRoll).start_event("golden_hour")
	var before: int = player.experience.total
	main.drop_xp_gem(player.global_position, 1)  # under the hero: collected within a few frames
	for i: int in 30:
		await get_tree().physics_frame
	assert_int(player.experience.total - before).is_equal(2)


# (ж) Name and description of every event exist in en and ru and differ from the key.
func test_event_texts_in_en_and_ru() -> void:
	var previous: String = TranslationServer.get_locale()
	for locale: String in ["en", "ru"]:
		TranslationServer.set_locale(locale)
		for id: String in Data.dm_rolls:
			for key: String in [DmRoll.name_key(id), DmRoll.desc_key(id)]:
				var text: String = TranslationServer.translate(key)
				assert_str(text).override_failure_message("%s %s" % [locale, key]).is_not_equal(key)
				assert_str(text).is_not_empty()
	TranslationServer.set_locale("en")
	assert_str(TranslationServer.translate("DM_GOLDEN_HOUR_NAME")).is_equal("Golden Hour")
	assert_str(TranslationServer.translate("DM_GOLDEN_HOUR_DESC")).is_equal("Experience ×2")
	TranslationServer.set_locale("ru")
	assert_str(TranslationServer.translate("DM_GOLDEN_HOUR_NAME")).is_equal("Золотой час")
	assert_str(TranslationServer.translate("DM_GOLDEN_HOUR_DESC")).is_equal("Опыт ×2")
	assert_str(TranslationServer.translate("DM_DM_SILENT_NAME")).is_equal("Мастер молчит")
	TranslationServer.set_locale(previous)


# Plaque: in the main scene the roll at 0:30 shows the plaque; the die spins ~0.5 s, then the
# name and description show with a full bar that empties; the game is not paused.
func test_plaque_spins_then_shows_event_and_bar() -> void:
	var previous: String = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	var spawner: Spawner = main.get_node("Spawner") as Spawner
	var roll: DmRoll = main.get_node("DmRoll") as DmRoll
	var banner: DmRollBanner = (main.get_node("Hud") as Hud).dm_roll_banner
	roll.set_physics_process(false)
	spawner.set_physics_process(false)
	spawner.running = false  # keep the clock where the test puts it
	assert_bool(banner.is_shown()).is_false()
	roll.update(29.9)
	assert_bool(banner.is_shown()).is_false()
	roll.update(30.0)
	assert_int(roll.history.size()).is_equal(1)
	roll.start_event("golden_hour", 17)  # a known event for the texts below
	assert_bool(banner.is_shown()).is_true()
	assert_bool(banner.is_spinning()).is_true()
	assert_bool(get_tree().paused).is_false()
	banner.advance(0.45)
	assert_bool(banner.is_spinning()).is_true()
	banner.advance(0.1)
	assert_bool(banner.is_spinning()).is_false()
	assert_int(banner.shown_face).is_equal(17)
	assert_str(banner.title_text()).is_equal("Golden Hour — Experience ×2")
	assert_float(banner.bar_ratio()).is_equal_approx(1.0, 0.0001)
	roll.update(37.5)
	assert_float(banner.bar_ratio()).is_equal_approx(0.5, 0.0001)
	roll.update(45.0)
	banner.advance(FRAME)
	assert_bool(banner.is_shown()).is_false()
	TranslationServer.set_locale(previous)


# Plaque: an instant event (Inspiration) stays hold_seconds, without a bar.
func test_plaque_instant_event_hides_after_hold() -> void:
	var main: Node2D = auto_free(MAIN_SCENE.instantiate()) as Node2D
	add_child(main)
	(main.get_node("Hud") as Hud).spell_choice_panel.choose(0)  # T-018: start choice of button 1
	var roll: DmRoll = main.get_node("DmRoll") as DmRoll
	var banner: DmRollBanner = (main.get_node("Hud") as Hud).dm_roll_banner
	roll.start_event("inspiration", 20)
	banner.advance(0.6)
	assert_bool(banner.is_shown()).is_true()
	assert_float(banner.bar_ratio()).is_equal(0.0)
	banner.advance(banner.hold_seconds)
	assert_bool(banner.is_shown()).is_false()
