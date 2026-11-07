class_name Hud
extends CanvasLayer
## Battle HUD (T-003): title and hints (T-001), hero health, run timer m:ss,
## game over panel with survived time and «Play again». All texts through tr().
## T-005: experience bar, «Lv. N» and the level-up panel (LevelUpPanel).
## T-006: manual spell buttons with slots (CastBar), cast die mode notice for 2 s (F2),
## white screen flash on a natural 20.
## T-008: plaque «An ogre approaches!» (UI_ELITE_INCOMING) for elite_seconds when the elite comes.
## T-009: DM Roll plaque at the top centre (DmRollBanner; the main scene binds it to the DmRoll).
## T-010: plaque «The Bone Warden rises!» (UI_BOSS_INCOMING) for boss_seconds, the boss health
## bar (BossBar) and the victory panel: run time, hero level, «Play again» (R / Enter as on death).
## T-011: red screen edges for hurt_edges_seconds when the hero is hurt (HurtEdges, a vignette
## shader); the dice mode notice has its own label only (it no longer writes into the elite plaque).
## T-013: subclass choice on level 3 (SubclassPanel) and the icon of the chosen subclass left of
## «Lv. N» (SubclassBadge).
## T-015: F6 «Screen shake: on / off» uses the same notice label as the dice mode (the last
## setting changed is shown); the hints list F6.
## T-022: the ogre chest with spell scrolls (ScrollPanel, an ItemPanel with scroll cards), made in code.
## T-016: the ogre chest screen (ItemPanel: identification d20, then the item choice), made in code
## above the subclass screen; the item column of the CastBar (ItemBar).
## T-018: the spell choice when a button opens (SpellChoicePanel, D-040), made in code above the
## subclass screen; the hint «4 — use item» is hidden while the items are off.
## T-020: F7 «Tempo: …» on the same notice label for tempo_notice_seconds (1.5 s); the hints list F7;
## the game over and victory panels show the tempo of the run (a line under the time).
## T-023: the results of the run on both panels (ResultsBlock, made in code above «Play again»); F3 — the
## debug overlay at the bottom left: FPS, enemies alive, run time (on / off for the session).

signal play_again_pressed

## F3 overlay on (T-023): kept for the session, like the cast die mode («play again» keeps it).
static var debug_overlay_on: bool = false

## Seconds the dice mode notice stays (T-006: 2 s).
@export var dice_mode_seconds: float = 2.0
## Seconds the tempo notice stays (T-020: 1.5 s).
@export var tempo_notice_seconds: float = 1.5
## Seconds the elite plaque stays (T-008: 2 s).
@export var elite_seconds: float = 2.0
## Seconds the boss plaque stays (T-010: 2 s).
@export var boss_seconds: float = 2.0
## White flash of a natural 20: start alpha and fade time (prototype.md §8).
@export var flash_alpha: float = 0.8
@export var flash_seconds: float = 0.3
## Red screen edges when the hero is hurt (T-011: «края экрана коротко краснеют»), стартовое.
@export var hurt_edges_alpha: float = 0.7
@export var hurt_edges_seconds: float = 0.25

var _health: int = 0
var _max_health: int = 0
var _survived_seconds: float = 0.0
var _level: int = 1
var _dice_mode: ManualCaster.DiceMode = ManualCaster.DiceMode.UP_ONLY
var _dice_mode_left: float = 0.0
## Setting the notice label shows now: "dice" (F2), "shake" (F6) or "tempo" (F7, T-020).
var _notice: String = "dice"
## Tempo mode of the run (T-020): the notice and the result panels.
var _tempo: String = Tempo.DEFAULT
## Tempo lines of the game over and victory panels (T-020, made in code under the time).
var _game_over_tempo_label: Label = null
var _victory_tempo_label: Label = null
## Results of the run on the game over and victory panels (T-023).
var _game_over_results: ResultsBlock = null
var _victory_results: ResultsBlock = null
## F3 overlay (T-023) and what it shows.
var _debug_label: Label = null
var _debug_fps: int = 0
var _debug_enemies: int = 0
var _debug_seconds: float = 0.0
var _shake_enabled: bool = true
var _flash_left: float = 0.0
var _hurt_edges_left: float = 0.0
var _elite_left: float = 0.0
var _boss_left: float = 0.0
var _victory_seconds: float = 0.0
var _victory_level: int = 1
## Ogre chest screen (T-016).
var item_panel: ItemPanel = null
## Spell choice of a button (T-018).
var spell_choice_panel: SpellChoicePanel = null
## Ogre chest with spell scrolls (T-022).
var scroll_panel: ScrollPanel = null

@onready var _title_label: Label = %TitleLabel
@onready var _hint_label: Label = %HintLabel
@onready var _hp_label: Label = %HpLabel
@onready var _time_label: Label = %TimeLabel
@onready var _game_over: Control = %GameOver
@onready var _game_over_label: Label = %GameOverLabel
@onready var _survived_label: Label = %SurvivedLabel
@onready var _play_again_button: Button = %PlayAgainButton
@onready var _play_again_hint: Label = %PlayAgainHint
@onready var _xp_bar: ProgressBar = %XpBar
@onready var _level_label: Label = %LevelLabel
@onready var level_up_panel: LevelUpPanel = %LevelUpPanel
@onready var subclass_panel: SubclassPanel = %SubclassPanel
@onready var _subclass_badge: SubclassBadge = %SubclassBadge
@onready var cast_bar: CastBar = %CastBar
@onready var _dice_mode_label: Label = %DiceModeLabel
@onready var _flash: ColorRect = %Flash
@onready var _hurt_edges: ColorRect = %HurtEdges
@onready var _elite_label: Label = %EliteLabel
@onready var dm_roll_banner: DmRollBanner = %DmRollBanner
@onready var _boss_label: Label = %BossLabel
@onready var boss_bar: BossBar = %BossBar
@onready var _victory: Control = %Victory
@onready var _victory_label: Label = %VictoryLabel
@onready var _run_time_label: Label = %RunTimeLabel
@onready var _hero_level_label: Label = %HeroLevelLabel
@onready var _victory_button: Button = %VictoryPlayAgainButton
@onready var _victory_hint: Label = %VictoryPlayAgainHint


func _ready() -> void:
	item_panel = ItemPanel.new()
	item_panel.name = "ItemPanel"
	add_child(item_panel)
	move_child(item_panel, subclass_panel.get_index() + 1)
	spell_choice_panel = SpellChoicePanel.new()
	spell_choice_panel.name = "SpellChoicePanel"
	add_child(spell_choice_panel)
	move_child(spell_choice_panel, subclass_panel.get_index() + 1)
	scroll_panel = ScrollPanel.new()
	scroll_panel.name = "ScrollPanel"
	add_child(scroll_panel)
	move_child(scroll_panel, subclass_panel.get_index() + 1)
	_game_over_tempo_label = _result_line(_survived_label, "GameOverTempoLabel")
	_victory_tempo_label = _result_line(_hero_level_label, "VictoryTempoLabel")
	_game_over_results = _results_block(_play_again_button, "GameOverResults")
	_victory_results = _results_block(_victory_button, "VictoryResults")
	_debug_label = _make_debug_label()
	set_debug_overlay(debug_overlay_on)
	_game_over.visible = false
	_victory.visible = false
	_play_again_button.pressed.connect(play_again_pressed.emit)
	_victory_button.pressed.connect(play_again_pressed.emit)
	set_time(0.0)
	_update_texts()


func _process(delta: float) -> void:
	advance(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_update_texts()


## Run time as m:ss: 65.7 → "1:05".
static func format_time(seconds: float) -> String:
	var total: int = maxi(floori(seconds), 0)
	return "%d:%02d" % [floori(total / 60.0), total % 60]


func set_health(current: int, maximum: int) -> void:
	_health = current
	_max_health = maximum
	_hp_label.text = hp_text()


## Experience bar (progress 0..1 inside the level) and «Lv. N».
func set_experience(_total: int, level: int, progress: float) -> void:
	_level = level
	_xp_bar.value = progress
	_level_label.text = level_text()


## Icon of the chosen subclass next to the level (T-013); "" hides it.
func set_subclass(id: String) -> void:
	_subclass_badge.set_subclass(id)


## Subclass shown by the badge, "" when hidden (for tests).
func subclass_shown() -> String:
	return _subclass_badge.subclass_id if _subclass_badge.visible else ""


func xp_progress() -> float:
	return _xp_bar.value


func level_text() -> String:
	return tr("UI_LEVEL") % _level


func set_time(seconds: float) -> void:
	_time_label.text = format_time(seconds)


## Shows the game over panel with the survived time; T-023: and the results of the run (Main.run_summary).
func show_game_over(survived_seconds: float, summary: Dictionary = {}) -> void:
	_survived_seconds = survived_seconds
	_game_over_results.show_summary(summary, true)
	_game_over.visible = true
	_update_texts()


## Lines of the results block on the game over and the victory panel (tests).
func game_over_results() -> PackedStringArray:
	return _game_over_results.texts()


func victory_results() -> PackedStringArray:
	return _victory_results.texts()


## F3 (T-023): the debug overlay on / off; kept for the session.
func set_debug_overlay(on: bool) -> void:
	debug_overlay_on = on
	_debug_label.visible = on
	_debug_label.text = debug_text()


func is_debug_overlay_shown() -> bool:
	return _debug_label.visible


## What the overlay shows now: FPS, enemies alive, run time.
func set_debug_stats(fps: int, enemies: int, seconds: float) -> void:
	_debug_fps = fps
	_debug_enemies = enemies
	_debug_seconds = seconds
	if _debug_label.visible:
		_debug_label.text = debug_text()


## «FPS 60 · enemies 42 · 3:15».
func debug_text() -> String:
	return tr("UI_DEBUG_OVERLAY") % [_debug_fps, _debug_enemies, format_time(_debug_seconds)]


func _make_debug_label() -> Label:
	var label: Label = Label.new()
	label.name = "DebugOverlay"
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	label.offset_left = 32.0
	label.offset_top = -64.0
	label.offset_right = 632.0
	label.offset_bottom = -24.0
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(0.75, 1.0, 0.75))
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


## A results block (T-023) right above `button` in its list.
func _results_block(button: Control, node_name: String) -> ResultsBlock:
	var block: ResultsBlock = ResultsBlock.new()
	block.name = node_name
	button.add_sibling(block)
	button.get_parent().move_child(block, button.get_index())
	return block


func is_game_over_shown() -> bool:
	return _game_over.visible


## Shows «Cast die: only up» / «both ways» for dice_mode_seconds (F2, T-006).
func show_dice_mode(mode: ManualCaster.DiceMode) -> void:
	_dice_mode = mode
	_notice = "dice"
	_dice_mode_left = dice_mode_seconds
	_dice_mode_label.text = notice_text()
	_dice_mode_label.visible = true


## Shows «Screen shake: on» / «off» for dice_mode_seconds (F6, T-015).
func show_shake_setting(enabled: bool) -> void:
	_shake_enabled = enabled
	_notice = "shake"
	_dice_mode_left = dice_mode_seconds
	_dice_mode_label.text = notice_text()
	_dice_mode_label.visible = true


## Shows «Tempo: faster» for tempo_notice_seconds (F7, T-020) and keeps the mode for the panels.
func show_tempo(id: String) -> void:
	set_tempo(id)
	_notice = "tempo"
	_dice_mode_left = tempo_notice_seconds
	_dice_mode_label.text = notice_text()
	_dice_mode_label.visible = true


## Tempo of the run for the result panels, without the notice (T-020).
func set_tempo(id: String) -> void:
	_tempo = id
	if is_node_ready():
		_update_texts()


func tempo_text() -> String:
	return tr("UI_TEMPO_CHANGED") % tr(Tempo.name_key(_tempo))


## Tempo lines of the game over and victory panels (tests).
func result_tempo_texts() -> PackedStringArray:
	return [_game_over_tempo_label.text, _victory_tempo_label.text]


## A label like `like` right under it (same look), for a line made in code.
func _result_line(like: Label, node_name: String) -> Label:
	var label: Label = like.duplicate() as Label
	label.unique_name_in_owner = false
	label.name = node_name
	like.add_sibling(label)
	return label


func shake_setting_text() -> String:
	return tr("UI_SHAKE_CHANGED") % tr("UI_SHAKE_ON" if _shake_enabled else "UI_SHAKE_OFF")


## Text of the settings notice now (dice mode, shake or tempo).
func notice_text() -> String:
	match _notice:
		"shake":
			return shake_setting_text()
		"tempo":
			return tempo_text()
	return dice_mode_text()


func dice_mode_text() -> String:
	return tr("UI_DICE_MODE_CHANGED") % tr(ManualCaster.dice_mode_key(_dice_mode))


func is_dice_mode_shown() -> bool:
	return _dice_mode_label.visible


## Shows «An ogre approaches!» for elite_seconds (T-008).
func show_elite_incoming() -> void:
	_elite_left = elite_seconds
	_elite_label.text = tr("UI_ELITE_INCOMING")
	_elite_label.visible = true


func is_elite_incoming_shown() -> bool:
	return _elite_label.visible


## Shows «The Bone Warden rises!» for boss_seconds and the boss health bar (T-010).
func show_boss_incoming(boss: BoneWarden) -> void:
	_boss_left = boss_seconds
	_boss_label.text = tr("UI_BOSS_INCOMING")
	_boss_label.visible = true
	boss_bar.bind(boss)


func is_boss_incoming_shown() -> bool:
	return _boss_label.visible


## Shows the victory panel: run time and hero level (T-010); T-023: and the results of the run.
func show_victory(run_seconds: float, hero_level: int, summary: Dictionary = {}) -> void:
	_victory_seconds = run_seconds
	_victory_level = hero_level
	_victory_results.show_summary(summary, false)
	_victory.visible = true
	boss_bar.visible = false
	_update_texts()


func is_victory_shown() -> bool:
	return _victory.visible


## Texts of the victory panel (tests): title, run time, hero level.
func victory_texts() -> PackedStringArray:
	return [_victory_label.text, _run_time_label.text, _hero_level_label.text]


## White screen flash (natural 20 on a cast, prototype.md §8).
func flash() -> void:
	_flash_left = flash_seconds
	_flash.color = Color(1.0, 1.0, 1.0, flash_alpha)
	_flash.visible = true


func is_flashing() -> bool:
	return _flash.visible


## Red screen edges: the hero was hurt (T-011).
func hurt_edges() -> void:
	_hurt_edges_left = hurt_edges_seconds
	_set_hurt_edges_intensity(hurt_edges_alpha)
	_hurt_edges.visible = true


func is_hurt_edges_shown() -> bool:
	return _hurt_edges.visible


func hurt_edges_intensity() -> float:
	return float((_hurt_edges.material as ShaderMaterial).get_shader_parameter(&"intensity"))


func _set_hurt_edges_intensity(value: float) -> void:
	(_hurt_edges.material as ShaderMaterial).set_shader_parameter(&"intensity", value)


## Elite plaque text (tests: the dice mode notice must not touch it).
func elite_text() -> String:
	return _elite_label.text


## Ticks the notices, the flash and the red edges (scaled time).
func advance(delta: float) -> void:
	if _dice_mode_left > 0.0:
		_dice_mode_left -= delta
		if _dice_mode_left <= 0.0:
			_dice_mode_label.visible = false
	if _elite_left > 0.0:
		_elite_left -= delta
		if _elite_left <= 0.0:
			_elite_label.visible = false
	if _boss_left > 0.0:
		_boss_left -= delta
		if _boss_left <= 0.0:
			_boss_label.visible = false
	if _flash_left > 0.0:
		_flash_left -= delta
		_flash.color.a = flash_alpha * clampf(_flash_left / flash_seconds, 0.0, 1.0)
		if _flash_left <= 0.0:
			_flash.visible = false
	if _hurt_edges_left > 0.0:
		_hurt_edges_left -= delta
		_set_hurt_edges_intensity(hurt_edges_alpha * clampf(_hurt_edges_left / hurt_edges_seconds, 0.0, 1.0))
		if _hurt_edges_left <= 0.0:
			_hurt_edges.visible = false


func hp_text() -> String:
	return tr("UI_HP") % [_health, _max_health]


func _update_texts() -> void:
	_title_label.text = tr("GAME_TITLE")
	var hints: PackedStringArray = [tr("UI_HINT_MOVE"), tr("UI_HINT_LANGUAGE"), tr("UI_HINT_DICE_MODE"), tr("UI_HINT_SHAKE"),
		tr("UI_HINT_TEMPO")]
	if HeroItems.enabled():
		hints.append(tr("UI_HINT_ITEM"))  # T-018: no «4 — use item» while items are off (D-040)
	_hint_label.text = "\n".join(hints)
	_hp_label.text = hp_text()
	_level_label.text = level_text()
	_game_over_label.text = tr("UI_GAME_OVER")
	_survived_label.text = tr("UI_TIME_SURVIVED") % format_time(_survived_seconds)
	_play_again_button.text = tr("UI_PLAY_AGAIN")
	_play_again_hint.text = tr("UI_HINT_PLAY_AGAIN")
	_dice_mode_label.text = notice_text()
	_boss_label.text = tr("UI_BOSS_INCOMING")
	_victory_label.text = tr("UI_VICTORY")
	_run_time_label.text = tr("UI_RUN_TIME") % format_time(_victory_seconds)
	_hero_level_label.text = tr("UI_HERO_LEVEL") % _victory_level
	_victory_button.text = tr("UI_PLAY_AGAIN")
	_victory_hint.text = tr("UI_HINT_PLAY_AGAIN")
	if _debug_label != null:
		_debug_label.text = debug_text()
	if _game_over_tempo_label != null:
		_game_over_tempo_label.text = tempo_text()
		_victory_tempo_label.text = tempo_text()
