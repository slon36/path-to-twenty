extends Node2D
## Entry point: hero in the center, camera follows, grid background (T-001; T-018: Ground — tile
## pattern and landmarks from the run seed, D-040 A3).
## Run (T-003): new Dice seed, spawner, hero health in the HUD, game over and «Play again».
## Auto spells (T-004): projectiles go to Attacks, damage numbers to Effects; F4 learns the next spell.
## toggle_language switches en/ru.
## Levels (T-005): a dead enemy drops an experience crystal into Pickups; a new level pauses the
## game (Main keeps running with process_mode ALWAYS, the world children are PAUSABLE) and shows
## the level-up choice; several levels at once are shown one after another.
## Manual spells (T-006): keys 1 / 2 / 3 cast through the hero's ManualCaster, the HUD shows the
## buttons and slots; F2 switches the cast die mode; a natural 20 on a cast is loud (T-011: slow motion,
## grey world, gold die, then flash, shake and sound).
## Fireball (T-007): its explosion shakes the camera harder than the natural 20 shake;
## synergy damage numbers are orange.
## Bot (T-005 step 9): user arguments `-- --bot [--seed=N]` — the hero stands still and always
## takes the first card; level times and the death time are printed with the prefix "BOT".
## T-008: enemy arrows go to EnemyAttacks; an elite shows the plaque UI_ELITE_INCOMING for 2 s.
## Measuring flags (conventions.md §9): --immortal — the hero loses no health; --collect-all —
## a dead enemy's experience counts at once, without a crystal. Without them nothing changes.
## The bot log also prints when the elite came and how long it lived.
## T-009: DM Roll (DmRoll) follows the Spawner's run clock and rolls at 0:30, 1:30, …; the HUD
## plaque shows it; Golden Hour multiplies the experience of new crystals. Bot log: «BOT dm roll».
## T-010: the boss shows the plaque UI_BOSS_INCOMING and its health bar; its death is the victory:
## time and everything alive stop (the tree pauses, Main and the HUD keep running), the victory
## panel shows the run time and the hero level, «Play again» works as after death (R / Enter).
## Bot log: boss spawn, every broken shield (window), victory or the boss state at the end.
## Debug: `-- --start-at=SECONDS` starts the run clock at SECONDS (e.g. 320 — the boss in 10 s).
## T-011: sounds of the key events through the autoload Sound (play_sound); a natural 20 on a cast
## (D-033) replaces the T-006 hit-stop: time ×natural_20_time_scale for natural_20_slow_seconds of
## real time, the world goes grey (GreyLayer, a saturation shader over the whole screen), the cast
## die and the spell effect stay gold on GoldLayer above it; then time snaps back with a flash,
## a shake and the natural 20 sound. The run timer slows with everything else. No text.
## A hit makes an enemy white (Enemy), a death — a burst of particles in its colour (DeathBurst);
## a hurt hero turns red (Player) and the screen edges go red (Hud.hurt_edges).
## T-012: sounds by importance (Sound.Tier): auto attack hits (plain and crit) make no sound;
## a natural 20 has only its own sound — the spell's sound (Thunderwave, Fireball) is not played
## then; Misty Step plays «teleport».
## T-013: on level 3 the subclass choice (Hud.subclass_panel, D-034) comes first, the game paused;
## the usual cards of level 3 follow, with the chosen subclass on the «Received: …» plaque.
## The HUD shows the subclass icon. Bot: `--subclass=ruin|fate` (default ruin) picks it.
## Measuring flag --auto-cast (bot only): the bot casts Thunderwave when an enemy is in its circle
## and Fireball when it has a target, whenever a slot is ready — so Fate (manual casts) is measured.
## T-014: the bot counts damage by source (DamageStats) and prints «BOT damage …» before «BOT end».
## T-015 (feel pass): big effects (shake, slow motion) go through FeelDirector — one at a time,
## by importance level, F6 switches the shake off, at most 3 shakes a second unless stronger;
## the natural 20 shake is the strongest, then Fireball; the hero shakes the camera only on a hit
## of hurt_shake_min_damage or more. Damage numbers get a small looks-only shift, stay off the hero
## and are capped at max_damage_numbers (the oldest fade early). A dead enemy sinks (EnemySink),
## a crystal sparkles when picked up, a new level shows a ring of light around the hero.
## T-016 (D-039, prototype.md §4a): the ogre leaves a chest (ItemChest) on Pickups; touching it
## pauses the game and opens the chest screen (Hud.item_panel): identification d20 + INT vs DC 10,
## then 1 of 2 items (half charges on 1–5), both and the golden world on a natural 20. The hero's
## HeroItems use the item on 4; every DM Roll adds wand charges. Bot: takes the chest at once,
## `--item=wand|power` picks the item (default wand), presses 4 when bot_bolt_min_hits enemies are
## on the line. Log: «BOT chest roll …», «BOT item …»; the wand damage is the source item_wand.
## T-018 (D-040, prototype.md §4b): items are off (items.csv status off: no chest, no key 4).
## T-022 (D-040, prototype.md §4b): the ogre chest is back with spell scrolls (SpellScroll, Hud.scroll_panel):
## the same identification; two scrolls the hero does not have (open buttons only); 1–5 — a random one of
## the two, 6–19 — the choice, 20 — the choice, all slots refilled and the golden world. The scroll replaces
## the spell on its button (ManualCaster.replace_spell). Bot: takes the first scroll; log «BOT scroll roll N
## key K old -> new at T s». Zombies: Undead Fortitude (Enemy.fortitude_checked) — «rises» over a zombie
## that stays at 1 HP; log «BOT fortitude saved|failed dmg D at T s» and «BOT fortitude skipped crit dmg D»
## (a crit or Radiant lethal hit: no save).
## The spell of a button is chosen when it opens (Hud.spell_choice_panel, the game paused): button 1
## at the start of the run (Thunderwave / Burning Hands), button 3 on level 5 (Fireball / Lightning
## Bolt) — after the subclass, before the cards of the level. Bot: `--key1=thunderwave|burning_hands`,
## `--key3=fireball|lightning_bolt` (default — the first option); log «BOT spell choice key K id at T s».
## T-019 (D-041): button 1 — Chromatic Orb / Ice Knife / Grease, button 3 — Fireball / Lightning Bolt /
## Ice Storm / Vitriolic Sphere. Bot: `--key1=chromatic_orb|ice_knife|grease`,
## `--orb-element=fire|cold|lightning|acid`, `--key3=fireball|lightning_bolt|ice_storm|vitriolic_sphere`;
## --auto-cast: Lightning Bolt with bot_line_min_hits (3) enemies on its line, Grease and Ice Storm with
## bot_zone_min_hits (5) in their zone, the others whenever they have a target. Log: «BOT orb leap …»
## on every leap, «BOT hp lost total X» before «BOT end» (with --immortal — what the hero would lose).
## Ice Storm and Vitriolic Sphere shake like Fireball (level 3), each with its own sound.
## T-020 (D-041, prototype.md §4c): F7 switches the tempo (Tempo: now → fast → very_fast) at once — enemy
## stream ×k, circle 1 slot recharge, crystal magnet, experience thresholds; the plaque «Tempo: …» for
## 1.5 s; the mode stays until the game quits («play again» keeps it); the result panels show it.
## Bot: `--tempo=now|fast|very_fast`; log: tempo in «BOT start», «BOT cap hit at T s» (at most once in
## 10 s) when the 150 cap refuses a stream enemy, «BOT tempo kills per min X casts per min Y longest
## quiet Z s» before «BOT end» (quiet — run time without a kill, a manual cast, a level or a DM Roll).
## Step 0: Grease — the bot casts it with bot_grease_min_near (3) enemies within bot_grease_near_px (150).
## T-021 (D-041, prototype.md §4b): button 2 has a choice on level 3 — Misty Step / Web / Hold Person. Bot:
## `--key2=misty_step|web|hold_person`; --auto-cast: Web with bot_web_min_hits (3) enemies in its square,
## Hold Person whenever a humanoid is in reach (Misty Step — never, as before). Log:
## «BOT web restrained N burned|expired at T s» when a web is gone, «BOT hold target ID result
## paralyzed|saved|immune at T s»; the burning web damage is the source web_fire.
## T-023 (D-027, prototype.md §9): the run journal (RunJournal) — the results of the run on the game over and
## victory panels (run_summary), a row per run in user://runs.csv (written once when the scene leaves the
## tree: «play again», the window closed, the end of a bot run) and a row per choice in user://choices.csv.
## The journal writes only for the real game and the bot (the scene is the tree's main scene, not a test;
## a headless run without --bot — the smoke run — writes nothing). Damage by source is counted every run
## now (the results screen), overkill too (runs.csv, «BOT overkill …»). F3 — FPS, enemies alive, run time.

const LOCALES: PackedStringArray = ["en", "ru"]
const DAMAGE_NUMBER_SCRIPT: GDScript = preload("res://game/spells/damage_number.gd")
## Damage number appears this high above the enemy centre, px.
const DAMAGE_NUMBER_OFFSET: float = 20.0
## Bot «BOT cap hit» lines at most this often, s (T-020).
const CAP_LOG_SECONDS: float = 10.0
const XP_GEM_SCENE: PackedScene = preload("res://game/enemies/xp_gem.tscn")
const DEATH_BURST_SCRIPT: GDScript = preload("res://game/enemies/death_burst.gd")
const ENEMY_SINK_SCRIPT: GDScript = preload("res://game/enemies/enemy_sink.gd")
## Target time of each level from prototype.md §2, s (for the bot log only).
const LEVEL_TARGET_SECONDS: Dictionary[int, float] = {
	2: 20.0, 3: 45.0, 4: 75.0, 5: 110.0, 6: 150.0, 7: 195.0, 8: 240.0, 9: 285.0,
}

## Slow motion of a natural 20 on a cast (D-033: ×0.2 for 0.4 s of real time).
@export var natural_20_time_scale: float = 0.2
@export var natural_20_slow_seconds: float = 0.4
## Shakes by importance (T-015, looks): the natural 20 — the strongest (D-033: «взрыв, тряска»),
## Fireball — stronger than everything else, a hit on the hero — small and only from
## hurt_shake_min_damage damage up (T-015 step 1г: 4 px when damage ≥ 3).
@export var natural_20_shake_strength: float = 36.0
@export var natural_20_shake_seconds: float = 0.45
@export var fireball_shake_strength: float = 30.0
@export var fireball_shake_seconds: float = 0.5
@export var hurt_shake_strength: float = 4.0
@export var hurt_shake_seconds: float = 0.15
@export var hurt_shake_min_damage: int = 3
## Damage numbers on screen at most (T-015 step 2: ~30); older ones fade out early.
@export var max_damage_numbers: int = 30
## Looks-only shift of a damage number, px: ± x, ± y (numbers in a crowd do not stack).
@export var damage_number_jitter: Vector2 = Vector2(16.0, 8.0)
## A damage number keeps this far from the hero's edge, px (it must not cover the hero).
@export var damage_number_hero_gap: float = 14.0
## Ring of light around the hero on a new level (T-015 step 1к), looks.
@export var level_ring_color: Color = Color(1.0, 0.95, 0.65, 0.8)
@export var level_ring_radius: float = 120.0
@export var level_ring_seconds: float = 0.45
## Bot (T-016): presses 4 when at least this many enemies are on the wand line.
@export var bot_bolt_min_hits: int = 3
## Bot --auto-cast (T-019, task T-019 step 5): Lightning Bolt with this many enemies on its line …
@export var bot_line_min_hits: int = 3
## … Ice Storm with this many in its zone (T-020: no longer Grease).
@export var bot_zone_min_hits: int = 5
## Bot --auto-cast (T-020, task T-020 step 0): Grease with bot_grease_min_near enemies within
## bot_grease_near_px of the hero (by edge).
@export var bot_grease_min_near: int = 3
@export var bot_grease_near_px: float = 150.0
## Bot --auto-cast (T-021): Web with bot_web_min_hits enemies in the square it would cover.
@export var bot_web_min_hits: int = 3
## Sparkle of a picked crystal (T-015 step 1д), looks.
@export var gem_sparkle_color: Color = Color(0.7, 1.0, 1.0, 0.7)
@export var gem_sparkle_radius: float = 16.0
@export var gem_sparkle_seconds: float = 0.18

## Seed of this run's Dice (from the system time).
var run_seed: int = 0

var _game_over: bool = false
## The boss is dead: the run is won (T-010).
var _victory: bool = false
## The boss of this run (null before it comes) and the run time it came, s.
var _boss: BoneWarden = null
var _boss_spawned_at: float = 0.0
var _restarting: bool = false
## Bot mode: stand still, take the first card, print the log.
var bot_mode: bool = false
## Measuring flag --immortal: the hero loses no health (T-008).
var immortal: bool = false
## Measuring flag --collect-all: experience of a dead enemy counts at once (T-008).
var collect_all: bool = false
## Measuring flag --auto-cast: the bot casts its manual damage spells (T-013). Bot only.
var auto_cast: bool = false
## Subclass the bot takes on level 3 (T-013: --subclass=ruin|fate, default ruin).
var bot_subclass: String = "ruin"
## Item the bot takes from the chest (T-016: --item=wand|power, default wand).
var bot_item: String = HeroItems.WAND
## Spells the bot takes on buttons 1 and 3 (T-018: --key1=…, --key3=…; default — the first option).
var bot_spells: Dictionary[int, String] = {
	0: ManualCaster.BUTTON_SPELLS[0], 1: ManualCaster.BUTTON_SPELLS[1], 2: ManualCaster.BUTTON_SPELLS[2],
}
## Chromatic Orb element the bot picks on its card (T-019: --orb-element=…, default fire).
var bot_orb_element: String = ManualCaster.ORB_ELEMENTS[0]
## The level waiting for a spell choice before its cards; empty when none (T-018).
var _spell_entry: Dictionary = {}
## Result of the chest being identified now (T-016).
var _chest_result: ItemChest.Identify = ItemChest.Identify.FULL
## Chests touched while another choice was on screen: their DCs, opened after it (T-016).
var _chests_waiting: Array[int] = []
## Face of the scroll chest identification now (T-022, bot log).
var _scroll_face: int = 0
## The level waiting for the subclass choice before its cards; empty when none.
var _subclass_entry: Dictionary = {}
## Run time the elite came, s, per enemy (bot log).
var _elite_spawned_at: Dictionary[Enemy, float] = {}
## Levels waiting for their choice: {"level": int, "rewards": Array[Dictionary]}.
var _pending_levels: Array[Dictionary] = []
## Cards on screen now.
var _cards: Array[Dictionary] = []
## Experience dropped by dead enemies this run (bot log: dropped vs collected).
var _xp_dropped: int = 0
## Tempo stats of the run (T-020, bot log): kills (not totems), manual casts, the run time of the
## last event (kill, cast, level, DM Roll) and the longest quiet between events, s.
var tempo_kills: int = 0
var tempo_casts: int = 0
var _last_event_at: float = 0.0
var _longest_quiet: float = 0.0
## Run time of the last «BOT cap hit» line, s (at most one in cap_log_seconds); −INF — none yet.
var _cap_logged_at: float = -INF
## Damage of this run by source (T-014): bot mode only, printed at the end («BOT damage …»).
var damage_stats: DamageStats = DamageStats.new()
## Run time when this run started (after --start-at), s: the dps of damage_stats counts from here.
var _started_at: float = 0.0
## Run journal (T-023): results screen, runs.csv and choices.csv.
var journal: RunJournal = null
## The journal writes its files (the real game and the bot; tests turn it on with their own folder).
var journal_enabled: bool = false
## Real time the scene became ready (Time.get_ticks_msec): FPS warm-up of the journal.
var _ready_msec: int = 0
## Slow motion of a natural 20 is running (T-011).
var _slow_motion: bool = false
## Real-time timer of the slow motion in progress (a new natural 20 restarts it).
var _slow_timer: SceneTreeTimer = null
## Big effects by importance, F6 (T-015).
var feel: FeelDirector = null
## Damage numbers alive, oldest first (T-015: the cap).
var _damage_numbers: Array[DamageNumber] = []

@onready var _ground: Ground = $Ground
@onready var _player: Player = $Player
@onready var _spawner: Spawner = $Spawner
@onready var _dm_roll: DmRoll = $DmRoll
@onready var _attacks: Node2D = $Attacks
@onready var _enemy_attacks: Node2D = $EnemyAttacks
@onready var _pickups: Node2D = $Pickups
@onready var _effects: Node2D = $Effects
@onready var _hud: Hud = $Hud
@onready var _camera: ShakeCamera = $Player/Camera
@onready var _grey: ColorRect = $GreyLayer/Grey
@onready var _gold_effects: Node2D = $GoldLayer/GoldEffects


func _ready() -> void:
	feel = FeelDirector.new()
	feel.name = "FeelDirector"
	feel.camera = _camera
	add_child(feel)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	bot_mode = args.has("--bot")
	immortal = args.has("--immortal")
	collect_all = args.has("--collect-all")
	bot_subclass = subclass_from_args(args)
	auto_cast = bot_mode and args.has("--auto-cast")
	bot_item = item_from_args(args)
	for button: int in bot_spells:
		bot_spells[button] = spell_from_args(args, button)
	bot_orb_element = orb_element_from_args(args)
	if bot_mode and not Tempo.from_args(args).is_empty():
		Tempo.current = Tempo.from_args(args)
	_player.immortal = immortal
	run_seed = seed_from_args(args, new_run_seed())
	Dice.set_seed(run_seed)
	journal = RunJournal.new(run_seed, bot_mode)
	journal_enabled = get_parent() == get_tree().root and (bot_mode or DisplayServer.get_name() != "headless")
	_ready_msec = Time.get_ticks_msec()
	journal.note_dice_mode(dice_mode_id(ManualCaster.dice_mode))
	_player.global_position = Vector2.ZERO
	_ground.set_run_seed(run_seed)
	_ground.set_center(_player.global_position)
	_spawner.target = _player
	_spawner.attacks_parent = _enemy_attacks
	_spawner.enemy_spawned.connect(_on_enemy_spawned)
	_player.spell_caster.world = _attacks
	_player.health_changed.connect(_hud.set_health)
	_player.died.connect(_on_player_died)
	_hud.play_again_pressed.connect(play_again)
	_player.experience.changed.connect(_hud.set_experience)
	_player.leveled_up.connect(_on_player_leveled_up)
	_hud.level_up_panel.card_chosen.connect(_on_card_chosen)
	_hud.subclass_panel.subclass_chosen.connect(_on_subclass_chosen)
	_hud.spell_choice_panel.spell_chosen.connect(_on_spell_chosen)
	_player.subclass_chosen.connect(_hud.set_subclass)
	_player.reset_health()
	_hud.set_experience(0, _player.level, 0.0)
	_hud.set_time(_spawner.run_time)
	_player.manual_caster.effects = _effects
	_player.manual_caster.set_gold_layer(_gold_effects)
	_player.manual_caster.natural_20.connect(_on_natural_20)
	_player.manual_caster.natural_20.connect(journal.add_nat20.bind(RunJournal.NAT20_CAST))
	_player.manual_caster.exploded.connect(_on_exploded)
	_player.manual_caster.roll_started.connect(_on_roll_started)
	_player.manual_caster.thunderwave_released.connect(_on_thunderwave_released)
	_player.manual_caster.teleported.connect(_on_teleported)
	_player.manual_caster.burning_hands_released.connect(_on_burning_hands_released)
	_player.manual_caster.lightning_bolt_released.connect(_on_lightning_bolt_released)
	_player.manual_caster.orb_struck.connect(_on_orb_struck)
	_player.manual_caster.orb_leaped.connect(_on_orb_leaped)
	_player.manual_caster.ice_knife_released.connect(_on_ice_knife_released)
	_player.manual_caster.grease_created.connect(_on_grease_created)
	_player.manual_caster.web_created.connect(_on_web_created)
	_player.manual_caster.hold_cast.connect(_on_hold_cast)
	_player.manual_caster.hold_immune.connect(_on_hold_immune)
	_player.manual_caster.blast_released.connect(_on_blast_released)
	_player.hurt.connect(_on_player_hurt)
	_hud.cast_bar.bind(_player.manual_caster)
	var items: HeroItems = _player.items
	items.effects = _effects
	items.set_gold_layer(_gold_effects)
	items.bolt_fired.connect(_on_bolt_fired)
	items.last_charge_roll_started.connect(_on_roll_started)
	items.last_charge_rolled.connect(_on_last_charge_rolled)
	items.item_crumbled.connect(_on_item_crumbled)
	items.natural_20.connect(_on_natural_20)
	items.charges_regained.connect(_on_charges_regained)
	_hud.cast_bar.item_bar.bind(items)
	_hud.item_panel.items_chosen.connect(_on_items_chosen)
	_hud.scroll_panel.scroll_chosen.connect(_on_scroll_chosen)
	_dm_roll.spawner = _spawner
	_dm_roll.slots = _player.spell_slots
	_dm_roll.rolled.connect(_on_dm_rolled)
	_hud.dm_roll_banner.bind(_dm_roll)
	var start_at: float = start_at_from_args(args)
	if start_at > 0.0:
		_spawner.skip_to(start_at)
	_started_at = _spawner.run_time
	_last_event_at = _spawner.run_time
	_spawner.cap_hit.connect(_on_cap_hit)
	_player.manual_caster.spell_cast.connect(_on_manual_spell_cast)
	apply_tempo()
	if bot_mode:
		print("BOT start seed=%d immortal=%s collect_all=%s subclass=%s auto_cast=%s key1=%s orb_element=%s key2=%s key3=%s tempo=%s" % [
			run_seed, str(immortal), str(collect_all), bot_subclass, str(auto_cast), bot_spells[0], bot_orb_element,
			bot_spells[1], bot_spells[2], Tempo.current,
		])
	open_start_choice()


func _process(_delta: float) -> void:
	_ground.set_center(_player.global_position)
	_hud.set_time(_spawner.run_time)
	var fps: float = Engine.get_frames_per_second()
	if not is_run_over():
		journal.note_fps(fps, (Time.get_ticks_msec() - _ready_msec) / 1000.0)
	if Hud.debug_overlay_on:
		_hud.set_debug_stats(roundi(fps), _spawner.alive_count(), _spawner.run_time)


func _physics_process(_delta: float) -> void:
	if auto_cast and not get_tree().paused and not is_run_over():
		bot_auto_cast()
	if bot_mode and HeroItems.enabled() and not get_tree().paused and not is_run_over():
		bot_use_item()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_language"):
		toggle_language()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_dice_mode"):
		toggle_dice_mode()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_shake"):
		toggle_shake()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_tempo"):
		toggle_tempo()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"toggle_debug_overlay"):
		toggle_debug_overlay()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"debug_learn_spell") and not get_tree().paused:
		_player.spell_caster.learn_next_debug()
		get_viewport().set_input_as_handled()
	elif is_run_over() and event.is_action_pressed(&"play_again"):
		get_viewport().set_input_as_handled()
		play_again()


## Seed from the system time, milliseconds (T-003: new seed every run).
static func new_run_seed() -> int:
	return int(Time.get_unix_time_from_system() * 1000.0)


## --seed=N from the user arguments, otherwise fallback.
static func seed_from_args(args: PackedStringArray, fallback: int) -> int:
	for arg: String in args:
		if arg.begins_with("--seed=") and arg.trim_prefix("--seed=").is_valid_int():
			return arg.trim_prefix("--seed=").to_int()
	return fallback


## Bot --auto-cast (T-013): Thunderwave (button 1) when an enemy touches its circle, Fireball
## (button 3) when it has a target; only with a ready slot. Returns the buttons cast this frame.
## T-018: Burning Hands when an enemy touches its cone (standing — towards the nearest enemy).
## T-019: Lightning Bolt with bot_line_min_hits on its line; Grease and Ice Storm with bot_zone_min_hits
## in their zone; Chromatic Orb, Ice Knife, Fireball, Vitriolic Sphere whenever they have a target.
func bot_auto_cast() -> Array[int]:
	var caster: ManualCaster = _player.manual_caster
	var cast: Array[int] = []
	for button: int in [0, 1, 2]:
		if not caster.is_unlocked(button) or caster.is_rolling():
			continue
		if caster.slots.current(ManualCaster.circle_of(button)) < 1:
			continue
		if not bot_has_target(caster.spell_of(button)):
			continue
		if caster.try_cast(button) == ManualCaster.Result.CAST:
			cast.append(button)
	return cast


## True when a manual damage spell would hit something now (bot --auto-cast).
func bot_has_target(id: String) -> bool:
	var caster: ManualCaster = _player.manual_caster
	var at: Vector2 = _player.global_position
	match id:
		"thunderwave":
			return not caster.enemies_in_radius(at, _player.spell_caster.radius_for(id)).is_empty()
		"burning_hands":
			return not caster.enemies_in_cone(at, caster.cone_direction(), _player.spell_caster.radius_for(id),
				ManualCaster.cone_half_angle(id)).is_empty()
		"fireball", "vitriolic_sphere":
			return caster.area_target(id, at) != null
		"lightning_bolt":
			return caster.bolt_line_targets(at).size() >= bot_line_min_hits
		"ice_storm":
			var target: Enemy = caster.area_target(id, at)
			return target != null and caster.enemies_in_radius(target.global_position,
				_player.spell_caster.radius_for(id)).size() >= bot_zone_min_hits
		"grease":
			return caster.enemies_in_radius(at, bot_grease_near_px).size() >= bot_grease_min_near
		"chromatic_orb", "ice_knife":
			return caster.has_target(id, at)
		"web":
			return caster.web_targets(at).size() >= bot_web_min_hits
		"hold_person":
			return caster.hold_target(at) != null
	return false


## --orb-element=ID from the user arguments (T-019, bot): a Chromatic Orb element, otherwise fire.
static func orb_element_from_args(args: PackedStringArray) -> String:
	var prefix: String = "--orb-element="
	for arg: String in args:
		if arg.begins_with(prefix):
			var element: String = arg.trim_prefix(prefix)
			if ManualCaster.ORB_ELEMENTS.has(element):
				return element
			push_warning("Main: unknown %s'%s', using %s" % [prefix, element, ManualCaster.ORB_ELEMENTS[0]])
	return ManualCaster.ORB_ELEMENTS[0]


## --key1=ID / --key2=ID / --key3=ID from the user arguments (T-018, T-021, bot): an option of that
## button (0, 1 or 2), otherwise its first option.
static func spell_from_args(args: PackedStringArray, button: int) -> String:
	var options: PackedStringArray = ManualCaster.options(button)
	var prefix: String = "--key%d=" % (button + 1)
	for arg: String in args:
		if arg.begins_with(prefix):
			var id: String = arg.trim_prefix(prefix)
			if options.has(id):
				return id
			push_warning("Main: unknown %s'%s', using %s" % [prefix, id, options[0]])
	return options[0]


## Bot (T-016): presses 4 when the wand line has bot_bolt_min_hits enemies or more and the wand
## is ready. Returns true when it used the wand this frame.
func bot_use_item() -> bool:
	var items: HeroItems = _player.items
	if not items.has_item(HeroItems.WAND) or items.charges(HeroItems.WAND) < 1:
		return false
	if items.cooldown_left() > 0.0 or items.is_rolling():
		return false
	if items.wand_line_targets(_player.global_position).size() < bot_bolt_min_hits:
		return false
	return items.try_use() == HeroItems.Result.USED


## --item=wand|power from the user arguments (T-016, bot): the item id, otherwise the wand.
static func item_from_args(args: PackedStringArray) -> String:
	const NAMES: Dictionary[String, String] = {"wand": HeroItems.WAND, "power": HeroItems.STAFF}
	for arg: String in args:
		if arg.begins_with("--item="):
			var item_name: String = arg.trim_prefix("--item=")
			if NAMES.has(item_name):
				return NAMES[item_name]
			push_warning("Main: unknown --item '%s', using wand" % item_name)
	return HeroItems.WAND


## --subclass=ID from the user arguments (T-013, bot): a known subclass id, otherwise "ruin".
static func subclass_from_args(args: PackedStringArray) -> String:
	for arg: String in args:
		if arg.begins_with("--subclass="):
			var id: String = arg.trim_prefix("--subclass=")
			if Player.SUBCLASSES.has(id):
				return id
			push_warning("Main: unknown --subclass '%s', using ruin" % id)
	return "ruin"


## --start-at=SECONDS from the user arguments (debug: start later in the run), otherwise 0.
static func start_at_from_args(args: PackedStringArray) -> float:
	for arg: String in args:
		if arg.begins_with("--start-at=") and arg.trim_prefix("--start-at=").is_valid_float():
			return arg.trim_prefix("--start-at=").to_float()
	return 0.0


## Switches between English and Russian.
func toggle_language() -> void:
	var is_russian: bool = TranslationServer.get_locale().begins_with("ru")
	TranslationServer.set_locale(LOCALES[0] if is_russian else LOCALES[1])


## F2: switches the cast die mode and shows its name for 2 s (T-006, prototype.md §5).
func toggle_dice_mode() -> ManualCaster.DiceMode:
	var mode: ManualCaster.DiceMode = _player.manual_caster.toggle_dice_mode()
	_hud.show_dice_mode(mode)
	journal.note_dice_mode(dice_mode_id(mode))
	return mode


## Cast die mode in the journal: up_only, both_ways (T-023).
static func dice_mode_id(mode: ManualCaster.DiceMode) -> String:
	return str(ManualCaster.DiceMode.keys()[mode]).to_lower()


## F3 (T-023): the overlay with FPS, enemies alive and the run time on / off. Returns the new state.
func toggle_debug_overlay() -> bool:
	_hud.set_debug_overlay(not Hud.debug_overlay_on)
	if Hud.debug_overlay_on:
		_hud.set_debug_stats(roundi(Engine.get_frames_per_second()), _spawner.alive_count(), _spawner.run_time)
	return Hud.debug_overlay_on


## F6: screen shake on / off, the notice shows for 2 s (T-015). Returns the new state.
func toggle_shake() -> bool:
	var enabled: bool = feel.toggle_shake()
	_hud.show_shake_setting(enabled)
	return enabled


## F7: the next tempo mode at once, the plaque «Tempo: …» for 1.5 s (T-020). Returns the new mode.
func toggle_tempo() -> String:
	Tempo.current = Tempo.next(Tempo.current)
	apply_tempo()
	_hud.show_tempo(Tempo.current)
	if bot_mode:
		print("BOT tempo set %s at %.1f s" % [Tempo.current, _spawner.run_time])
	return Tempo.current


## Applies Tempo.current to the spawner (stream ×k) and the hero (slot 1, magnet, thresholds) (T-020).
func apply_tempo() -> void:
	_spawner.set_tempo_multiplier(Tempo.spawn_multiplier(Tempo.current))
	_player.apply_tempo(Tempo.current)
	_hud.set_tempo(Tempo.current)
	if journal != null:
		journal.note_tempo(Tempo.current)


## A kill, a manual cast, a level or a DM Roll (T-020): the quiet since the last one ends.
func mark_tempo_event() -> void:
	_longest_quiet = maxf(_longest_quiet, _spawner.run_time - _last_event_at)
	_last_event_at = _spawner.run_time


## Longest run time without a tempo event so far, s (the quiet going on now counts too).
func longest_quiet() -> float:
	return maxf(_longest_quiet, _spawner.run_time - _last_event_at)


## The tempo line of the bot log (T-020): kills and manual casts per minute of run, the longest quiet.
func tempo_log_line() -> String:
	var minutes: float = maxf((_spawner.run_time - _started_at) / 60.0, 1.0 / 60.0)
	return "BOT tempo kills per min %.1f casts per min %.1f longest quiet %.1f s" % [
		tempo_kills / minutes, tempo_casts / minutes, longest_quiet(),
	]


func _on_manual_spell_cast(_id: String) -> void:
	tempo_casts += 1
	mark_tempo_event()


## The 150 cap refused a stream enemy (T-020): «BOT cap hit at T s», at most once in CAP_LOG_SECONDS.
func _on_cap_hit() -> void:
	if bot_mode and _spawner.run_time - _cap_logged_at >= CAP_LOG_SECONDS:
		_cap_logged_at = _spawner.run_time
		print("BOT cap hit at %.1f s" % _spawner.run_time)


## Plays a sound of the autoload Sound (T-011). Returns true when a voice started.
func play_sound(id: StringName) -> bool:
	return Sound.play(id)


## Natural 20 on a cast (D-033): time ×natural_20_time_scale and a grey world for
## natural_20_slow_seconds of real time (the timer ignores the time scale and the pause).
## A natural 20 during the slow motion starts it again.
func start_slow_motion() -> void:
	_slow_motion = true
	feel.begin_natural_20()
	Engine.time_scale = natural_20_time_scale
	_grey.visible = true
	_slow_timer = get_tree().create_timer(natural_20_slow_seconds, true, false, true)
	_slow_timer.timeout.connect(_on_slow_timer_timeout.bind(_slow_timer))


func is_slow_motion() -> bool:
	return _slow_motion


func is_world_grey() -> bool:
	return _grey.visible


func _on_slow_timer_timeout(timer: SceneTreeTimer) -> void:
	if timer == _slow_timer:
		end_slow_motion()


## Time snaps back: colour returns, flash, shake and the natural 20 sound («взрыв», D-033).
func end_slow_motion() -> void:
	if not _slow_motion:
		return
	_slow_motion = false
	_slow_timer = null
	Engine.time_scale = 1.0
	_grey.visible = false
	feel.end_natural_20()
	_hud.flash()
	feel.request_shake(FeelDirector.Level.MAJOR, natural_20_shake_strength, natural_20_shake_seconds)
	play_sound(&"natural_20")


func _on_natural_20() -> void:
	start_slow_motion()


## T-012: on a natural 20 only the natural 20 sound plays (end_slow_motion), not the spell's.
func _on_exploded(_center: Vector2, _radius: float, natural_20: bool) -> void:
	feel.request_shake(FeelDirector.Level.MAJOR, fireball_shake_strength, fireball_shake_seconds)
	if not natural_20:
		play_sound(&"fireball")


func _on_roll_started(_spell_id: String) -> void:
	play_sound(&"cast_roll")


func _on_thunderwave_released(_center: Vector2, _radius: float, natural_20: bool) -> void:
	if not natural_20:
		play_sound(&"thunderwave")


func _on_teleported(_from: Vector2, _to: Vector2) -> void:
	play_sound(&"teleport")


## T-018: medium sounds (not louder than Fireball); a natural 20 has only its own sound.
func _on_burning_hands_released(_origin: Vector2, _direction: Vector2, natural_20: bool) -> void:
	if not natural_20:
		play_sound(&"burning_hands")


func _on_lightning_bolt_released(_from: Vector2, _to: Vector2, natural_20: bool) -> void:
	if not natural_20:
		play_sound(&"lightning_bolt")


## T-019: sounds of the new spells (key 1 — medium, key 3 — loud and a Fireball shake).
func _on_orb_struck(_target: Enemy, _faces: PackedInt32Array, _amount: int, natural_20: bool) -> void:
	if not natural_20:
		play_sound(&"chromatic_orb")


func _on_orb_leaped(_from: Vector2, _to: Enemy) -> void:
	if bot_mode:
		print("BOT orb leap at %.1f s" % _spawner.run_time)


func _on_ice_knife_released(_center: Vector2, natural_20: bool) -> void:
	if not natural_20:
		play_sound(&"ice_knife")


func _on_grease_created(_pool: GreasePool) -> void:
	play_sound(&"grease")


## T-021: Web — the Grease sound (no new sound file); a burning web — the Burning Hands one. Bot: a line
## when it is gone.
func _on_web_created(web: WebPool) -> void:
	play_sound(&"grease")
	web.ignited.connect(func(_web: WebPool) -> void: play_sound(&"burning_hands"))
	web.finished.connect(_on_web_finished)


func _on_web_finished(_web: WebPool, burned: bool, restrained: int) -> void:
	if bot_mode:
		print("BOT web restrained %d %s at %.1f s" % [restrained, "burned" if burned else "expired",
			_spawner.run_time])


## T-021: Hold Person — the teleport sound, lower (no new sound file).
func _on_hold_cast(target: Enemy, saved: bool) -> void:
	play_sound(&"teleport")
	if bot_mode:
		print("BOT hold target %s result %s at %.1f s" % [target.enemy_id, "saved" if saved else "paralyzed",
			_spawner.run_time])


func _on_hold_immune(enemy: Enemy) -> void:
	if bot_mode:
		print("BOT hold target %s result immune at %.1f s" % [enemy.enemy_id if enemy != null else "none",
			_spawner.run_time])


func _on_blast_released(spell_id: String, _center: Vector2, _radius: float, natural_20: bool) -> void:
	feel.request_shake(FeelDirector.Level.MAJOR, fireball_shake_strength, fireball_shake_seconds)
	if not natural_20:
		play_sound(StringName(spell_id))


## The hero's health is already lower here (Player.take_damage emits hurt after the change).
func _on_player_hurt(amount: int) -> void:
	_hud.hurt_edges()
	if amount >= hurt_shake_min_damage:
		feel.request_shake(FeelDirector.Level.MINOR, hurt_shake_strength, hurt_shake_seconds)
	if not _player.is_dead():
		play_sound(&"hero_hurt")


func is_game_over() -> bool:
	return _game_over


func is_victory() -> bool:
	return _victory


## Death or victory: «Play again» (R / Enter) starts a new run.
func is_run_over() -> bool:
	return _game_over or _victory


## Starts a new run: reloads the main scene (new seed, full health, timer 0:00).
func play_again() -> void:
	if _restarting:
		return
	_restarting = true
	journal.note_replay(Time.get_ticks_msec())
	get_tree().reload_current_scene()


## Shows a damage number over a point (T-004); synergy — orange (T-007).
## T-010: blocked — a hit the boss shield took, a grey «0».
## T-015: a small looks-only shift (Dice.looks_float_range), kept off the hero; above
## max_damage_numbers the oldest numbers fade out early.
func show_damage_number(at: Vector2, amount: int, is_crit: bool, is_synergy: bool = false, is_blocked: bool = false) -> DamageNumber:
	var number: DamageNumber = DAMAGE_NUMBER_SCRIPT.new() as DamageNumber
	var shift: Vector2 = Vector2(Dice.looks_float_range(-damage_number_jitter.x, damage_number_jitter.x),
		Dice.looks_float_range(-damage_number_jitter.y, damage_number_jitter.y))
	number.position = damage_number_spot(at + Vector2(0.0, -DAMAGE_NUMBER_OFFSET) + shift)
	number.setup(amount, is_crit, is_synergy, is_blocked)
	_effects.add_child(number)
	_track_damage_number(number)
	return number


## Where a damage number goes: the point, moved out of the hero's circle (+ gap) when inside it.
func damage_number_spot(point: Vector2) -> Vector2:
	var hero: Vector2 = _player.global_position
	var clear: float = _player.radius + damage_number_hero_gap
	var away: Vector2 = point - hero
	if away.length() >= clear:
		return point
	if away.is_zero_approx():
		away = Vector2.UP
	return hero + away.normalized() * clear


## Damage numbers still counting towards the cap (not fading early).
## Also drops the numbers already gone from the list (freed ones too: no typed access to them).
func damage_numbers_shown() -> int:
	var alive: Array[DamageNumber] = []
	var shown: int = 0
	for i: int in _damage_numbers.size():
		var item: Variant = _damage_numbers[i]
		if not is_instance_valid(item):
			continue
		var number: DamageNumber = item as DamageNumber
		if number.is_queued_for_deletion():
			continue
		alive.append(number)
		if not number.is_hurried():
			shown += 1
	_damage_numbers = alive
	return shown


func _track_damage_number(number: DamageNumber) -> void:
	_damage_numbers.append(number)
	var shown: int = damage_numbers_shown()
	for old: DamageNumber in _damage_numbers:
		if shown <= max_damage_numbers:
			break
		if not old.is_hurried():
			old.hurry()
			shown -= 1


## Drops an experience crystal with the enemy's xp at a point (T-005). Returns it (for tests).
## Added deferred: enemies die inside physics callbacks, where a new Area2D cannot be added.
## With --collect-all (T-008) the experience is added at once and no crystal drops (null).
## T-009: during Golden Hour the crystal carries amount × the DM Roll xp multiplier (×2).
func drop_xp_gem(at: Vector2, amount: int) -> XpGem:
	if amount <= 0:
		return null
	amount = roundi(amount * _dm_roll.xp_multiplier)
	_xp_dropped += amount
	if collect_all:
		_player.add_xp.call_deferred(amount)
		return null
	var gem: XpGem = XP_GEM_SCENE.instantiate() as XpGem
	gem.collected.connect(_on_gem_collected.bind(gem))
	gem.amount = amount
	gem.target = _player
	gem.position = at
	_pickups.add_child.call_deferred(gem)
	return gem


func _on_gem_collected(_amount: int, gem: XpGem) -> void:
	play_sound(&"gem_pickup")
	spawn_ring(gem.global_position, gem.radius, gem_sparkle_radius, gem_sparkle_color, gem_sparkle_seconds)


## A short ring effect on the Effects layer (T-015: crystal sparkle, level ring). always — it also
## plays while the game is paused (the level ring under the cards). Returns it (for tests).
func spawn_ring(at: Vector2, from: float, to: float, color: Color, seconds: float, always: bool = false) -> FadeRing:
	var ring: FadeRing = FadeRing.new()
	ring.radius_from = from
	ring.radius_to = to
	ring.color = color
	ring.width = 4.0
	ring.duration = seconds
	if always:
		ring.process_mode = Node.PROCESS_MODE_ALWAYS
	ring.position = at
	_effects.add_child.call_deferred(ring)
	return ring


## The dead enemy sinks: its circle shrinks to 0.6 and fades (T-015 step 1в). Returns it (tests).
func spawn_enemy_sink(enemy: Enemy) -> EnemySink:
	var sink: EnemySink = ENEMY_SINK_SCRIPT.new() as EnemySink
	sink.position = enemy.global_position
	sink.setup(enemy.radius, enemy.body_color, enemy.shape == Enemy.Shape.OVAL, enemy.facing_angle())
	_effects.add_child.call_deferred(sink)
	return sink


## Burst of particles in the enemy colour where it died (T-011). Returns it (for tests).
## Added deferred: enemies die inside physics callbacks.
func spawn_death_burst(at: Vector2, color: Color, enemy_radius: float) -> DeathBurst:
	var burst: DeathBurst = DEATH_BURST_SCRIPT.new() as DeathBurst
	burst.position = at
	burst.setup(color, enemy_radius)
	_effects.add_child.call_deferred(burst)
	return burst


func is_choosing_level() -> bool:
	return _hud.level_up_panel.is_open() or _hud.subclass_panel.is_open() or _hud.item_panel.is_open() \
		or _hud.spell_choice_panel.is_open() or _hud.scroll_panel.is_open()


func is_choosing_spell() -> bool:
	return _hud.spell_choice_panel.is_open()


func is_choosing_item() -> bool:
	return _hud.item_panel.is_open()


func is_choosing_scroll() -> bool:
	return _hud.scroll_panel.is_open()


func is_choosing_subclass() -> bool:
	return _hud.subclass_panel.is_open()


## Cards on screen now (for tests).
func current_cards() -> Array[Dictionary]:
	return _cards.duplicate()


## Shows the next waiting level: pauses the game and opens the cards. Without cards (nothing
## left to learn or upgrade) the level is skipped; when no level waits, the game goes on.
func _show_next_level() -> void:
	while not _pending_levels.is_empty():
		var next: Dictionary = _pending_levels.pop_front()
		if next["level"] == Player.SUBCLASS_LEVEL and _player.needs_subclass():
			_open_subclass_choice(next)
			return
		var button: int = _player.manual_caster.next_choice_button(next["level"])
		if button >= 0:
			_open_spell_choice(next, button)
			return
		if not next.get("cards", true):
			continue  # the start of the run: a spell choice without level cards (T-018)
		_cards = LevelUpChoices.roll(_player.spell_caster, next["level"])
		if _cards.is_empty():
			continue
		get_tree().paused = true
		journal.offer(RunJournal.KIND_CARD, next["level"], _spawner.run_time, card_ids(_cards))
		_hud.level_up_panel.open(next["level"], _cards, next["rewards"], _player.spell_caster)
		if bot_mode:
			_log_bot_level(next["level"], next["rewards"])
			_hud.level_up_panel.choose.call_deferred(0)
		return
	_cards = []
	if not _chests_waiting.is_empty():
		_open_chest_now(_chests_waiting.pop_front())
		return
	get_tree().paused = false


## Subclass choice of level 3 (T-013): pauses the game; its cards come after the choice.
func _open_subclass_choice(entry: Dictionary) -> void:
	_subclass_entry = entry
	_cards = []
	get_tree().paused = true
	journal.offer(RunJournal.KIND_SUBCLASS, entry["level"], _spawner.run_time, Player.SUBCLASSES)
	_hud.subclass_panel.open(entry["level"], Player.SUBCLASSES)
	if bot_mode:
		_hud.subclass_panel.choose.call_deferred(Player.SUBCLASSES.find(bot_subclass))


func _on_subclass_chosen(id: String) -> void:
	journal.take(RunJournal.KIND_SUBCLASS, id, journal_enabled)
	var reward: Dictionary = _player.choose_subclass(id)
	var entry: Dictionary = _subclass_entry
	_subclass_entry = {}
	if entry.is_empty():
		return
	if not reward.is_empty():
		(entry["rewards"] as Array).push_front(reward)
	if bot_mode:
		print("BOT subclass %s at %.1f s" % [id, _spawner.run_time])
	_pending_levels.push_front(entry)
	_show_next_level()


## Start of the run (T-018): the choice of button 1 before the game goes on. Returns true when
## a choice opened.
func open_start_choice() -> bool:
	if _player.manual_caster.next_choice_button(_player.level) < 0:
		return false
	var rewards: Array[Dictionary] = []
	_pending_levels.push_front({"level": _player.level, "rewards": rewards, "cards": false})
	_show_next_level()
	return true


## Spell choice of a button (T-018): pauses the game; the cards of the level come after it.
func _open_spell_choice(entry: Dictionary, button: int) -> void:
	_spell_entry = entry
	_cards = []
	get_tree().paused = true
	journal.offer(RunJournal.KIND_SPELL, entry["level"], _spawner.run_time, ManualCaster.options(button))
	_hud.spell_choice_panel.open(entry["level"], button, ManualCaster.options(button))
	if bot_mode:
		var index: int = maxi(ManualCaster.options(button).find(bot_spells.get(button, "")), 0)
		_hud.spell_choice_panel.set_element(bot_orb_element)
		_hud.spell_choice_panel.choose.call_deferred(index)


func _on_spell_chosen(button: int, id: String) -> void:
	if id == "chromatic_orb":
		_player.manual_caster.set_orb_element(_hud.spell_choice_panel.element())
	_player.manual_caster.choose_spell(button, id)
	journal.take(RunJournal.KIND_SPELL, spell_text(id), journal_enabled)
	var entry: Dictionary = _spell_entry
	_spell_entry = {}
	if bot_mode:
		var element: String = " element %s" % _player.manual_caster.orb_element if id == "chromatic_orb" else ""
		print("BOT spell choice key %d %s%s at %.1f s" % [button + 1, id, element, _spawner.run_time])
	if entry.is_empty():
		return
	(entry["rewards"] as Array).append({
		"key": "UI_REWARD_SPELL", "args": ["SPELL_%s_NAME" % id.to_upper()], "tr_args": true,
	})
	_pending_levels.push_front(entry)
	_show_next_level()


## Cards as journal texts: «fire_bolt:new», «fireball:dice» (T-023, as in «BOT level …»).
static func card_ids(cards: Array[Dictionary]) -> PackedStringArray:
	var ids: PackedStringArray = []
	for card: Dictionary in cards:
		ids.append("%s:%s" % [card["spell_id"], card.get("upgrade", "new")])
	return ids


## A spell as a journal text: «chromatic_orb:fire» with the element of the orb, else the id (T-023).
func spell_text(id: String) -> String:
	return "%s:%s" % [id, _player.manual_caster.orb_element] if id == SpellChoicePanel.ORB_ID else id


## A scroll as a journal text: «2:web» — the button 1–3 and the spell (T-023).
func scroll_text(button: int, id: String) -> String:
	return "%d:%s" % [button + 1, spell_text(id)]


func _log_bot_level(level: int, rewards: Array[Dictionary]) -> void:
	var card_names: PackedStringArray = []
	for card: Dictionary in _cards:
		card_names.append("%s:%s" % [card["spell_id"], card.get("upgrade", "new")])
	print("BOT level %d at %.1f s (target %.0f s) hp %d/%d cards [%s] rewards %d" % [
		level, _spawner.run_time, LEVEL_TARGET_SECONDS.get(level, -1.0),
		_player.health, _player.max_health, ", ".join(card_names), rewards.size(),
	])


func _on_player_leveled_up(level: int, rewards: Array[Dictionary]) -> void:
	if is_run_over():
		return
	play_sound(&"level_up")
	spawn_ring(_player.global_position, _player.radius, level_ring_radius, level_ring_color, level_ring_seconds, true)
	_pending_levels.append({"level": level, "rewards": rewards})
	mark_tempo_event()
	if not is_choosing_level():
		_show_next_level()


func _on_card_chosen(index: int) -> void:
	if index >= 0 and index < _cards.size():
		LevelUpChoices.apply(_cards[index], _player.spell_caster)
		journal.take(RunJournal.KIND_CARD, card_ids([_cards[index]])[0], journal_enabled)
	if _victory:
		return  # the won run stays paused
	_show_next_level()


func _on_dm_rolled(face: int, event_id: String) -> void:
	play_sound(&"dm_roll")
	mark_tempo_event()
	if Dice.is_nat20(face):
		journal.add_nat20(RunJournal.NAT20_DM_ROLL)
	if bot_mode:
		print("BOT dm roll %d %s at %.1f s" % [face, event_id, _spawner.run_time])
	_player.items.regain_on_dm_roll()


# --- Ogre chest and magic items (T-016) -------------------------------------------------------

## Drops the ogre chest at a point (added deferred: enemies die inside physics callbacks).
## The bot takes it at once (it stands still). Returns it (for tests).
## T-022: the chest is back — with spell scrolls while items are off (D-040), with items when they are on.
func drop_chest(at: Vector2) -> ItemChest:
	var chest: ItemChest = ItemChest.new()
	chest.target = _player
	chest.position = at
	chest.touched.connect(_on_chest_touched)
	_pickups.add_child.call_deferred(chest)
	if bot_mode:
		chest.open.call_deferred()
	return chest


func _on_chest_touched(chest: ItemChest) -> void:
	open_chest(chest.identify_dc)


## The hero opened a chest: pause and identification now, or after the choice on screen.
func open_chest(dc: int) -> void:
	if is_run_over():
		return
	if is_choosing_level():
		_chests_waiting.append(dc)
		return
	_open_chest_now(dc)


func _open_chest_now(dc: int) -> void:
	if not HeroItems.enabled():
		_open_scroll_chest(dc)
		return
	var face: int = Dice.d20()
	var modifier: int = _player.intelligence_modifier()
	_chest_result = ItemChest.identify(face, modifier, dc)
	get_tree().paused = true
	play_sound(&"cast_roll")
	_hud.item_panel.open(face, modifier, dc, _chest_result, PackedStringArray(Data.items.keys()))
	if bot_mode:
		print("BOT chest roll %d result %s at %.1f s" % [
			face, ItemChest.result_name(_chest_result), _spawner.run_time,
		])
		_bot_choose_item.call_deferred()


func _bot_choose_item() -> void:
	var ids: PackedStringArray = PackedStringArray(Data.items.keys())
	_hud.item_panel.show_choice()
	_hud.item_panel.choose(maxi(ids.find(bot_item), 0))


func _on_items_chosen(ids: PackedStringArray) -> void:
	var half: bool = _chest_result == ItemChest.Identify.HALF
	for id: String in ids:
		var charges: int = _player.items.add_item(id, half)
		if bot_mode:
			print("BOT item chosen %s charges %d/%d at %.1f s" % [
				id, charges, HeroItems.max_charges(id), _spawner.run_time,
			])
	_show_next_level()
	if _chest_result == ItemChest.Identify.BOTH and not get_tree().paused:
		start_slow_motion()  # D-033: the same golden world as a natural 20 on a cast


## Scroll chest (T-022): identification d20 + INT vs DC, two scrolls the hero does not have; on 1–5 the
## random one is drawn now. No scroll to offer — the chest is empty and the game goes on.
func _open_scroll_chest(dc: int) -> void:
	var caster: ManualCaster = _player.manual_caster
	var scrolls: Array[Dictionary] = SpellScroll.draw(SpellScroll.offers(caster))
	if scrolls.is_empty():
		_show_next_level()
		return
	_scroll_face = Dice.d20()
	if Dice.is_nat20(_scroll_face):
		journal.add_nat20(RunJournal.NAT20_CHEST)
	var offered: PackedStringArray = []
	for scroll: Dictionary in scrolls:
		offered.append("%d:%s" % [int(scroll["button"]) + 1, scroll["id"]])
	journal.offer(RunJournal.KIND_SCROLL, _player.level, _spawner.run_time, offered)
	var modifier: int = _player.intelligence_modifier()
	_chest_result = ItemChest.identify(_scroll_face, modifier, dc)
	var half_index: int = Dice.roll(1, scrolls.size()) - 1 if _chest_result == ItemChest.Identify.HALF else -1
	get_tree().paused = true
	play_sound(&"cast_roll")
	_hud.scroll_panel.open_scrolls(_scroll_face, modifier, dc, _chest_result, scrolls, half_index, caster.button_spells)
	if bot_mode:
		_bot_choose_scroll.call_deferred()


## Bot: skips the spin and takes the first scroll (on 1–5 — the random one); the orb element of --orb-element.
func _bot_choose_scroll() -> void:
	_hud.scroll_panel.show_choice()
	_hud.scroll_panel.set_element(bot_orb_element)
	_hud.scroll_panel.choose(0)


## The scroll replaces the spell on its button (slots stay); on a natural 20 all slots refill and the
## golden world starts when the game goes on.
func _on_scroll_chosen(button: int, id: String) -> void:
	if id == SpellChoicePanel.ORB_ID:
		_player.manual_caster.set_orb_element(_hud.scroll_panel.element())  # T-023: ← / → on the scroll card
	var old: String = _player.manual_caster.replace_spell(button, id)
	journal.take(RunJournal.KIND_SCROLL, scroll_text(button, id), journal_enabled)
	if bot_mode:
		print("BOT scroll roll %d key %d %s -> %s at %.1f s" % [_scroll_face, button + 1, old, spell_text(id),
			_spawner.run_time])
	var gold: bool = _chest_result == ItemChest.Identify.BOTH
	if gold:
		_player.spell_slots.refill_all()
	_hud.cast_bar.refresh()
	_show_next_level()
	if gold and not get_tree().paused:
		start_slow_motion()  # D-033: the same golden world as a natural 20 on a cast


## T-012 tiers: the Lightning Bolt is medium (not louder than Fireball).
func _on_bolt_fired(_from: Vector2, _to: Vector2, hits: int) -> void:
	play_sound(&"lightning_bolt")
	if bot_mode:
		print("BOT item wand bolt hits %d at %.1f s" % [hits, _spawner.run_time])


func _on_last_charge_rolled(id: String, face: int) -> void:
	if bot_mode:
		print("BOT item last charge roll %d %s at %.1f s" % [face, id, _spawner.run_time])


func _on_item_crumbled(id: String, _at: Vector2) -> void:
	play_sound(&"item_crumble")
	if bot_mode:
		print("BOT item crumbled %s at %.1f s" % [id, _spawner.run_time])


func _on_charges_regained(id: String, added: int) -> void:
	if bot_mode:
		print("BOT item regain %s +%d now %d at %.1f s" % [
			id, added, _player.items.charges(id), _spawner.run_time,
		])


func _on_enemy_spawned(enemy: Enemy) -> void:
	enemy.damaged.connect(_on_enemy_damaged)
	enemy.died.connect(_on_enemy_died)
	if enemy.has_fortitude():
		enemy.fortitude_checked.connect(_on_fortitude_checked)
	damage_stats.watch(enemy)  # T-023: every run (the results screen), not only the bot
	if enemy.role == "elite":
		play_sound(&"ogre_spawn")
		_hud.show_elite_incoming()
		_elite_spawned_at[enemy] = _spawner.run_time
		if bot_mode:
			print("BOT elite %s spawned at %.1f s hp %.0f" % [enemy.enemy_id, _spawner.run_time, enemy.max_health])
	var boss: BoneWarden = enemy as BoneWarden
	if boss != null:
		_boss = boss
		_boss_spawned_at = _spawner.run_time
		play_sound(&"boss_spawn")
		_hud.show_boss_incoming(boss)
		boss.shield_broken.connect(_on_boss_shield_broken)
		if bot_mode:
			print("BOT boss %s spawned at %.1f s hp %.0f level %d" % [
				boss.enemy_id, _spawner.run_time, boss.max_health, _player.level,
			])


func _on_enemy_died(enemy: Enemy) -> void:
	drop_xp_gem(enemy.global_position, enemy.xp)
	if not enemy is BoneTotem:
		tempo_kills += 1
		mark_tempo_event()
	if enemy is Ogre:
		journal.note_ogre_killed(_spawner.run_time)
		drop_chest(enemy.global_position)
	spawn_death_burst(enemy.global_position, enemy.burst_color(), enemy.radius)
	spawn_enemy_sink(enemy)
	play_sound(&"enemy_death")
	if enemy == _boss:
		win()
	if _elite_spawned_at.has(enemy):
		var spawned_at: float = _elite_spawned_at[enemy]
		_elite_spawned_at.erase(enemy)
		if bot_mode:
			print("BOT elite %s died at %.1f s after %.1f s level %d" % [
				enemy.enemy_id, _spawner.run_time, _spawner.run_time - spawned_at, _player.level,
			])


## Undead Fortitude (T-022): «rises» over a zombie that stays at 1 HP (its body flashes green itself).
func _on_fortitude_checked(enemy: Enemy, amount: int, rolled: bool, saved: bool) -> void:
	if saved:
		_player.manual_caster.show_word(enemy, "UI_STATUS_RISES")
	if bot_mode:
		var result: String = ("saved" if saved else "failed") if rolled else "skipped crit"
		print("BOT fortitude %s dmg %d at %.1f s" % [result, amount, _spawner.run_time])


## T-012: hits are silent (plain and crit): only the damage number.
func _on_enemy_damaged(enemy: Enemy, amount: int, is_crit: bool, style: Enemy.HitStyle) -> void:
	show_damage_number(enemy.global_position, amount, is_crit, style == Enemy.HitStyle.SYNERGY,
		style == Enemy.HitStyle.BLOCKED)


func _on_boss_shield_broken(window_index: int) -> void:
	if bot_mode:
		print("BOT boss shield down %d at %.1f s (%.1f s after spawn) hp %.0f" % [
			window_index, _spawner.run_time, _spawner.run_time - _boss_spawned_at, _boss.health,
		])


## The boss is dead (T-010): time and everything alive stop, the victory panel shows.
## Nothing after death: a hero that fell first keeps the game over panel.
func win() -> void:
	if is_run_over():
		return
	_victory = true
	journal.note_boss_killed(_spawner.run_time)
	_spawner.stop()
	_player.spell_caster.active = false
	_player.manual_caster.active = false
	_player.items.active = false
	_pending_levels.clear()
	_chests_waiting.clear()
	get_tree().paused = true
	play_sound(&"victory")
	_hud.show_victory(_spawner.run_time, _player.level, run_summary())
	journal.note_results_shown(Time.get_ticks_msec())
	if bot_mode:
		var windows: int = _boss.windows_opened if is_instance_valid(_boss) else 0
		print("BOT victory at %.1f s after %.1f s level %d windows %d" % [
			_spawner.run_time, _spawner.run_time - _boss_spawned_at, _player.level, windows,
		])


func _on_player_died() -> void:
	_game_over = true
	_spawner.stop()
	_player.spell_caster.active = false
	_player.manual_caster.active = false
	_player.items.active = false
	play_sound(&"hero_death")
	_hud.show_game_over(_spawner.run_time, run_summary())
	journal.note_results_shown(Time.get_ticks_msec())
	if bot_mode:
		print("BOT died at %.1f s level %d" % [_spawner.run_time, _player.level])


## What the run was (T-023): the results screen and the row of runs.csv. outcome — death, victory or quit
## (still going); buttons — {"id", "element", "unlocked"} for 1–3; damage_top — [source, share %] of the
## RunJournal.DAMAGE_TOP biggest sources; hurt_by — [attacker id, HP] of the one who hurt the hero most.
func run_summary() -> Dictionary:
	var caster: ManualCaster = _player.manual_caster
	var buttons: Array = []
	for button: int in ManualCaster.BUTTON_OPTIONS.size():
		var id: String = caster.spell_of(button)
		buttons.append({"id": id, "element": caster.orb_element if id == SpellChoicePanel.ORB_ID else "",
			"unlocked": caster.is_unlocked(button)})
	var top: Array = []
	for pair: Array in damage_stats.ranked():
		if top.size() >= RunJournal.DAMAGE_TOP:
			break
		top.append([pair[0], damage_stats.share(pair[0])])
	var hurt: Array = RunJournal.ranked(_player.hp_lost_by_source)
	var outcome: String = RunJournal.OUTCOME_VICTORY if _victory else (RunJournal.OUTCOME_DEATH if _game_over
		else RunJournal.OUTCOME_QUIT)
	return {
		"outcome": outcome, "seconds": _spawner.run_time, "level": _player.level, "subclass": _player.subclass,
		"buttons": buttons, "nat20": journal.nat20.duplicate(), "damage_top": top,
		"dice_mode": ManualCaster.dice_mode, "hurt_by": hurt[0] if not hurt.is_empty() else [],
	}


## Writes the run row of runs.csv once (T-023). Returns true when written now.
func write_journal() -> bool:
	if not journal_enabled or journal.is_written():
		return false
	var written: bool = journal.write_run(run_summary(), damage_stats, _player.hp_lost_by_source)
	if bot_mode and written:
		print("BOT journal %s" % ProjectSettings.globalize_path(journal.runs_path()))
	return written


func _exit_tree() -> void:
	write_journal()
	Engine.time_scale = 1.0
	if get_tree().paused:
		get_tree().paused = false
	if bot_mode and is_instance_valid(_boss) and not _victory:
		var totem_health: PackedStringArray = []
		for totem: BoneTotem in _boss.totems():
			totem_health.append("%.0f" % totem.health)
		print("BOT boss alive at end hp %.0f/%.0f windows %d totems standing %d hp [%s] distance %.0f" % [
			_boss.health, _boss.max_health, _boss.windows_opened, _boss.totems_standing(),
			", ".join(totem_health), _boss.global_position.distance_to(_player.global_position),
		])
	if bot_mode:
		for line: String in damage_stats.log_lines(_spawner.run_time - _started_at):
			print(line)
		print("BOT hp lost total %d" % _player.hp_lost_total)
		print(damage_stats.overkill_log_line())
		print(tempo_log_line())
		print("BOT end at %.1f s level %d xp collected %d dropped %d alive %s" % [
			_spawner.run_time, _player.level, _player.experience.total, _xp_dropped,
			str(not _player.is_dead()),
		])
